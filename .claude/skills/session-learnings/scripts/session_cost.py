#!/usr/bin/env python3
"""Rank the turns of a Claude Code session by token cost.

Usage:
  session_cost.py <transcript.jsonl> [--top N]   print the costliest turns
"""
import json, os, sys

THRESHOLD = int(os.environ.get("SESSION_LEARN_THRESHOLD", "5000000"))  # tokens per turn


def turns(path):
    out, cur = [], None
    for line in open(path, encoding="utf-8"):
        try:
            d = json.loads(line)
        except ValueError:
            continue
        if d.get("isSidechain"):
            continue
        msg = d.get("message") or {}
        if d.get("type") == "user" and not d.get("isMeta"):
            c = msg.get("content")
            text = c if isinstance(c, str) else " ".join(
                b.get("text", "") for b in c or [] if isinstance(b, dict) and b.get("type") == "text")
            if text.strip():  # a real prompt, not a tool_result
                cur = {"prompt": text.strip()[:200], "tokens": 0, "tools": []}
                out.append(cur)
        elif d.get("type") == "assistant" and cur is not None:
            u = msg.get("usage") or {}
            cur["tokens"] += sum(u.get(k) or 0 for k in (
                "input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens", "output_tokens"))
            for b in msg.get("content") or []:
                if isinstance(b, dict) and b.get("type") == "tool_use":
                    inp = b.get("input") or {}
                    arg = inp.get("command") or inp.get("file_path") or inp.get("pattern") or inp.get("description") or ""
                    cur["tools"].append(f"{b.get('name')}: {str(arg)[:100]}")
    return out


def report(path, top=5):
    ts = sorted(turns(path), key=lambda t: -t["tokens"])
    print(f"session total: {sum(t['tokens'] for t in ts):,} tokens over {len(ts)} turns (threshold {THRESHOLD:,}/turn)")
    for t in ts[:top]:
        flag = "HEAVY" if t["tokens"] >= THRESHOLD else "ok"
        print(f"\n[{flag}] {t['tokens']:,} tokens, {len(t['tools'])} tool calls\n  prompt: {t['prompt']!r}")
        for tool in t["tools"][:25]:
            print(f"    - {tool}")


if __name__ == "__main__":
    if len(sys.argv) > 1:
        report(sys.argv[1], int(sys.argv[sys.argv.index("--top") + 1]) if "--top" in sys.argv else 5)
    else:
        sys.exit(__doc__)
