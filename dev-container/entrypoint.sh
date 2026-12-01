#!/usr/bin/env bash
set -euo pipefail

sudo service docker start

# Docker auto-creates missing bind-mount sources as root. Reclaim ownership so
# uid 1000 (ubuntu) can write session data. No-op when host dirs already exist
# owned by uid 1000. Non-recursive: credential file overlays inside are untouched.
sudo chown ubuntu:ubuntu /home/ubuntu/.local/share/opencode /home/ubuntu/.claude 2>/dev/null || true

MCP_DIR="$HOME/.opencode"
MCP_PACKAGES=(
  "@upstash/context7-mcp"
  "@modelcontextprotocol/server-filesystem"
  "@playwright/mcp@latest"
)

needs_install=false
for pkg in "${MCP_PACKAGES[@]}"; do
  if [ ! -d "$MCP_DIR/node_modules/$pkg" ]; then
    needs_install=true
    break
  fi
done

if [ "$needs_install" = true ]; then
  echo "Installing MCP server packages..."
  npm install --prefix "$MCP_DIR" "${MCP_PACKAGES[@]}"
fi

# Agent skills + caveman plugin: refreshed to latest upstream on every start
# (deliberately unpinned). Both installers are idempotent. Targets resolve to
# ~/.config/opencode, which is bind-mounted from dev-container/opencode/config/
# on the host — a .gitignore there keeps installer output out of git, while
# hand-maintained agents/skills (orchestrator, swarm-planer, run-tickets) are
# tracked. Non-fatal: an offline start keeps whatever a previous start installed.
echo "Installing agent skills (mattpocock/skills, JuliusBrussee/caveman)..."
npx -y skills add mattpocock/skills -g -a opencode -s '*' -y --copy \
  || echo "WARNING: mattpocock/skills install failed (offline?) — keeping previous install."
npx -y github:JuliusBrussee/caveman -- --only opencode --non-interactive \
  || echo "WARNING: caveman install failed (offline?) — keeping previous install."

# Wrapper: launch opencode with a plugin-less config. OPENCODE_CONFIG (a single
# config file) does not isolate plugins — a separate config directory via
# OPENCODE_CONFIG_DIR does. The directory is bind-mounted from
# dev-container/opencode-plain/config/ on the host. Must keep the shebang
# (a single `echo` line without one will not exec reliably).
mkdir -p "$HOME/.local/bin"
cat > "$HOME/.local/bin/oc-plain" <<'EOF'
#!/usr/bin/env bash
export OPENCODE_CONFIG_DIR="$HOME/.config/opencode-plain"
exec opencode "$@"
EOF
chmod +x "$HOME/.local/bin/oc-plain"

cd /home/ubuntu/workspace
codegraph init

# Sanity check on the default model. opencode resolves {env:AGENT_DEFAULT_MODEL}
# in ~/.config/opencode/opencode.json but does not validate the result at load
# time: a value without a slash is accepted silently and only fails once a
# request is sent. Warn early so the cause is obvious. Advisory only — a bad
# value must not stop the container from starting.
#
# The warning goes to stderr *and* to a log file, because the opencode TUI
# clears the screen the moment it starts and a line printed here would never be
# read. The log sits beside the session data in ~/.local/share/opencode/, which
# is bind-mounted to the host, so it survives a container recreate. Logging is
# best-effort: a read-only or missing directory must not abort the start.
STARTUP_WARNINGS_LOG="$HOME/.local/share/opencode/startup-warnings.log"
warn_startup() {
  echo "$1" >&2
  {
    mkdir -p "$(dirname "$STARTUP_WARNINGS_LOG")" \
      && printf '%s %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" "$1" >> "$STARTUP_WARNINGS_LOG"
  } || true
}

case "${AGENT_DEFAULT_MODEL:-}" in
  */*) ;;
  *) warn_startup "WARN: AGENT_DEFAULT_MODEL='${AGENT_DEFAULT_MODEL:-}' is not in provider/model form; opencode will accept it silently and fail at request time" ;;
esac

exec opencode "$@"
