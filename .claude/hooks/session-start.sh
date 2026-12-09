#!/bin/bash
# ABOUTME: SessionStart hook that installs the Bun dependencies of the plugin skill scripts for cloud sessions.
# ABOUTME: Each project is reinstalled only when its manifest, its lockfile or this hook has changed since its last install.
set -euo pipefail

if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
  exit 0
fi

cd "${CLAUDE_PROJECT_DIR:-.}"

# Global tool: install Bun only when it is missing, at the version these lockfiles were tested with
if ! command -v bun >/dev/null 2>&1; then
  npm install -g bun@1.4.4
fi

bun_projects=(
  harness/pstack/claude-code/skills/poteto-mode/scripts
  orchestrate/skills/orchestrate/scripts
  pstack/skills/poteto-mode/scripts
)

for d in "${bun_projects[@]}"; do
  # Each project's check lives in its node_modules, which the install fills
  hashes="$d/node_modules/.session-start.sha256"
  if ! sha256sum --check --status "$hashes" 2>/dev/null; then
    # Delete the old hashes first, so a failed install runs again next time
    rm -f "$hashes"

    # --frozen-lockfile fails if bun.lock is out of date, so the committed lockfile is never rewritten
    (cd "$d" && bun install --frozen-lockfile)

    # List this script and every file that decides what gets installed
    sha256sum .claude/hooks/session-start.sh "$d/package.json" "$d/bun.lock" > "$hashes"
  fi
done
