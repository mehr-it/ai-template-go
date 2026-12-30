---
name: add-todo
description: Keep the repo's local todo list in .ai/todo/ - add, list, close, drop, or promote todos. Use when the user says "add a todo", "note this for later", "put it on the todo list", "what's on the todo list", "close/archive the todo", or when you find an out-of-scope bug, smell, or follow-up mid-task that you should record instead of fixing.
---

# Add Todo

A todo is a small, durable note about work that is worth doing but out of scope right now. Todos live in the repo, are committed to git, and travel with branches, so a todo filed in one worktree merges back with that branch like any other change.

Todos are lighter than tickets in `.scratch/<feature>/issues/`: no Blocked-by edges, no acceptance-criteria checklists, no orchestration. When a todo grows into real planned work, promote it (see below).

## Layout

All paths are relative to the project root (in a worktree, the worktree root — never write into another checkout):

```
.ai/todo/
  INDEX.md      one line per OPEN todo
  open/         open todo files
  archive/      closed todo files; this directory is the history
```

Create the directories and `INDEX.md` on first use if they are missing. `INDEX.md` starts with a `# Open todos` heading. Never gitignore `.ai/todo/`.

## Todo file

Filename: `YYYY-MM-DD-<slug>.md`, using today's date and a short kebab-case slug. The date prefix keeps names from colliding across worktrees. If the name already exists, extend the slug.

```markdown
---
created: YYYY-MM-DD
source: <branch name, ticket, or task the todo came from>
---

# <Title>

## What

One or two sentences: the change to make.

## Why / context

What you saw and where, with `path/to/file.go:123` references, so a reader with no context can find it.

## Done when

The observable condition that makes this todo finished.
```

There is no priority field. Order of work is decided when the todo is picked up.

## Workflows

**Add.** Write the file into `open/`, then append one line to `INDEX.md`:
`- [<slug>](open/<file>.md) — <one-line summary>`. Commit it with the work you are doing, or on its own if you are not mid-task.

**Add proactively.** When you notice something out of scope during a task — a bug, dead code, a missing test, a doc that lies — file a todo instead of fixing it or ignoring it. List the todos you filed in your final report.

**List.** Read `INDEX.md`. It holds open todos only; read `archive/` only when asked for history.

**Close.** In the same commit as the fix:
1. Append a `## Resolution` section to the todo file: the date, the commit or PR, and a one-line outcome.
2. `git mv .ai/todo/open/<file>.md .ai/todo/archive/<file>.md`.
3. Remove the todo's line from `INDEX.md`.

If the commit hash is not known yet because the fix is in the same commit, write the PR or branch name instead, or leave the hash out.

**Drop.** Same as close, but the Resolution reads `won't do` followed by the reason.

**Promote.** When a todo turns out to need a spec or a set of tickets, write those, then close the todo with a Resolution that links to the spec or the ticket directory.

## Rules

- Never edit another worktree's `.ai/todo/`; todos reach other branches through merges.
- Keep `INDEX.md` and `open/` in sync: every open file has exactly one line, and every line points at an existing open file.
- Do not delete todo files; archive them.
