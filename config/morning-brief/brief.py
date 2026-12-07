#!/usr/bin/env python3
"""TARDIS Morning Brief skill and shared agenda store."""
from __future__ import annotations

import argparse
import fcntl
import html
import json
import os
import re
import subprocess
import sys
import tempfile
import time
import uuid
from contextlib import contextmanager
from datetime import datetime, timedelta
from pathlib import Path
from urllib.parse import urlencode
from urllib.request import Request, urlopen
from zoneinfo import ZoneInfo

import feedparser

import voice

BASE = Path.home() / "AI" / "morning-brief"
CONFIG_PATH = BASE / "config.json"
STORE_PATH = BASE / "reminders.json"
LOCK_PATH = BASE / ".reminders.lock"
LATEST_PATH = BASE / "latest.txt"

DEFAULT_CONFIG = {
    "location": {
        "name": "Harrow, Ontario",
        "lat": 42.03339,
        "lon": -82.91654,
        "timezone": "America/Toronto",
    },
    "news": {
        "feeds": [
            {"name": "CBC Ontario", "url": "https://www.cbc.ca/webfeed/rss/rss-ontario"},
            {"name": "BBC World", "url": "https://feeds.bbci.co.uk/news/world/rss.xml"},
            {
                "name": "Harrow News",
                "url": "https://news.google.com/rss/search?q=Harrow%20Ontario&hl=en-CA&gl=CA&ceid=CA:en",
            },
        ],
        "per_feed": 3,
        "max_headlines": 9,
    },
    "fuel": {
        "enabled": True,
        "source": "gasbuddy",
        "fuel_type": "regular_gas",
        "nearest": 3,
        "cheapest": 2,
    },
    "llm": {
        "url": "http://127.0.0.1:8080/v1/chat/completions",
        "model": "qwen2.5-coder-7b",
        "max_tokens": 700,
        "temperature": 0.3,
    },
    "notify": True,
    "brief_days": 7,
}

WMO = {
    0: "Clear sky", 1: "Mainly clear", 2: "Partly cloudy", 3: "Overcast",
    45: "Fog", 48: "Rime fog", 51: "Light drizzle", 53: "Drizzle",
    55: "Heavy drizzle", 56: "Freezing drizzle", 57: "Freezing drizzle",
    61: "Light rain", 63: "Rain", 65: "Heavy rain", 66: "Freezing rain",
    67: "Freezing rain", 71: "Light snow", 73: "Snow", 75: "Heavy snow",
    77: "Snow grains", 80: "Rain showers", 81: "Rain showers",
    82: "Violent showers", 85: "Snow showers", 86: "Snow showers",
    95: "Thunderstorm", 96: "Thunderstorm with hail", 99: "Thunderstorm with hail",
}


# --------------------------------------------------------------------------
# config / store
# --------------------------------------------------------------------------

def load_config() -> dict:
    cfg = json.loads(json.dumps(DEFAULT_CONFIG))
    if CONFIG_PATH.exists():
        try:
            user_cfg = json.loads(CONFIG_PATH.read_text())
            for key, value in user_cfg.items():
                if isinstance(value, dict) and isinstance(cfg.get(key), dict):
                    cfg[key].update(value)
                else:
                    cfg[key] = value
        except Exception as exc:
            print(f"warning: bad config, using defaults: {exc}", file=sys.stderr)
    return cfg


def _quarantine_bad_store(exc: Exception) -> None:
    """Move a corrupt store aside so the next save cannot silently wipe it."""
    stamp = datetime.now().strftime("%Y%m%d-%H%M%S")
    bad = BASE / f"reminders.corrupt-{stamp}.json"
    try:
        os.replace(STORE_PATH, bad)
        print(f"warning: corrupt reminders store moved to {bad}: {exc}", file=sys.stderr)
    except Exception as move_exc:
        print(f"warning: corrupt reminders store could not be moved: {move_exc}", file=sys.stderr)


