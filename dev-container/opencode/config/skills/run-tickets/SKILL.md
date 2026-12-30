---
name: run-tickets
description: Work a directory of tracer-bullet ticket files (produced by /to-tickets, e.g. .scratch/<feature>/issues/*.md) to completion - compute the Blocked-by frontier, dispatch one implementing subagent per ready ticket, mark tickets done, repeat until the backlog is empty. Use when the user says "run the tickets", "work the frontier", "execute the backlog", "implement the tickets in <dir>", or points an orchestrator at a ticket directory.
---

# Run Tickets

Drive a ticket backlog to completion as an **orchestrator**: implement nothing in your own context; dispatch subagents for everything, including reading and bookkeeping if your own file tools are denied.

## Ticket format

Each ticket is one `<NN>-<slug>.md` file containing: `# <NN>: <title>`, `**What to build:**`, `**Blocked by:** <numbers, or "None (can start immediately)">`, `**Status:**`, and acceptance-criteria checkboxes. Ignore non-ticket files (specs, notes) in the same directory.

## State

- A ticket is **done** when its `**Status:**` line reads `done` (with a commit hash appended).
- The **frontier** is every not-done ticket whose blockers are all done.
- State lives in the ticket files, never in your context: a fresh session recomputes everything by rescanning. When Status and reality might disagree (crashed run), have a subagent cross-check `git log` for the ticket's commit convention before trusting either.

## Loop

1. **Scan**: read every ticket file (via an `explore` subagent if your own read is denied); extract number, title, blockers, status. Record the graph in `todowrite`.
2. **Compute the frontier.** Empty frontier with tickets remaining and none in flight = a dependency cycle or a failed blocker: stop and tell the user which edges are stuck.
3. **Dispatch** the frontier — with this hard rule:
   - **One implementing subagent at a time per worktree.** Two agents committing in the same working tree review each other's dirty diffs and race the git index. Serial is the default.
   - Dispatch in parallel ONLY when each ticket runs in its own worktree/branch (the user set this up, or a subagent prepared per-ticket worktrees that something will merge back). If in doubt, serial.
4. On a subagent's **success** report: dispatch a small `general` subagent to flip that ticket's `**Status:**` to `done <commit-hash>`. Update `todowrite`. Recompute the frontier; go to 3.
5. On **failure**: do not dispatch anything that depends (transitively) on the failed ticket; independent branches of the graph may continue. Then report the failure to the user and ask how to proceed.
6. All done: final report — ticket → commit map, deviations from acceptance criteria, follow-ups filed.

## Implementing-subagent contract (include in every dispatch)

- Scope: exactly one ticket; give its file path. The ticket's acceptance criteria are the definition of done — verify each one before reporting success.
- First read the repo's `AGENTS.md` and the ticket file. Match the commit style of recent `git log` for this ticket set (e.g. a `[<feature>-NN]` tag convention).
- Discipline (inlined from /implement, which subagents cannot load): load skill `tdd` where there is a testable seam and build one red-green slice at a time; run single test files regularly and the full relevant suite once at the end; then load skill `code-review` and review the diff before committing; commit to the current branch. Never push.
- Out-of-scope findings: load skill `add-todo` and file each as a todo in `.ai/todo/`; do not fix them. List the todos filed in the report.
- Report ONLY: ticket number, commit hash(es), per-criterion met/unmet, files-touched count, key decisions, todos filed, blockers. Max 12 lines, no code dumps, no preamble.

## Rules

- Never implement, edit, or run project commands yourself — even if you could. Your value is a lean context that survives the whole backlog.
- Never mark a ticket done on intent; only on a success report naming a commit.
- Do not modify ticket scope mid-run; if a ticket turns out wrong, stop and ask the user.
