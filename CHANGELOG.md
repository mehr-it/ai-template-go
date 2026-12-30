# Template changelog

Changes to the `ai-template-go` template itself, written for the AI agent of a project that
was scaffolded from an older version of this template and now needs to catch up.

This is **not** your project's changelog. Bootstrap deletes this file from the scaffolded
repo so the `CHANGELOG.md` name stays free for your project's own release notes.

---

## How versioning works

| Artifact | Lives in | Meaning |
|---|---|---|
| `TEMPLATE_VERSION` | template repo root | Version the template is at right now. Single integer, bumped by exactly 1 per released change. |
| `.template-version` | scaffolded project root | Version that project was last synced to, plus the upstream repo URL and SHA. Written by bootstrap, updated by the catch-up protocol below. |

Integers — not SemVer, not git SHAs. Bootstrap resets git history by default, so a scaffolded
project shares no commits with the template and cannot order upstream SHAs. An integer is
orderable with no upstream history at hand.

Entries below are in **ascending order: oldest first, newest appended at the bottom**. This is
deliberately the opposite of a human-facing changelog, because the primary reader is an agent
running the catch-up protocol: *find your version, apply everything after it, top to bottom*.
Do not reverse the order.

Every entry carries a **Scope**:

| Scope | Meaning for a scaffolded project |
|---|---|
| `retrofit` | Apply the Retrofit block. Your project is missing something it wants. |
| `template-only` | No action. The change affects bootstrap or template docs, which your project no longer runs. Still bump your recorded version. |
| `breaking` | Apply the Retrofit block, but read it end to end first — it changes behaviour or a contract you may have built on. |

---

## Catch-up protocol

Run this from the root of the scaffolded project, on a clean working tree.

**1. Read your baseline.**

```bash
. ./.template-version
echo "baseline: v${TEMPLATE_VERSION} @ ${TEMPLATE_SHA} from ${TEMPLATE_REPO}"
```

If `.template-version` does not exist, see [Recovering a missing baseline](#recovering-a-missing-baseline) first.

**2. Fetch the current template.**

```bash
UPSTREAM="$(mktemp -d)/ai-template"
git clone --depth 1 "${TEMPLATE_REPO}" "${UPSTREAM}"
UPSTREAM_VERSION="$(cat "${UPSTREAM}/TEMPLATE_VERSION")"
echo "baseline v${TEMPLATE_VERSION} → upstream v${UPSTREAM_VERSION}"
```

If the two versions are equal, you are current. Stop here and delete `${UPSTREAM}`.

**3. Extract the entries you are missing.**

```bash
awk -v from="$((TEMPLATE_VERSION + 1))" '
  /^## \[[0-9]+\]/ { n = $0; sub(/^## \[/, "", n); sub(/\].*/, "", n); show = (n + 0 >= from + 0) }
  show
' "${UPSTREAM}/CHANGELOG.md"
```

**4. Apply them one at a time, in ascending order.** For each entry:

- Read Scope first. `template-only` needs no work; go to the next entry.
- Execute the Retrofit block. Paths in it are template paths — they are identical in your
  project except where an entry says otherwise. Where a Retrofit block copies a file out of
  `${UPSTREAM}`, that file may still contain `__PROJECT_…__` placeholders; rewrite them with
  your project's own values, which you can read back out of your existing files (module path
  from `go.mod`, lowercase prefix from `dev-container/.env`).
- Execute the Verify block. **If Verify fails, stop.** Do not continue to the next entry and
  do not bump the version. Report the failure with its output.
- Never skip an entry or apply entries out of order. Later retrofits assume earlier ones ran.

**5. Record the new baseline.**

```bash
sed -i "s|^TEMPLATE_VERSION=.*|TEMPLATE_VERSION=${UPSTREAM_VERSION}|" .template-version
sed -i "s|^TEMPLATE_SHA=.*|TEMPLATE_SHA=$(git -C "${UPSTREAM}" rev-parse HEAD)|" .template-version
rm -rf "${UPSTREAM}"
```

Commit `.template-version` together with the retrofitted changes, so the sync point and the
changes it represents land in the same commit.

---

## Recovering a missing baseline