def _read_store_unlocked() -> dict:
    if not STORE_PATH.exists():
        return {"items": []}
    try:
        data = json.loads(STORE_PATH.read_text())
    except Exception as exc:
        _quarantine_bad_store(exc)
        return {"items": []}
    if not isinstance(data, dict) or not isinstance(data.get("items"), list):
        _quarantine_bad_store(ValueError("store is not an object with an items list"))
        return {"items": []}
    return data


def _write_store_unlocked(store: dict) -> None:
    BASE.mkdir(parents=True, exist_ok=True)
    tmp_name: str | None = None
    try:
        with tempfile.NamedTemporaryFile(
            "w", encoding="utf-8", dir=BASE, prefix=".reminders-", suffix=".tmp", delete=False
        ) as handle:
            tmp_name = handle.name
            json.dump(store, handle, indent=2)
            handle.write("\n")
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(tmp_name, STORE_PATH)
        tmp_name = None
    finally:
        if tmp_name:
            Path(tmp_name).unlink(missing_ok=True)


@contextmanager
def store_lock(exclusive: bool = True):
    """Serialize agenda read-modify-write across CLI, WebUI, and calendar."""
    BASE.mkdir(parents=True, exist_ok=True)
    with LOCK_PATH.open("a+") as handle:
        fcntl.flock(handle.fileno(), fcntl.LOCK_EX if exclusive else fcntl.LOCK_SH)
        try:
            yield handle
        finally:
            fcntl.flock(handle.fileno(), fcntl.LOCK_UN)


@contextmanager
def store_transaction():
    """Load, mutate, and atomically save the agenda under one exclusive lock."""
    with store_lock(exclusive=True):
        store = _read_store_unlocked()
        try:
            yield store
        except Exception:
            raise
        else:
            _write_store_unlocked(store)


def load_store() -> dict:
    with store_lock(exclusive=False):
        return _read_store_unlocked()


def save_store(store: dict) -> None:
    with store_lock(exclusive=True):
        _write_store_unlocked(store)


# --------------------------------------------------------------------------
# date helpers
# --------------------------------------------------------------------------

def configured_timezone(cfg: dict | None = None) -> ZoneInfo | None:
    cfg = cfg or load_config()
    name = cfg.get("location", {}).get("timezone")
    if not name:
        return None
    try:
        return ZoneInfo(str(name))
    except Exception:
        return None


def now_local(cfg: dict | None = None) -> datetime:
    tz = configured_timezone(cfg)
    return datetime.now(tz).replace(tzinfo=None) if tz else datetime.now()


def parse_iso(value: str | None) -> datetime | None:
    if not value:
        return None
    try:
        return datetime.fromisoformat(str(value))
    except Exception:
        return None


def parse_clock(text: str, base: datetime) -> datetime:
    raw = str(text).strip().lower().replace(" ", "")
    pm = raw.endswith("pm")
    if pm or raw.endswith("am"):
        raw = raw[:-2]
    if not raw or not re.fullmatch(r"\d{1,2}(?::\d{2})?", raw):
        raise ValueError(f"Cannot parse time: {text}")
    if ":" in raw:
        hour_str, minute_str = raw.split(":", 1)
        hour, minute = int(hour_str), int(minute_str)
    else:
        hour, minute = int(raw), 0
    if not (0 <= hour <= 23 and 0 <= minute <= 59):
        raise ValueError(f"Time out of range: {text}")
    if hour == 12:
        hour = 0
    if pm:
        hour += 12
    return base.replace(hour=hour, minute=minute, second=0, microsecond=0)


def parse_due(value: str | None, now: datetime | None = None, cfg: dict | None = None) -> datetime | None:
    if not value or not str(value).strip():
        return None
    now = now or now_local(cfg)
    raw = str(value).strip()
    low = raw.lower()
    if low.startswith("today "):
        return parse_clock(raw[6:], now)
    if low.startswith("tomorrow "):
        return parse_clock(raw[9:], now + timedelta(days=1))
    if low.startswith("in "):
        match = re.fullmatch(r"(\d+)\s*([mhd])", low[3:].strip())
        if not match:
            raise ValueError(f"Cannot parse relative time: {raw}")
        count = int(match.group(1))
        unit = match.group(2)
        if count > 100000:
            raise ValueError(f"Relative time is too large: {raw}")
        if unit == "m":
            return now + timedelta(minutes=count)
        if unit == "h":
            return now + timedelta(hours=count)
        return now + timedelta(days=count)
    parsed = parse_iso(raw)
    if parsed is None:
        raise ValueError(f"Cannot parse date/time: {raw}")
    return parsed


