#!/usr/bin/env bash
# Install the pstack Codex flow as loose skills, the path that works without
# wiring up a marketplace. Copies rather than symlinks, because symlinks on
# Windows need developer mode or an elevated shell.
#
#   bash codex/scripts/install.sh            # install
#   bash codex/scripts/install.sh --dry-run  # show what would happen
set -euo pipefail

DRY=0
[ "${1:-}" = "--dry-run" ] && DRY=1

HERE=$(cd "$(dirname "$0")/.." && pwd)
SKILLS_DEST="${AGENTS_HOME:-$HOME/.agents}/skills"
AGENTS_DEST="${CODEX_HOME:-$HOME/.codex}/agents"

say() { printf '%s\n' "$*"; }
run() { if [ "$DRY" = 1 ]; then say "  would: $*"; else "$@"; fi; }

say "pstack -> Codex"
say "  skills: $HERE/skills/*  ->  $SKILLS_DEST/"
say "  roles:  $HERE/agents/*.toml  ->  $AGENTS_DEST/"
say ""

run mkdir -p "$SKILLS_DEST" "$AGENTS_DEST"

n=0
for d in "$HERE"/skills/*/; do
  s=$(basename "$d")
  run rm -rf "$SKILLS_DEST/$s"
  run cp -r "$d" "$SKILLS_DEST/$s"
  n=$((n + 1))
done
say "installed $n skills"

for f in "$HERE"/agents/*.toml; do
  run cp "$f" "$AGENTS_DEST/$(basename "$f")"
done
say "installed $(ls "$HERE"/agents/*.toml | wc -l) agent roles"

cat <<'EOF'

Add this to ~/.codex/config.toml to register the agent roles. This script does
not edit your config, so paste it yourself (or let $setup-pstack do it):

[agents]
enabled = true

[agents.poteto-agent]
config_file = "~/.codex/agents/poteto-agent.toml"
description = "poteto-mode's full agent style for delegated work"

[agents.comment-sicko]
config_file = "~/.codex/agents/comment-sicko.toml"
description = "read-only comment reviewer, invoked through $no-comments"

Then run $setup-pstack to pick models per role.
EOF