Projects scaffolded before template v1 have no `.template-version`. Reconstruct it:

```bash
TEMPLATE_REPO="git@github.com:mehr-it/ai-template-go.git"
TEMPLATE_SHA="$(git log --grep='^Bootstrap from' -1 --pretty=%s | sed 's|.*@||')"
[ -n "${TEMPLATE_SHA}" ] || TEMPLATE_SHA=unknown

cat > .template-version <<EOF
TEMPLATE_REPO=${TEMPLATE_REPO}
TEMPLATE_VERSION=0
TEMPLATE_SHA=${TEMPLATE_SHA}
BOOTSTRAPPED_AT=unknown
EOF
```

`TEMPLATE_VERSION=0` means "pre-versioned": every entry in this file applies to you. Start the
catch-up protocol at step 2. If your fork's URL differs from the default above, use your own.

---

## Adding an entry (template maintainers only)

Any change to this template that a scaffolded project would want gets an entry here. Changes
that only a fresh bootstrap can consume — new interview questions, new service snippets,
rewrites of `bootstrap/` — still get an entry, scoped `template-only`, so the version line
stays unbroken.

In the **same commit** as the change:

1. Append the entry at the **bottom** of this file.
2. Bump `TEMPLATE_VERSION` by exactly 1 to match the entry's number. Never reuse or skip a number.

Entry skeleton:

```markdown
## [N] YYYY-MM-DD — Imperative title

**Scope:** retrofit | template-only | breaking
**Touches:** `path/one`, `path/two`

### What changed

One paragraph. Concrete, no adjectives.

### Why it matters

What breaks, leaks, or stays missing without it. Skip if self-evident from the title.

### Retrofit

Numbered steps a downstream agent can execute without reading the template's diff. Copyable
shell where possible. `None — nothing to apply.` for `template-only`.

### Verify

A command that exits non-zero or prints FAIL when the retrofit did not take. `None.` for
`template-only`.
```

Retrofit blocks may contain `__PROJECT_…__` placeholders where a downstream agent must
substitute its own values; bootstrap deletes this file from the target before the
placeholder sweep runs, so they cannot leak into a fresh project.

---

## [1] 2026-09-05 — Introduce template versioning and this changelog

**Scope:** retrofit
**Touches:** `CHANGELOG.md`, `TEMPLATE_VERSION`, `.template-version`, `AGENTS.md`, `bootstrap/AGENTS.md`, `bootstrap/AGENTS.md.tpl`, `README.md`

### What changed

The template now carries a version number in `TEMPLATE_VERSION` and this changelog. Bootstrap
gained a new step 12 that stamps `.template-version` into the scaffolded project (upstream repo
URL, version, SHA, date) and removes `TEMPLATE_VERSION` and `CHANGELOG.md` from it; former steps
12–16 shifted to 13–17. The generated root `AGENTS.md` gained a **Template updates** section
pointing at the catch-up protocol above.

### Why it matters

Before this, the only trace of a project's template origin was the `Bootstrap from …@<sha>`
commit subject — absent entirely when the owner answered `COMMIT=no`, and unusable for ordering
because a scaffolded repo has none of the template's history. Projects had no way to tell which
template fixes they were missing, so template improvements never reached them.

### Retrofit

1. Create the baseline file (from your project root, with `${UPSTREAM}` cloned per step 2 of the
   catch-up protocol):

   ```bash
   cat > .template-version <<EOF
   TEMPLATE_REPO=${TEMPLATE_REPO}
   TEMPLATE_VERSION=1
   TEMPLATE_SHA=$(git -C "${UPSTREAM}" rev-parse HEAD)
   BOOTSTRAPPED_AT=unknown
   EOF
   ```

2. Replace the tail of your root `AGENTS.md`. If it still ends with the old `## Bootstrap
   history` section ("Template updates are cherry-picked manually. No re-bootstrap."), delete
   that section **first** — the new one supersedes it, and appending before deleting makes the
   two indistinguishable by position. Then append the replacement, which is placeholder-free
   and copies verbatim:

   ```bash
   printf '\n' >> AGENTS.md
   sed -n '/^## Template updates/,$p' "${UPSTREAM}/bootstrap/AGENTS.md.tpl" >> AGENTS.md
   ```

