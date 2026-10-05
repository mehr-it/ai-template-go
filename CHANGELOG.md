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
