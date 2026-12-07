#!/usr/bin/env python3
"""Local TTS with a calm, slightly eccentric TARDIS character."""
from __future__ import annotations

import argparse
import json
import os
import random
import re
import subprocess
import sys
import tempfile
import uuid
import wave
from pathlib import Path

BASE = Path.home() / "AI" / "morning-brief"
CONFIG_PATH = BASE / "config.json"
STATE_DIR = Path.home() / ".local" / "state" / "tardis-voice"
STATE_DIR.mkdir(parents=True, exist_ok=True)

DEFAULTS = {
    "enabled": True,
    "piper": "~/.local/share/tardis-voice/venv/bin/piper",
    "model": "~/.local/share/tardis-voice/models/en_GB-alan-medium.onnx",
    "config": "~/.local/share/tardis-voice/models/en_GB-alan-medium.onnx.json",
    "player": "paplay",
    "length_scale": 1.05,
    "noise_scale": 0.667,
    "noise_w": 0.8,
    "sentence_silence": 0.35,
    "section_silence": 0.9,
    "greetings": [],
    "signoffs": [],
}


def load_voice_config() -> dict:
    cfg = json.loads(json.dumps(DEFAULTS))
    if CONFIG_PATH.exists():
        try:
            user_cfg = json.loads(CONFIG_PATH.read_text())
            cfg.update(user_cfg.get("voice", {}))
        except Exception:
            pass
    return cfg


def clean_text(text: str) -> str:
    text = re.sub(r"```.*?```", " ", text, flags=re.S)
    text = re.sub(r"`([^`]*)`", r"\1", text)
    text = re.sub(r"[*_#>]", "", text)
    lines = []
    for raw in text.splitlines():
        line = re.sub(r"^\s*[-•]\s*", "", raw).strip()
        if line:
            lines.append(line)
    if not lines:
        return ""
    sentences = []
    for line in lines:
        # Keep bullets from collapsing into one endless spoken sentence.
        if line[-1] not in ".!?:":
            line += "."
        sentences.append(line)
    return re.sub(r"\s+", " ", " ".join(sentences)).strip()


HEADING_RE = re.compile(r"^(WEATHER|FUEL|HEADLINES|AGENDA|REMINDERS)\b.*$", re.M | re.I)


def split_sections(text: str) -> list[str]:
    """Split a brief into sections so the voice can pause between them."""
    text = (text or "").replace("\r\n", "\n").strip()
    if not text:
        return []
    blocks = [block.strip() for block in re.split(r"\n\s*\n", text) if block.strip()]
    if len(blocks) > 1:
        return blocks
    matches = list(HEADING_RE.finditer(text))
    if len(matches) < 2:
        return [text]
    parts = []
    preamble = text[: matches[0].start()].strip()
    if preamble:
        parts.append(preamble)
    for index, match in enumerate(matches):
        end = matches[index + 1].start() if index + 1 < len(matches) else len(text)
        part = text[match.start():end].strip()
        if part:
            parts.append(part)
    return parts


def spoken_parts(text: str, cfg: dict) -> list[str]:
    """Greeting, each brief section, and sign-off, cleaned for speech."""
    parts: list[str] = []
    greetings = cfg.get("greetings") or []
    signoffs = cfg.get("signoffs") or []
    if greetings:
        parts.append(random.choice(greetings))
    parts.extend(split_sections(text))
    if signoffs:
        parts.append(random.choice(signoffs))
    cleaned = [clean_text(part) for part in parts]
    return [part for part in cleaned if part]


def with_persona(text: str, cfg: dict) -> str:
    parts = []
    greetings = cfg.get("greetings") or []
    signoffs = cfg.get("signoffs") or []
    if greetings:
        parts.append(random.choice(greetings))
    parts.append(text)
    if signoffs:
        parts.append(random.choice(signoffs))
    return " ".join(part for part in parts if part)


def _piper_paths(cfg: dict) -> tuple[Path, Path, Path | None]:
    piper = Path(str(cfg["piper"])).expanduser()
    model = Path(str(cfg["model"])).expanduser()
    config = Path(str(cfg["config"])).expanduser() if cfg.get("config") else None
    if not piper.exists():
        raise RuntimeError(f"Piper not found: {piper}")
    if not model.exists():
        raise RuntimeError(f"Voice model not found: {model}")
    return piper, model, config


def _piper_command(cfg: dict, output: Path) -> list[str]:
    piper, model, config = _piper_paths(cfg)
    command = [
        str(piper),
        "--model", str(model),
        "--output-file", str(output),
        "--length-scale", str(cfg.get("length_scale", 1.05)),
        "--noise-scale", str(cfg.get("noise_scale", 0.667)),
        "--noise-w-scale", str(cfg.get("noise_w", 0.8)),
        "--sentence-silence", str(cfg.get("sentence_silence", 0.35)),
    ]
    if config and config.exists():
        command += ["--config", str(config)]
    return command