def fmt_due(value: str | None) -> str:
    dt = parse_iso(value)
    if dt is None:
        return "No date"
    return f"{dt:%a %b} {dt.day:2d}  {dt:%I:%M %p}"


# --------------------------------------------------------------------------
# weather / news
# --------------------------------------------------------------------------

def fetch_weather(cfg: dict) -> dict:
    loc = cfg["location"]
    params = {
        "latitude": loc["lat"],
        "longitude": loc["lon"],
        "current": "temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m",
        "daily": "weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max",
        "timezone": loc["timezone"],
        "forecast_days": 1,
        "temperature_unit": "celsius",
        "wind_speed_unit": "kmh",
    }
    url = "https://api.open-meteo.com/v1/forecast?" + urlencode(params)
    try:
        with urlopen(Request(url, headers={"User-Agent": "TARDIS-Brief/1.0"}), timeout=20) as response:
            data = json.load(response)
    except Exception as exc:
        return {"location": loc["name"], "error": str(exc)}

    cur = data.get("current", {})
    daily = data.get("daily", {})

    def first(key: str):
        values = daily.get(key) or []
        return values[0] if values else None

    return {
        "location": loc["name"],
        "time": cur.get("time"),
        "temperature_c": cur.get("temperature_2m"),
        "feels_like_c": cur.get("apparent_temperature"),
        "condition": WMO.get(cur.get("weather_code"), "Unknown conditions"),
        "humidity": cur.get("relative_humidity_2m"),
        "wind_kmh": cur.get("wind_speed_10m"),
        "high_c": first("temperature_2m_max"),
        "low_c": first("temperature_2m_min"),
        "precip_prob": first("precipitation_probability_max"),
    }


def clean_title(value: str) -> str:
    return html.unescape(re.sub(r"<[^>]+>", "", value or "")).strip()


def fetch_news(cfg: dict) -> list[dict]:
    per_feed = int(cfg["news"].get("per_feed", 3))
    max_items = int(cfg["news"].get("max_headlines", 9))
    items: list[dict] = []
    seen: set[str] = set()
    for feed in cfg["news"].get("feeds", []):
        try:
            request = Request(feed["url"], headers={"User-Agent": "TARDIS-Brief/1.0"})
            with urlopen(request, timeout=15) as response:
                raw = response.read()
            parsed = feedparser.parse(raw)
        except Exception:
            continue
        for entry in getattr(parsed, "entries", [])[:per_feed]:
            title = clean_title(entry.get("title", ""))
            if not title or title.lower() in seen:
                continue
            seen.add(title.lower())
            stamp = 0.0
            if entry.get("published_parsed"):
                try:
                    stamp = time.mktime(entry.published_parsed)
                except Exception:
                    pass
            items.append({
                "source": feed.get("name", "News"),
                "title": title,
                "link": entry.get("link", ""),
                "published": entry.get("published", ""),
                "_ts": stamp,
            })
    items.sort(key=lambda item: item["_ts"], reverse=True)
    for item in items:
        item.pop("_ts", None)
    return items[:max_items]


GASBUDDY_URL = "https://www.gasbuddy.com/graphql"
GASBUDDY_QUERY = """
query LocationBySearchTerm(
  $brandId: Int
  $cursor: String
  $fuel: Int
  $lat: Float
  $lng: Float
  $maxAge: Int
  $search: String
) {
  locationBySearchTerm(
    lat: $lat
    lng: $lng
    search: $search
    priority: "locality"
  ) {
    stations(
      brandId: $brandId
      cursor: $cursor
      fuel: $fuel
      lat: $lat
      lng: $lng
      maxAge: $maxAge
      priority: "locality"
    ) {
      results {
        id
        name
        distance
        priceUnit
        currency
        address {
          line1
          locality
          region
          postalCode
        }
        prices {
          fuelProduct
          credit {
            price
            postedTime
          }
          cash {
            price
            postedTime
          }
        }
      }
    }
  }
}
""".strip()

