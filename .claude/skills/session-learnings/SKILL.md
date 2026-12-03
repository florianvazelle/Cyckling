---
name: session-learnings
description: At the end of a session, find the topics that burned the most tokens and save what was learned as a project rule or a skill, so the next session on that topic is fast. Use when the user says "wrap up", "end of session", "save what you learned", "remember this for next time", "record learnings". Only run when the user asks.
---

# Session learnings

Goal: the next session on the same topic should skip the exploration this one paid for.
Only the expensive parts matter: cheap turns already went fast.

## 1. Find the expensive topics

Run the cost report on this session's transcript:

```bash
python3 .claude/skills/session-learnings/scripts/session_cost.py <transcript.jsonl> --top 5
```

The transcript is `~/.claude/projects/<cwd with / replaced by ->/<session-id>.jsonl`
(the most recently modified `.jsonl` there, if you don't know the id).
It lists the costliest user turns, their token count and the tool calls made in each.
Lean on your own memory of the conversation too: the report shows *where* tokens went, you know *why*.

## 2. Extract what would have made it cheap

For each heavy turn ask: if I started this again tomorrow with no memory, what would I want to be told?
Good material:
- where things live (the file, function, command or doc that held the answer after a long search)
- the command or approach that finally worked, and the ones that failed and why
- gotchas, non-obvious constraints, tool quirks, environment facts (versions, paths, flags)
- a repeatable sequence of steps you had to discover

Skip anything the code, git history or an existing CLAUDE.md/rule/skill already says,
one-off details tied to this exact task, and anything you're not sure is true.
If nothing reusable came out of the session, say so and stop: an empty result is fine.

## 3. Pick the format

| What you learned | Write | Where |
|---|---|---|
| Facts, gotchas, conventions, "X lives in Y" | **rule** | `<project>/.claude/rules/<topic>.md` |
| A multi-step procedure worth repeating | **skill** | `<project>/.claude/skills/<name>/SKILL.md` |

Before writing, list the existing rules and skills in `.claude/`. Update a matching file instead of
creating a near-duplicate; delete lines you found to be wrong.

**Rule file**: short and scannable. Add `paths:` frontmatter when it only matters for some files,
so it loads only then:

```markdown
---
paths: ["scripts/ble_*.gd"]
---
# BLE trainer protocol
- FTMS control point needs "request control" (0x00) before any set command, else silent ignore.
- Run tests with `godot --headless -s tests/run_tests.gd`; the GUI runner hangs in CI.
```

**Skill**: a `name` + a pushy `description` saying when to use it, then the steps, with the
exact commands. Keep it under ~100 lines; it's a shortcut, not documentation.

Write each entry as an instruction with its reason in a few words, so a future session can judge edge cases.

## 4. Report

End with one line per file written or updated (path + what it captures), or "nothing worth recording".
