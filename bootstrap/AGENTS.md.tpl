> **When to read this**: You're an AI agent that just opened this repo. Read this file first.

# __PROJECT_NAME__

Module: `__PROJECT_MODULE__`.

## Dev environment

The outer container is the long-lived sysbox container where all dev work happens. Start it and get a shell:

```bash
cd dev-container
docker compose up -d
docker exec -it __project_prefix__-dev bash
```

OpenCode and Claude Code are preinstalled inside the container. Run your agent from there.

On every container start the entrypoint installs the latest agent skills and subagents: the
mattpocock/skills set (grilling, tdd, triage, to-tickets, …), the caveman token-saving skill
family with its cavecrew subagents (JuliusBrussee/caveman, auto-activates), and the vendored
`run-tickets` and `add-todo` skills plus `orchestrator`/`swarm-planer` agents from
`dev-container/opencode/config/`. The first start needs network access for the installs;
later offline starts reuse the previous install.

## AI session storage

Credentials and session data are split:

- **Credentials** are bind-mounted from the host — `~/.local/share/opencode/auth.json`, `~/.local/share/opencode/account.json`, `~/.claude/.credentials.json`. Log in once on the host and every container inherits. Source files must exist before `docker compose up`; if you don't use one of the tools, comment out its overlay in `dev-container/docker-compose.yml`.
- **Session data** (opencode SQLite DB, claude project histories, transcripts, todos) lives at `.ai-sessions/` in the repo root — isolated from your host sessions, shared across all worktrees inside the container, persistent across `docker compose down`/`up`. Opencode and Claude internally namespace sessions by CWD, so each worktree still sees its own session list in the TUI picker.

`.ai-sessions/` is gitignored. **`git clean -fdx` will wipe it** — use `git clean -fdx -e .ai-sessions` if you want to preserve session history through a clean.

The container reads its default opencode model from `AGENT_DEFAULT_MODEL`, which you can set in `dev-container/.env`; without it the default is `anthropic/claude-opus-5`. It applies to every agent that does not pin a `model:` in its own frontmatter. The same file is where provider API keys go (`ANTHROPIC_API_KEY`, `OPENAI_API_KEY`, …) — `docker compose` loads all of it via `env_file: .env`, and opencode registers a provider as soon as it finds the key in the environment. Keys are only read from there, never committed: `dev-container/.env` is gitignored.

## Parallel worktrees for test isolation

Integration tests need isolated services. Each agent works in its own git worktree under `.worktrees/<name>/` and brings up a private inner stack there. See `dev-container-inner/AGENTS.md` for the full picture.

The pattern for running tests in a worktree:

```bash
cd .worktrees/<name>/
make dev-up
TEST_ENV_FILE=$PWD/.env.testing go test -race ./...
make dev-down
```

`make dev-up` from the **main checkout** exits 64 by design. The inner stack is for worktrees only. If you see exit code 64, you're in the wrong directory.

## Todos

Out-of-scope findings and "later" work go into the local todo list at `.ai/todo/` (`INDEX.md` lists open todos, `open/` and `archive/` hold the files). Load skill `add-todo` before adding, listing, or closing a todo. Todos are committed, so they travel with your branch and merge like code; close a todo in the same commit as its fix, and list any todos you filed in your final report.

## Layout

- `dev-container/` — outer container definition (sysbox-runc, long-lived)
- `dev-container-inner/` — per-worktree inner stack (compose files, lifecycle scripts)
- `cmd/__project_prefix__/` — main binary entrypoint (if skeleton was generated)
- `bootstrap/` — bootstrap scripts and interview protocol, kept as reference (KEEP_BOOTSTRAP=yes default); add more services later via `bootstrap/services/README.md`

## Template updates

This repo was scaffolded from a template and shares no git history with it, so template fixes
and new features never arrive on their own — you pull them in deliberately. Do not re-run
bootstrap; it is one-shot and would overwrite project code.

`.template-version` at the repo root records the sync point:

```bash
. ./.template-version    # TEMPLATE_REPO, TEMPLATE_VERSION, TEMPLATE_SHA, BOOTSTRAPPED_AT
```

To find out whether the template has moved on, clone it and compare:

```bash
. ./.template-version
UPSTREAM="$(mktemp -d)/ai-template"
git clone --depth 1 "${TEMPLATE_REPO}" "${UPSTREAM}"
if [ "$(cat "${UPSTREAM}/TEMPLATE_VERSION")" = "${TEMPLATE_VERSION}" ]; then
  echo "up to date at v${TEMPLATE_VERSION}"; rm -rf "${UPSTREAM}"
else
  sed -n '/^## Catch-up protocol/,/^## Adding an entry/p' "${UPSTREAM}/CHANGELOG.md"
fi
```

That prints the authoritative catch-up protocol. In short: every changelog entry numbered
above your recorded version carries a **Retrofit** block you apply by hand and a **Verify**
block you run afterwards. Apply them in ascending order, never skip one, and stop at the first
Verify failure. When finished, bump `TEMPLATE_VERSION` and `TEMPLATE_SHA` in `.template-version`
and commit them together with the retrofitted changes.