def _run_piper(text: str, cfg: dict, output: Path) -> None:
    try:
        timeout = float(cfg.get("synthesize_timeout", 180))
    except (TypeError, ValueError):
        timeout = 180
    try:
        subprocess.run(
            _piper_command(cfg, output),
            input=text.encode("utf-8"),
            check=True,
            timeout=timeout,
        )
    except subprocess.TimeoutExpired:
        raise RuntimeError(f"Piper timed out after {timeout:g}s") from None


def _concat_wavs(parts: list[Path], output: Path, silence: float) -> None:
    """Join WAV files with a silent gap between each one."""
    with wave.open(str(parts[0]), "rb") as first:
        params = first.getparams()
    if params.comptype != "NONE":
        raise RuntimeError("Cannot join compressed WAV audio")
    with wave.open(str(output), "wb") as writer:
        writer.setnchannels(params.nchannels)
        writer.setsampwidth(params.sampwidth)
        writer.setframerate(params.framerate)
        frame_bytes = params.sampwidth * params.nchannels
        gap = b"\x00" * frame_bytes * int(params.framerate * max(0.0, silence))
        for index, part in enumerate(parts):
            with wave.open(str(part), "rb") as reader:
                if (
                    reader.getnchannels() != params.nchannels
                    or reader.getsampwidth() != params.sampwidth
                    or reader.getframerate() != params.framerate
                ):
                    raise RuntimeError("TTS sections have mismatched audio formats")
                writer.writeframes(reader.readframes(reader.getnframes()))
            if gap and index < len(parts) - 1:
                writer.writeframes(gap)


def synthesize(text: str, output: Path | None = None) -> tuple[Path, str]:
    cfg = load_voice_config()
    parts = spoken_parts(text, cfg)
    if not parts:
        raise RuntimeError("Nothing to speak")
    _piper_paths(cfg)  # fail fast with a clear message

    out = Path(output) if output else STATE_DIR / f"tardis-{uuid.uuid4().hex[:8]}.wav"
    out.parent.mkdir(parents=True, exist_ok=True)

    if len(parts) == 1:
        _run_piper(parts[0], cfg, out)
    else:
        try:
            silence = float(cfg.get("section_silence", 0.9))
        except (TypeError, ValueError):
            silence = 0.9
        with tempfile.TemporaryDirectory(prefix="tardis-tts-") as tmp:
            wavs = []
            for index, part in enumerate(parts):
                wav = Path(tmp) / f"part-{index:02d}.wav"
                _run_piper(part, cfg, wav)
                wavs.append(wav)
            _concat_wavs(wavs, out, silence)
    return out, " ".join(parts)


def play(path: Path) -> None:
    cfg = load_voice_config()
    player = cfg.get("player", "paplay")
    env = os.environ.copy()
    env.setdefault("PULSE_SERVER", f"unix:/run/user/{os.getuid()}/pulse/native")
    try:
        timeout = float(cfg.get("play_timeout", 120))
    except (TypeError, ValueError):
        timeout = 120
    try:
        subprocess.run([player, str(path)], env=env, check=True, timeout=timeout)
    except subprocess.TimeoutExpired:
        print(f"warning: audio playback timed out after {timeout:g}s", file=sys.stderr)
    except Exception as exc:
        print(f"warning: audio playback failed: {exc}", file=sys.stderr)


def prune_wavs(keep: int = 5) -> None:
    files = sorted(
        STATE_DIR.glob("tardis-*.wav"),
        key=lambda path: path.stat().st_mtime,
        reverse=True,
    )
    for old in files[keep:]:
        old.unlink(missing_ok=True)


def speak(text: str, play_audio: bool = True, output: Path | None = None) -> dict:
    wav, spoken = synthesize(text, output)
    if play_audio:
        play(wav)
    if output is None:
        prune_wavs()
    return {"wav": str(wav), "spoken": spoken}


def main() -> int:
    parser = argparse.ArgumentParser(description="TARDIS local voice")
    parser.add_argument("text", nargs="*", help="Text to speak")
    parser.add_argument("--file", help="Read text from a file")
    parser.add_argument("--output", help="Save WAV here instead of the default")
    parser.add_argument("--no-play", action="store_true", help="Synthesize only")
    args = parser.parse_args()

    if args.file:
        text = Path(args.file).read_text()
    elif args.text:
        text = " ".join(args.text)
    elif not sys.stdin.isatty():
        text = sys.stdin.read()
    else:
        parser.print_help()
        return 1

    try:
        result = speak(text, play_audio=not args.no_play, output=Path(args.output) if args.output else None)
    except Exception as exc:
        print(f"voice error: {exc}", file=sys.stderr)
        return 1

    print(json.dumps(result, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