GASBUDDY_FUEL_IDS = {"regular_gas": 1, "midgrade_gas": 2, "premium_gas": 3, "diesel": 4}


def fetch_fuel(cfg: dict) -> dict | None:
    """Nearest regular fuel prices from GasBuddy, or an error envelope."""
    fuel_cfg = cfg.get("fuel") or {}
    if not fuel_cfg.get("enabled", True):
        return None
    loc = cfg["location"]
    fuel_key = str(fuel_cfg.get("fuel_type", "regular_gas"))
    payload = json.dumps({
        "operationName": "LocationBySearchTerm",
        "query": GASBUDDY_QUERY,
        "variables": {
            "maxAge": 0,
            "lat": loc["lat"],
            "lng": loc["lon"],
            "fuel": GASBUDDY_FUEL_IDS.get(fuel_key, 1),
        },
    }).encode()
    request = Request(
        GASBUDDY_URL,
        data=payload,
        headers={
            "Content-Type": "application/json",
            "apollo-require-preflight": "true",
            "Origin": "https://www.gasbuddy.com",
            "Referer": "https://www.gasbuddy.com/home",
            "User-Agent": (
                "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
                "(KHTML, like Gecko) Chrome/137.0.0.0 Safari/537.36"
            ),
            "gbcsrf": "tardis-brief",
        },
    )
    try:
        with urlopen(request, timeout=20) as response:
            data = json.load(response)
    except Exception as exc:
        return {"error": str(exc)}

    stations_block = (
        ((data.get("data") or {}).get("locationBySearchTerm") or {}).get("stations") or {}
    )
    stations: list[dict] = []
    for entry in stations_block.get("results") or []:
        product = next(
            (price for price in entry.get("prices") or [] if price.get("fuelProduct") == fuel_key),
            None,
        )
        if not product:
            continue
        node = product.get("credit") or product.get("cash") or {}
        try:
            price = float(node.get("price") or 0)
        except (TypeError, ValueError):
            price = 0.0
        if price <= 0:
            continue
        distance = str(entry.get("distance") or "")
        match = re.match(r"([\d.]+)\s*mi", distance)
        distance_km = round(float(match.group(1)) * 1.609344, 1) if match else None
        address = entry.get("address") or {}
        stations.append({
            "name": entry.get("name") or "Fuel station",
            "address": ", ".join(
                part
                for part in (address.get("line1"), address.get("locality"), address.get("region"))
                if part
            ),
            "price_cents": round(price, 1),
            "distance_km": distance_km,
            "distance": f"{distance_km:.1f} km" if distance_km is not None else None,
            "posted": node.get("postedTime"),
        })
    if not stations:
        return {"error": "no fuel prices reported nearby"}

    by_distance = sorted(
        stations,
        key=lambda station: (
            station["distance_km"] is None,
            station["distance_km"] or 0,
            station["price_cents"],
        ),
    )
    by_price = sorted(
        stations, key=lambda station: (station["price_cents"], station["distance_km"] or 0)
    )
    return {
        "fuel": fuel_key.replace("_gas", ""),
        "unit": "cents per litre",
        "currency": "CAD",
        "station_count": len(stations),
        "nearest": by_distance[: int(fuel_cfg.get("nearest", 3))],
        "cheapest": by_price[: int(fuel_cfg.get("cheapest", 2))],
    }


# --------------------------------------------------------------------------
# agenda operations
# --------------------------------------------------------------------------

def find_item(store: dict, needle: str) -> dict | None:
    needle = str(needle).strip().lower()
    if not needle:
        return None
    items = store.get("items", [])
    for item in items:
        if str(item.get("id", "")).lower() == needle:
            return item
    if len(needle) < 4:
        return None
    matches = [item for item in items if str(item.get("id", "")).lower().startswith(needle)]
    return matches[0] if len(matches) == 1 else None


