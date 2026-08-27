#!/usr/bin/env bash
# Codex port: generate agents/openai.yaml per skill and the two agent role TOMLs.
# The skill list mirrors which Cursor skills carried disable-model-invocation:
# true, recorded here because that key is stripped from the Codex frontmatter.
set -euo pipefail
cd "$(dirname "$0")/.."

# Skills that were explicit-invocation-only on Cursor (39 of 44).
EXPLICIT_ONLY=$(grep -l '^disable-model-invocation: true$' cursor/skills/*/SKILL.md \
  | sed 's|^cursor/skills/||; s|/SKILL\.md$||')

count=0
for s in $EXPLICIT_ONLY; do
  dir="codex/skills/$s/agents"
  mkdir -p "$dir"
  if [ "$s" = "poteto-mode" ]; then
    cat > "$dir/openai.yaml" <<'EOF'
interface:
  display_name: "Poteto Mode"
  short_description: "Rigorous agent style with 23 task playbooks"
  default_prompt: "Use $poteto-mode to work on this the rigorous way."
policy:
  allow_implicit_invocation: false
EOF
  else
    cat > "$dir/openai.yaml" <<EOF
policy:
  allow_implicit_invocation: false
EOF
  fi
  count=$((count + 1))
done
echo "wrote $count agents/openai.yaml files"

# --- agent roles as standalone TOML, per ~/.codex/agents convention ---
mkdir -p codex/agents

body() { sed '1{/^---$/!q};1,/^---$/d' "$1"; }  # strip YAML frontmatter

{
  printf 'name = "poteto-agent"\n'
  printf 'description = "Routing target for $poteto-mode and any request for poteto'"'"'s style. Reads the poteto-mode SKILL.md in full before any work, including its inline Principles index. A plain subagent skips that read and drifts."\n'
  printf 'developer_instructions = %s\n' "'''"
  printf 'You are operating as poteto-mode'"'"'s full agent style. Read `~/.agents/skills/poteto-mode/SKILL.md` in full before doing any work, including its inline Principles index. Navigate to a leaf `principle-*` skill whenever you apply that principle.\n'
  printf '%s\n' "'''"
} > codex/agents/poteto-agent.toml

{
  printf 'name = "comment-sicko"\n'
  printf 'description = "A deranged comment-hater that savors deletion and condemns workaround code. Read-only reviewer; it reports findings and never edits."\n'
  printf 'sandbox_mode = "read-only"\n'
  printf 'developer_instructions = %s\n' "'''"
  body codex/agents/comment-sicko.md
  printf '%s\n' "'''"
} > codex/agents/comment-sicko.toml

rm -f codex/agents/comment-sicko.md codex/agents/poteto-agent.md
echo "wrote codex/agents/*.toml"