3. Commit both files.

### Verify

```bash
. ./.template-version
if [ "${TEMPLATE_VERSION}" = "1" ] && [ -n "${TEMPLATE_REPO}" ] && [ -n "${TEMPLATE_SHA}" ] \
   && grep -q '^## Template updates' AGENTS.md \
   && ! grep -q '^## Bootstrap history' AGENTS.md; then
  echo "OK: baseline recorded at v1, AGENTS.md carries the catch-up section"
else
  echo "FAIL: .template-version incomplete or AGENTS.md not updated"
fi
```

## [2] 2026-10-05 — Install agent skills and custom subagents into the dev container

**Scope:** retrofit
**Touches:** `dev-container/entrypoint.sh`, `dev-container/opencode/config/.gitignore`, `dev-container/opencode/config/agents/orchestrator.md`, `dev-container/opencode/config/agents/swarm-planer.md`, `dev-container/opencode/config/skills/run-tickets/SKILL.md`, `bootstrap/AGENTS.md.tpl`, `README.md`

### What changed

The container entrypoint now installs two upstream skill sets on every start, unpinned and
idempotent: all skills from `mattpocock/skills` via `npx -y skills add mattpocock/skills -g
-a opencode -s '*' -y --copy`, and the caveman skill family plus cavecrew subagents via the
native opencode installer `npx -y github:JuliusBrussee/caveman -- --only opencode
--non-interactive`. Install failures are non-fatal; an offline start keeps the previous
install. Three hand-maintained files are vendored into `dev-container/opencode/config/`
(delivered by the existing bind mount to the container's `~/.config/opencode`): the
`orchestrator` and `swarm-planer` agents and the `run-tickets` skill. A `.gitignore` in that
directory ignores everything installer-written and whitelists only the vendored files; the
old `.gitkeep` is gone. `bootstrap/AGENTS.md.tpl` documents the setup in the generated
project `AGENTS.md`, and the template `README.md` notes that the first `docker compose up`
needs network access.

### Why it matters

Without it, agents in the container run bare: no engineering skills, no token-saving caveman
voice, no cavecrew/orchestrator subagents, and anything the installers write into the bind
mount would get committed by accident.

### Retrofit

1. Clone the template and copy the vendored config directory:

   ```bash
   . ./.template-version
   UPSTREAM="$(mktemp -d)/ai-template"
   git clone --depth 1 "${TEMPLATE_REPO}" "${UPSTREAM}"
   mkdir -p dev-container/opencode/config
   cp -r "${UPSTREAM}/dev-container/opencode/config/." dev-container/opencode/config/
   rm -f dev-container/opencode/config/.gitkeep
   ```

2. Splice the installer block into `dev-container/entrypoint.sh`, immediately before the
   `# Wrapper: launch opencode` comment:

   ```bash
   sed -n '/^# Agent skills + caveman plugin/,/caveman install failed/p' \
     "${UPSTREAM}/dev-container/entrypoint.sh" > /tmp/skills-block
   printf '\n' >> /tmp/skills-block
   awk 'NR==FNR{block=block $0 ORS; next} /^# Wrapper: launch opencode/{printf "%s", block} {print}' \
     /tmp/skills-block dev-container/entrypoint.sh > /tmp/entrypoint.new \
     && mv /tmp/entrypoint.new dev-container/entrypoint.sh && chmod +x dev-container/entrypoint.sh
   ```

   If your entrypoint diverged and the `# Wrapper: launch opencode` anchor is gone, insert the
   block from the upstream file by hand after the MCP package install section.

3. Add the skills note to the root `AGENTS.md`, after the sentence ending
   "Run your agent from there.":

   ```bash
   sed -n '/^On every container start the entrypoint installs/,/reuse the previous install\./p' \
     "${UPSTREAM}/bootstrap/AGENTS.md.tpl" > /tmp/skills-note
   sed -i '/Run your agent from there\.$/{r /tmp/skills-note
   }' AGENTS.md
   printf 'check AGENTS.md: the inserted paragraph needs a blank line before it\n'
   ```

4. Restart the container (`docker compose up -d --force-recreate` in `dev-container/`) with
   network access so the first install runs.

### Verify

```bash
fail=0
for f in dev-container/opencode/config/.gitignore \
         dev-container/opencode/config/agents/orchestrator.md \
         dev-container/opencode/config/agents/swarm-planer.md \
         dev-container/opencode/config/skills/run-tickets/SKILL.md; do
  [ -f "$f" ] || { echo "FAIL: $f missing"; fail=1; }
done
grep -q 'skills add mattpocock/skills' dev-container/entrypoint.sh || { echo "FAIL: entrypoint lacks mattpocock installer"; fail=1; }
grep -q 'github:JuliusBrussee/caveman' dev-container/entrypoint.sh || { echo "FAIL: entrypoint lacks caveman installer"; fail=1; }
bash -n dev-container/entrypoint.sh || { echo "FAIL: entrypoint syntax error"; fail=1; }
grep -q 'On every container start the entrypoint installs' AGENTS.md || { echo "FAIL: AGENTS.md note missing"; fail=1; }
[ "$fail" -eq 0 ] && echo "OK: skills + agents retrofit applied" || echo "FAIL"
```

## [3] 2026-10-05 — Fix the plugin-less opencode wrapper (oc-plain)

**Scope:** retrofit
**Touches:** `dev-container/entrypoint.sh`, `dev-container/docker-compose.yml`, `dev-container/opencode-plain/config/.gitignore`

### What changed

The `opencode-ohno` wrapper never worked: it exported `OPENCODE_CONFIG` pointing at
`~/.config/opencode/opencode-no-open-agent.jsonc`, a file no part of the template creates — and
a single config file does not suppress plugins installed in the config directory anyway. The
wrapper is replaced by `oc-plain`, which exports
`OPENCODE_CONFIG_DIR="$HOME/.config/opencode-plain"` so opencode runs from a separate,
plugin-free config directory. That directory is bind-mounted from the new
`dev-container/opencode-plain/config/` on the host; a tracked `.gitignore` there keeps runtime
artifacts (`node_modules/`, `package.json`, lockfiles, user `opencode.jsonc`) out of git and
makes the mount source exist with the right owner before docker can auto-create it as root.

### Why it matters

Without it, there is no working way to launch opencode without plugins inside the container:
`opencode-ohno` points at a nonexistent file, and plugins from the default
`~/.config/opencode` load regardless.

### Retrofit

1. Clone the template and copy the new config directory:

   ```bash
   . ./.template-version
   UPSTREAM="$(mktemp -d)/ai-template"
   git clone --depth 1 "${TEMPLATE_REPO}" "${UPSTREAM}"
   mkdir -p dev-container/opencode-plain/config
   cp "${UPSTREAM}/dev-container/opencode-plain/config/.gitignore" \
      dev-container/opencode-plain/config/.gitignore
   ```

2. Add the bind mount to `dev-container/docker-compose.yml`, directly after the existing
   `./opencode/config/` volume line:

   ```yaml
         # Plugin-less opencode config dir for the oc-plain wrapper (see
         # entrypoint.sh). Selected via OPENCODE_CONFIG_DIR.
         - ./opencode-plain/config/:/home/ubuntu/.config/opencode-plain
   ```

3. Replace the wrapper block in `dev-container/entrypoint.sh` (from the
   `# Wrapper: launch opencode` comment through `chmod +x "$HOME/.local/bin/opencode-ohno"`)
   with the upstream block:

   ```bash
   sed -n '/^# Wrapper: launch opencode/,/^chmod +x "\$HOME\/\.local\/bin\/oc-plain"/p' \
     "${UPSTREAM}/dev-container/entrypoint.sh" > /tmp/oc-plain-block
   awk 'NR==FNR{block=block $0 ORS; next}
   /^# Wrapper: launch opencode/{skip=1; printf "%s", block}
   /^chmod \+x "\$HOME\/\.local\/bin\/opencode-ohno"/{skip=0; next}
   !skip' /tmp/oc-plain-block dev-container/entrypoint.sh > /tmp/entrypoint.new \
     && mv /tmp/entrypoint.new dev-container/entrypoint.sh && chmod +x dev-container/entrypoint.sh
   ```

   If your entrypoint diverged and the `# Wrapper: launch opencode` anchor or the
   `opencode-ohno` lines are gone, delete any old wrapper by hand and insert the upstream
   block before the `cd /home/ubuntu/workspace` line.

4. Recreate the container (`docker compose up -d --force-recreate` in `dev-container/`) so
   the new mount and wrapper take effect.

### Verify

```bash
fail=0
grep -q 'OPENCODE_CONFIG_DIR="\$HOME/.config/opencode-plain"' dev-container/entrypoint.sh \
  || { echo "FAIL: entrypoint lacks oc-plain wrapper"; fail=1; }
! grep -q 'opencode-ohno' dev-container/entrypoint.sh \
  || { echo "FAIL: old opencode-ohno wrapper still present"; fail=1; }
grep -q 'opencode-plain/config/:/home/ubuntu/.config/opencode-plain' dev-container/docker-compose.yml \
  || { echo "FAIL: compose mount missing"; fail=1; }
[ -f dev-container/opencode-plain/config/.gitignore ] \
  || { echo "FAIL: opencode-plain config dir missing"; fail=1; }
bash -n dev-container/entrypoint.sh || { echo "FAIL: entrypoint syntax error"; fail=1; }
[ "$fail" -eq 0 ] && echo "OK: oc-plain retrofit applied" || echo "FAIL"
```

## [4] 2026-11-10 — Read the container's default opencode model from AGENT_DEFAULT_MODEL

**Scope:** retrofit
**Touches:** `dev-container/opencode/config/opencode.json`, `dev-container/opencode/config/.gitignore`, `dev-container/docker-compose.yml`, `dev-container/.env.example`, `dev-container/entrypoint.sh`, `dev-container/opencode/config/agents/orchestrator.md`, `dev-container/opencode/config/agents/swarm-planer.md`, `bootstrap/AGENTS.md.tpl`

### What changed

The default model for opencode inside the container is no longer pinned per agent. A new
tracked `dev-container/opencode/config/opencode.json` sets the top-level `model` key to
`{env:AGENT_DEFAULT_MODEL}`, the deny-all `.gitignore` in that directory whitelists the file,
and `dev-container/docker-compose.yml` passes the variable into the container as
`AGENT_DEFAULT_MODEL=${AGENT_DEFAULT_MODEL:-anthropic/claude-opus-5}`. The
`model: anthropic/claude-opus-5` frontmatter line is gone from the `orchestrator` and
`swarm-planer` agents, so both now follow that default. `dev-container/entrypoint.sh` warns
when the variable contains no slash — non-fatally, and to both stderr and
`~/.local/share/opencode/startup-warnings.log`, because the opencode TUI clears the screen
before a line on stderr can be read — and
`dev-container/.env.example` documents both the variable and the fact that provider API keys
placed in `dev-container/.env` already reach the container through the existing
`env_file: .env`. The file is `.json`, not `.jsonc`, because the root `.gitignore` ignores
`opencode.jsonc` globally.

### Why it matters

Switching models previously meant editing every agent file, because an agent's frontmatter
`model:` always overrides the top-level `model` key — which is why those two lines had to go.
Nothing changes for a project that sets nothing: the compose fallback is the model that was
pinned before. The fallback also matters because `{env:VAR}` resolves an unset variable to the
empty string with no warning, and opencode does not validate the model string at load time;
the entrypoint guard catches a malformed value that would otherwise surface as a failure on the
first request. Keys are the other half: opencode auto-registers a catalog provider as soon as
its documented variable (for example `ANTHROPIC_API_KEY`) is present in the environment, so a
key in `dev-container/.env` is enough to use that provider. To opt an agent back out, re-add
`model:` to its frontmatter.

### Retrofit

1. Clone the template and copy the new config file in. Add the whitelist line **before**
   `git add`, or the file stays ignored:

   ```bash
   . ./.template-version
   UPSTREAM="$(mktemp -d)/ai-template"
   git clone --depth 1 "${TEMPLATE_REPO}" "${UPSTREAM}"
   grep -qx '!opencode.json' dev-container/opencode/config/.gitignore \
     || sed -i '/^!\.gitignore$/a !opencode.json' dev-container/opencode/config/.gitignore
   cp "${UPSTREAM}/dev-container/opencode/config/opencode.json" \
      dev-container/opencode/config/opencode.json
   ```

   If your project already keeps its own `opencode.json` there, merge the `model` key into it
   instead of overwriting — opencode deep-merges configs, and this directory is the lowest
   precedence layer, so a workspace-level `opencode.json(c)` still wins.

2. Add the environment line to `dev-container/docker-compose.yml`, after the existing `GID`
   entry in the `environment:` block:

   ```bash
   if ! grep -q 'AGENT_DEFAULT_MODEL' dev-container/docker-compose.yml; then
     awk '/^      - GID=/ { print; print "      - AGENT_DEFAULT_MODEL=${AGENT_DEFAULT_MODEL:-anthropic/claude-opus-5}"; next } { print }' \
       dev-container/docker-compose.yml > /tmp/compose.new \
       && mv /tmp/compose.new dev-container/docker-compose.yml
   fi
   ```

   If your `environment:` block diverged and the `GID` anchor is gone, add the line by hand.

3. Append the upstream documentation block to `dev-container/.env.example`. It is
   placeholder-free and copies verbatim:

   ```bash
   if ! grep -q 'AGENT_DEFAULT_MODEL' dev-container/.env.example; then
     printf '\n' >> dev-container/.env.example
     sed -n '/^# Default model for opencode/,$p' "${UPSTREAM}/dev-container/.env.example" \
       >> dev-container/.env.example
   fi
   ```

   Your own `dev-container/.env` needs no edit — the compose fallback supplies the default.

4. Splice the model guard into `dev-container/entrypoint.sh`, immediately after the
   `codegraph init` line. That line is the anchor precisely because it occurs exactly once:
   `exec opencode "$@"` would be the more obvious choice, but it appears twice at column 0 —
   once inside the `oc-plain` heredoc and once as the real exec — so anchoring on it injects
   the guard twice, the second copy landing inside the generated wrapper script.

   ```bash
   if ! grep -q 'AGENT_DEFAULT_MODEL' dev-container/entrypoint.sh; then
     printf '\n' > /tmp/model-guard
     sed -n '/^# Sanity check on the default model/,/^esac$/p' \
       "${UPSTREAM}/dev-container/entrypoint.sh" >> /tmp/model-guard
     awk 'NR==FNR{block=block $0 ORS; next} {print} /^codegraph init$/{printf "%s", block}' \
       /tmp/model-guard dev-container/entrypoint.sh > /tmp/entrypoint.new \
       && mv /tmp/entrypoint.new dev-container/entrypoint.sh \
       && chmod +x dev-container/entrypoint.sh
   fi
   ```

   The leading blank line in `/tmp/model-guard` separates the guard from `codegraph init`; the
   blank line that already preceded `exec opencode "$@"` then separates the guard from the exec.

   If your entrypoint has no `codegraph init` line, paste the whole block — comment, log helper
   and `case` — from the upstream file anywhere before whatever launches opencode.

5. Delete the pinned model from both agents. The range restricts the deletion to the
   frontmatter, so a `model:` line inside the prose body survives:

   ```bash
   sed -i '1,/^---$/{/^model:/d}' \
     dev-container/opencode/config/agents/orchestrator.md \
     dev-container/opencode/config/agents/swarm-planer.md
   ```

   Any other agent file that pins a model keeps its pin — that is the documented opt-out.

6. Add the note to your root `AGENTS.md`, after the credential/session-storage bullets. The
   temp file starts with a blank line so the note becomes its own paragraph instead of merging
   into the end of the `.ai-sessions` one:

   ```bash
   if ! grep -q 'AGENT_DEFAULT_MODEL' AGENTS.md; then
     printf '\n' > /tmp/model-note
     sed -n '/^The container reads its default opencode model/p' \
       "${UPSTREAM}/bootstrap/AGENTS.md.tpl" >> /tmp/model-note
     sed -i '/^`\.ai-sessions\/` is gitignored\./r /tmp/model-note' AGENTS.md
   fi
   ```

   If your `AGENTS.md` has drifted and the `.ai-sessions` anchor is gone, the `sed` matches
   nothing and inserts nothing; add the paragraph wherever your file documents
   `dev-container/.env`.

7. Recreate the container (`docker compose up -d --force-recreate` in `dev-container/`) so the
   new environment variable reaches opencode.

### Verify

The `AGENTS.md` check looks in two places on purpose: a bootstrapped project carries the note in
its root `AGENTS.md`, while the template repo itself carries it in `bootstrap/AGENTS.md.tpl`.

```bash
fail=0
if command -v jq >/dev/null 2>&1; then
  jq -e '.model == "{env:AGENT_DEFAULT_MODEL}"' dev-container/opencode/config/opencode.json >/dev/null \
    || { echo "FAIL: opencode.json missing, unparseable, or not reading {env:AGENT_DEFAULT_MODEL}"; fail=1; }
else
  echo "SKIP: jq unavailable — reading opencode.json as text instead"
  grep -q '{env:AGENT_DEFAULT_MODEL}' dev-container/opencode/config/opencode.json \
    || { echo "FAIL: opencode.json has no {env:AGENT_DEFAULT_MODEL} value"; fail=1; }
fi
if docker compose version >/dev/null 2>&1; then
  docker compose -f dev-container/docker-compose.yml config 2>/dev/null | grep -q 'AGENT_DEFAULT_MODEL' \
    || { echo "FAIL: compose does not render AGENT_DEFAULT_MODEL"; fail=1; }
else
  echo "SKIP: docker compose unavailable — reading the compose file as text instead"
  grep -q 'AGENT_DEFAULT_MODEL' dev-container/docker-compose.yml \
    || { echo "FAIL: compose file has no AGENT_DEFAULT_MODEL line"; fail=1; }
fi
bash -n dev-container/entrypoint.sh || { echo "FAIL: entrypoint syntax error"; fail=1; }
grep -q 'AGENT_DEFAULT_MODEL' dev-container/entrypoint.sh \
  || { echo "FAIL: entrypoint lacks the model guard"; fail=1; }
grep -q 'startup-warnings.log' dev-container/entrypoint.sh \
  || { echo "FAIL: entrypoint guard does not log the warning to startup-warnings.log"; fail=1; }
guards=$(grep -c '^# Sanity check on the default model' dev-container/entrypoint.sh || true)
[ "$guards" -eq 1 ] \
  || { echo "FAIL: model guard appears ${guards} times in the entrypoint, expected exactly 1"; fail=1; }
grep -q 'AGENT_DEFAULT_MODEL' AGENTS.md bootstrap/AGENTS.md.tpl 2>/dev/null \
  || { echo "FAIL: no AGENTS.md note about AGENT_DEFAULT_MODEL — step 6 did not apply"; fail=1; }
for a in orchestrator swarm-planer; do
  ! grep -q '^model:' "dev-container/opencode/config/agents/${a}.md" \
    || { echo "FAIL: ${a}.md still pins a model"; fail=1; }
done
[ "$fail" -eq 0 ] && echo "OK: AGENT_DEFAULT_MODEL retrofit applied" || echo "FAIL"
```

## [5] 2026-12-30 — Add the add-todo skill and the .ai/todo local todo list

**Scope:** retrofit
**Touches:** `dev-container/opencode/config/skills/add-todo/SKILL.md`, `dev-container/opencode/config/.gitignore`, `dev-container/opencode/config/skills/run-tickets/SKILL.md`, `bootstrap/AGENTS.md.tpl`

### What changed

A new vendored skill, `add-todo`, defines a committed, per-repo todo list at `.ai/todo/`:
`INDEX.md` lists open todos one line each, `open/` holds the open todo files, and `archive/`
holds closed ones as the history. Todo files are named `YYYY-MM-DD-<slug>.md`, carry `created`
and `source` front-matter (no priority), and have `## What`, `## Why / context` and
`## Done when` sections. Closing a todo appends a `## Resolution` section, moves the file to
`archive/` with `git mv` and removes its `INDEX.md` line, all in the same commit as the fix;
dropping and promoting to a spec or tickets work the same way. The skill creates the
directories lazily on first use, so no bootstrap step is involved. The deny-all `.gitignore`
in `dev-container/opencode/config/` whitelists the new skill. The `run-tickets`
implementing-subagent contract now tells subagents to file out-of-scope findings with
`add-todo` (previously "if the repo has one") and to list them in their report. The generated
root `AGENTS.md` gains a short **Todos** section after the worktree section, and the skills
paragraph names `add-todo` alongside `run-tickets`.

### Why it matters

Without it, out-of-scope findings made mid-task are either fixed outside the task's scope or
lost when the session ends. Session-local todo tools do not survive the session and do not
cross worktrees; a committed directory with date-prefixed filenames merges with branches
without collisions. Without the whitelist line the skill file stays ignored and never reaches
git.

### Retrofit

1. Clone the template, whitelist the skill **before** copying it, then copy it in:

   ```bash
   . ./.template-version
   UPSTREAM="$(mktemp -d)/ai-template"
   git clone --depth 1 "${TEMPLATE_REPO}" "${UPSTREAM}"
   if ! grep -qx '!skills/add-todo/' dev-container/opencode/config/.gitignore; then
     printf '!skills/add-todo/\n!skills/add-todo/**\n' >> dev-container/opencode/config/.gitignore
   fi
   mkdir -p dev-container/opencode/config/skills/add-todo
   cp "${UPSTREAM}/dev-container/opencode/config/skills/add-todo/SKILL.md" \
      dev-container/opencode/config/skills/add-todo/SKILL.md
   ```

2. Update the `run-tickets` skill. If you never modified it, copy the upstream file over it:

   ```bash
   cp "${UPSTREAM}/dev-container/opencode/config/skills/run-tickets/SKILL.md" \
      dev-container/opencode/config/skills/run-tickets/SKILL.md
   ```

   If you did modify it, edit by hand instead: in the implementing-subagent contract, make the
   out-of-scope bullet read "load skill `add-todo` and file each as a todo in `.ai/todo/`; do
   not fix them. List the todos filed in the report.", and add "todos filed" to the report
   bullet.

3. Insert the **Todos** section into your root `AGENTS.md`, directly before `## Layout`. It is
   placeholder-free and copies verbatim:

   ```bash
   if ! grep -q '^## Todos' AGENTS.md; then
     sed -n '/^## Todos/,/^## Layout/{/^## Layout/!p}' "${UPSTREAM}/bootstrap/AGENTS.md.tpl" \
       > /tmp/todos-section
     sed -i '/^## Layout/{
   e cat /tmp/todos-section
   }' AGENTS.md
   fi
   ```

   If your `AGENTS.md` has no `## Layout` heading, paste the section from the upstream file
   wherever your file describes the workflow. Optionally also add `add-todo` to the paragraph
   that lists the vendored skills.

4. Do not create `.ai/todo/`; the skill creates it on first use. Recreate the container
   (`docker compose up -d --force-recreate` in `dev-container/`) or restart opencode so the
   new skill is picked up.

### Verify

The `AGENTS.md` check looks in two places on purpose: a bootstrapped project carries the
section in its root `AGENTS.md`, while the template repo itself carries it in
`bootstrap/AGENTS.md.tpl`.

```bash
fail=0
f=dev-container/opencode/config/skills/add-todo/SKILL.md
[ -f "$f" ] || { echo "FAIL: $f missing"; fail=1; }
grep -q '^name: add-todo$' "$f" 2>/dev/null || { echo "FAIL: $f has no name: add-todo frontmatter"; fail=1; }
! git check-ignore -q "$f" || { echo "FAIL: $f is gitignored — whitelist missing"; fail=1; }
grep -q 'load skill `add-todo`' dev-container/opencode/config/skills/run-tickets/SKILL.md \
  || { echo "FAIL: run-tickets does not point at add-todo"; fail=1; }
grep -q '^## Todos' AGENTS.md bootstrap/AGENTS.md.tpl 2>/dev/null \
  || { echo "FAIL: no Todos section in AGENTS.md — step 3 did not apply"; fail=1; }
! git check-ignore -q .ai/todo/INDEX.md || { echo "FAIL: .ai/todo/ is gitignored"; fail=1; }
[ "$fail" -eq 0 ] && echo "OK: add-todo retrofit applied" || echo "FAIL"
```