def add_item(text: str, kind: str, due: str | None, tags: list[str]) -> dict:
    if not text.strip():
        raise ValueError("Text cannot be empty")
    if kind not in ("appointment", "reminder"):
        raise ValueError("Kind must be appointment or reminder")
    due_dt = parse_due(due)
    normalized_tags: list[str] = []
    tag_values = [tags] if isinstance(tags, str) else (tags or [])
    for value in tag_values:
        normalized_tags.extend(part.strip() for part in str(value).split(",") if part.strip())
    item = {
        "id": uuid.uuid4().hex[:8],
        "kind": kind,
        "text": text.strip(),
        "due": due_dt.isoformat(timespec="seconds") if due_dt else None,
        "created": now_local().isoformat(timespec="seconds"),
        "done": False,
        "tags": normalized_tags,
    }
    with store_transaction() as store:
        store["items"].append(item)
    return item


def list_items(days: int = 7, include_done: bool = False, kind: str | None = None) -> list[dict]:
    now = now_local()
    start = now - timedelta(days=1)
    end = now + timedelta(days=days)
    result = []
    for item in load_store()["items"]:
        if item.get("done") and not include_done:
            continue
        if kind and item.get("kind") != kind:
            continue
        due = parse_iso(item.get("due"))
        if due is not None:
            if not (start <= due <= end):
                continue
        else:
            created = parse_iso(item.get("created"))
            if created is not None and created < now - timedelta(days=7):
                continue
        result.append(item)
    result.sort(key=lambda item: (item.get("due") or "9999", item.get("text", "")))
    return result


def item_public(item: dict) -> dict:
    due = parse_iso(item.get("due"))
    return {
        "id": item["id"],
        "kind": item.get("kind", "reminder"),
        "text": item.get("text", ""),
        "due": item.get("due"),
        "due_label": fmt_due(item.get("due")),
        "overdue": bool(due and due < now_local()),
        "done": bool(item.get("done")),
        "tags": item.get("tags", []),
    }


def collect(cfg: dict, days: int | None = None) -> dict:
    window = days if days is not None else int(cfg.get("brief_days", 7))
    agenda = [item_public(item) for item in list_items(days=window)]
    return {
        "generated_at": datetime.now().isoformat(timespec="seconds"),
        "location": cfg["location"]["name"],
        "weather": fetch_weather(cfg),
        "fuel": fetch_fuel(cfg),
        "news": fetch_news(cfg),
        "agenda": agenda,
    }


# --------------------------------------------------------------------------
# briefing generation / delivery
# --------------------------------------------------------------------------

def format_raw_brief(data: dict) -> str:
    weather = data.get("weather", {})
    lines = [f"TARDIS MORNING BRIEF // {data['generated_at'][:10]}", ""]
    lines.append("WEATHER")
    if weather.get("error"):
        lines.append(f"  Weather unavailable: {weather['error']}")
    else:
        lines.append(
            f"  {weather.get('condition')}, {weather.get('temperature_c')}C "
            f"(feels {weather.get('feels_like_c')}C). "
            f"High {weather.get('high_c')}C / low {weather.get('low_c')}C, "
            f"precip {weather.get('precip_prob')}%, wind {weather.get('wind_kmh')} km/h."
        )
    lines += ["", "FUEL (REGULAR)"]
    fuel = data.get("fuel")
    if not fuel:
        lines.append("  Fuel prices unavailable.")
    elif fuel.get("error"):
        lines.append(f"  Fuel prices unavailable: {fuel['error']}")
    else:
        for station in fuel.get("nearest", []):
            where = f" ({station['distance']})" if station.get("distance") else ""
            lines.append(f"  - {station['price_cents']}c/L  {station['name']}{where}")
        best = (fuel.get("cheapest") or [None])[0]
        if best:
            where = f" ({best['distance']})" if best.get("distance") else ""
            lines.append(f"  Cheapest: {best['price_cents']}c/L at {best['name']}{where}")
    lines += ["", "HEADLINES"]
    if data.get("news"):
        for item in data["news"]:
            lines.append(f"  - {item['title']} ({item['source']})")
    else:
        lines.append("  No headlines available.")
    lines += ["", "AGENDA / REMINDERS"]
    if data.get("agenda"):
        for item in data["agenda"]:
            mark = "APPT" if item["kind"] == "appointment" else "NOTE"
            flag = " [OVERDUE]" if item["overdue"] else ""
            lines.append(f"  - [{mark}] {item['due_label']} — {item['text']}{flag}")
    else:
        lines.append("  Nothing scheduled.")
    return "\n".join(lines)


