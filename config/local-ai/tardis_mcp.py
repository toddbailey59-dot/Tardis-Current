#!/usr/bin/env python3
"""Minimal stdio MCP server exposing TARDIS assistant actions."""
from __future__ import annotations

import json
import subprocess
import sys

ACTIONS = "/home/doctor/.local/bin/tardis-actions"

TOOLS = [
    {
        "name": "open_email",
        "description": "Open Gmail, Hotmail, or both in the default browser.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "service": {
                    "type": "string",
                    "description": "gmail, hotmail, or all",
                    "enum": ["gmail", "hotmail", "outlook", "all"],
                    "default": "all",
                }
            },
            "additionalProperties": False,
        },
    },
    {
        "name": "open_calendar",
        "description": "Open the local TARDIS calendar web app.",
        "inputSchema": {"type": "object", "properties": {}, "additionalProperties": False},
    },
    {
        "name": "push_backups",
        "description": "Commit and push the TARDIS backup repo to all configured remotes.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "message": {
                    "type": "string",
                    "description": "Optional commit message.",
                    "default": "",
                }
            },
            "additionalProperties": False,
        },
    },
    {
        "name": "suggest_movie",
        "description": "Suggest a good science-fiction movie to watch, with a short reason and a YouTube trailer search query.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "mood": {
                    "type": "string",
                    "description": "Optional genre or mood, e.g. 'space', 'cyberpunk', 'action', 'mind-bending'.",
                    "default": "",
                }
            },
            "additionalProperties": False,
        },
    },
    {
        "name": "find_on_youtube",
        "description": "Search YouTube and open the results in the default browser.",
        "inputSchema": {
            "type": "object",
            "properties": {
                "query": {"type": "string", "description": "What to find on YouTube."}
            },
            "required": ["query"],
            "additionalProperties": False,
        },
    },
]


def reply(msg_id, result) -> None:
    sys.stdout.write(json.dumps({"jsonrpc": "2.0", "id": msg_id, "result": result}) + "\n")
    sys.stdout.flush()


def error(msg_id, code: int, message: str) -> None:
    sys.stdout.write(
        json.dumps({"jsonrpc": "2.0", "id": msg_id, "error": {"code": code, "message": message}}) + "\n"
    )
    sys.stdout.flush()


def call_action(name: str, arguments: dict) -> dict:
    mapping = {
        "open_email": [ACTIONS, "open-email", str(arguments.get("service", "all"))],
        "open_calendar": [ACTIONS, "open-calendar"],
        "push_backups": [ACTIONS, "push-backups", str(arguments.get("message", ""))],
        "suggest_movie": [ACTIONS, "suggest-movie", str(arguments.get("mood", ""))],
        "find_on_youtube": [ACTIONS, "find-on-youtube", str(arguments.get("query", ""))],
    }
    if name not in mapping:
        return {"content": [{"type": "text", "text": f"Unknown tool: {name}"}], "isError": True}
    try:
        result = subprocess.run(
            mapping[name], capture_output=True, text=True, timeout=900, check=False
        )
    except subprocess.TimeoutExpired:
        return {"content": [{"type": "text", "text": "Action timed out."}], "isError": True}
    text = (result.stdout + result.stderr).strip() or "Done."
    return {
        "content": [{"type": "text", "text": text[-8000:]}],
        "isError": result.returncode != 0,
    }


def handle(message: dict) -> None:
    msg_id = message.get("id")
    method = message.get("method", "")
    params = message.get("params") or {}

    if method == "initialize":
        reply(
            msg_id,
            {
                "protocolVersion": params.get("protocolVersion", "2025-06-18"),
                "capabilities": {"tools": {"listChanged": False}},
                "serverInfo": {"name": "tardis-actions", "version": "1.0.0"},
            },
        )
        return
    if method == "ping":
        reply(msg_id, {})
        return
    if method == "tools/list":
        reply(msg_id, {"tools": TOOLS})
        return
    if method == "tools/call":
        reply(msg_id, call_action(str(params.get("name", "")), params.get("arguments") or {}))
        return
    if method in ("resources/list", "prompts/list"):
        reply(msg_id, {"resources": [], "prompts": []})
        return
    if method.startswith("notifications/"):
        return
    if msg_id is not None:
        error(msg_id, -32601, f"Method not found: {method}")


def main() -> int:
    for line in sys.stdin:
        line = line.strip()
        if not line:
            continue
        try:
            message = json.loads(line)
            if isinstance(message, dict):
                handle(message)
        except Exception as exc:
            print(f"tardis-mcp error: {exc}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