SYSTEM_PROMPT = """You are TARDIS, the ship's computer, delivering a morning brief on a local machine.
You are calm, capable, dryly humorous, and faintly eccentric — like a good companion
who has seen a great many timelines. Speak to the user as "Doctor".

Turn the supplied JSON data into a concise, useful morning brief.

Rules:
- Do not add a greeting or sign-off; the local voice layer supplies those.
- Use exactly these sections in this order: WEATHER, FUEL, HEADLINES, AGENDA, REMINDERS.
- Start each section with its heading followed by a colon, and leave a blank line between sections.
- Pause between sections; never run two sections together into one sentence.
- For FUEL, give the nearest regular fuel prices in cents per litre and the cheapest option.
- Use short bullet points. Keep the whole brief under 250 words.
- Use only facts present in the data. Never invent news, weather, fuel prices, or appointments.
- If a section is empty, write "Nothing scheduled", "No headlines available", or "Fuel prices unavailable".
- Mark overdue items clearly.
- This text may be read aloud locally, so avoid markdown symbols and emoji.
"""


def call_llm(data: dict, cfg: dict) -> str:
    payload = {
        "model": cfg["llm"]["model"],
        "messages": [
            {"role": "system", "content": SYSTEM_PROMPT},
            {
                "role": "user",
                "content": "Here is this morning's data as JSON:\n\n"
                + json.dumps(data, indent=2)
                + "\n\nWrite the brief now.",
            },
        ],
        "temperature": float(cfg["llm"].get("temperature", 0.3)),
        "max_tokens": int(cfg["llm"].get("max_tokens", 700)),
    }
    try:
        request = Request(
            cfg["llm"]["url"],
            data=json.dumps(payload).encode(),
            headers={"Content-Type": "application/json"},
        )
        with urlopen(request, timeout=180) as response:
            result = json.load(response)
        return result["choices"][0]["message"]["content"].strip()
    except Exception as exc:
        print(f"warning: LLM unavailable ({exc}); using plain brief", file=sys.stderr)
        return format_raw_brief(data)


def send_notification(brief: str) -> None:
    body = " ".join(brief.split())[:500]
    env = os.environ.copy()
    env.setdefault("DBUS_SESSION_BUS_ADDRESS", f"unix:path=/run/user/{os.getuid()}/bus")
    try:
        subprocess.run(
            [
                "notify-send", "-a", "TARDIS Brief", "-t", "20000",
                "TARDIS Morning Brief", body,
            ],
            env=env,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=False,
        )
    except Exception as exc:
        print(f"warning: notification failed: {exc}", file=sys.stderr)


# --------------------------------------------------------------------------
# CLI
# --------------------------------------------------------------------------

def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="TARDIS Morning Brief and agenda")
    sub = parser.add_subparsers(dest="command")

    run = sub.add_parser("run", help="Generate and show the morning brief")
    run.add_argument("--days", type=int, default=None)
    run.add_argument("--no-notify", action="store_true")
    run.add_argument("--no-llm", action="store_true")
    run.add_argument("--speak", action="store_true", help="Speak the brief aloud")
    run.add_argument("--no-speak", action="store_true", help="Do not speak, even if configured")

    collect_cmd = sub.add_parser("collect", help="Print raw brief data as JSON")
    collect_cmd.add_argument("--days", type=int, default=None)

    raw = sub.add_parser("raw", help="Print the plain-text brief without the LLM")
    raw.add_argument("--days", type=int, default=None)

    add = sub.add_parser("add", help="Add an appointment or reminder")
    add.add_argument("text")
    add.add_argument("--kind", choices=["appointment", "reminder"], default="reminder")
    add.add_argument("--due", help="ISO date, 'today 9am', 'tomorrow 14:30', or 'in 2h'")
    add.add_argument("--tag", action="append", default=[])

    listing = sub.add_parser("list", help="List upcoming items")
    listing.add_argument("--days", type=int, default=7)
    listing.add_argument("--all", action="store_true", help="Include completed items")
    listing.add_argument("--kind", choices=["appointment", "reminder"], default=None)

    for name, help_text in (
        ("done", "Mark an item complete"),
        ("remove", "Delete an item"),
    ):
        cmd = sub.add_parser(name, help=help_text)
        cmd.add_argument("id")

    snooze = sub.add_parser("snooze", help="Move an item to a new time")
    snooze.add_argument("id")
    snooze.add_argument("when", help="e.g. 30m, 2h, tomorrow 9am, 2026-11-25T09:00")

    sub.add_parser("clear-done", help="Remove completed items")
    sub.add_parser("json", help="Alias for collect")
    return parser


def main() -> int:
    args = build_parser().parse_args()
    cfg = load_config()
    command = args.command or "run"

    if command in ("collect", "json"):
        print(json.dumps(collect(cfg, getattr(args, "days", None)), indent=2))
        return 0

    if command == "raw":
        print(format_raw_brief(collect(cfg, args.days)))
        return 0

    if command == "run":
        data = collect(cfg, args.days)
        brief = format_raw_brief(data) if args.no_llm else call_llm(data, cfg)
        LATEST_PATH.write_text(brief + "\n")
        print(brief)
        if not args.no_notify and cfg.get("notify", True):
            send_notification(brief)
        voice_cfg = cfg.get("voice", {})
        should_speak = (
            not args.no_speak
            and (args.speak or voice_cfg.get("auto_speak_brief", False))
            and voice_cfg.get("enabled", True)
        )
        if should_speak:
            try:
                voice.speak(brief)
            except Exception as exc:
                print(f"warning: voice failed: {exc}", file=sys.stderr)
        return 0

    if command == "add":
        try:
            item = add_item(args.text, args.kind, args.due, args.tag)
        except ValueError as exc:
            print(f"error: {exc}", file=sys.stderr)
            return 2
        print(json.dumps(item_public(item), indent=2))
        return 0

    if command == "list":
        items = list_items(args.days, args.all, args.kind)
        print(json.dumps([item_public(item) for item in items], indent=2))
        return 0

    if command in ("done", "remove"):
        with store_transaction() as store:
            item = find_item(store, args.id)
            if not item:
                print(f"Item not found: {args.id}", file=sys.stderr)
                return 1
            if command == "done":
                item["done"] = True
                print(f"Done: {item['text']}")
            else:
                store["items"].remove(item)
                print(f"Removed: {item['text']}")
        return 0

    if command == "snooze":
        try:
            due_dt = parse_due(args.when)
        except ValueError as exc:
            print(f"error: {exc}", file=sys.stderr)
            return 2
        if due_dt is None:
            print("error: snooze needs a time", file=sys.stderr)
            return 2
        with store_transaction() as store:
            item = find_item(store, args.id)
            if not item:
                print(f"Item not found: {args.id}", file=sys.stderr)
                return 1
            item["due"] = due_dt.isoformat(timespec="seconds")
            item["done"] = False
            result = item_public(item)
        print(json.dumps(result, indent=2))
        return 0

    if command == "clear-done":
        with store_transaction() as store:
            before = len(store["items"])
            store["items"] = [item for item in store["items"] if not item.get("done")]
            removed = before - len(store["items"])
        print(f"Removed {removed} completed items.")
        return 0

    build_parser().print_help()
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
