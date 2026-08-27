#!/usr/bin/env bash
# Cursor -> Codex/ChatGPT mechanical pass. Idempotent.
# Codex frontmatter carries only name + description; explicit-only invocation
# moves to agents/openai.yaml (policy.allow_implicit_invocation: false).
set -euo pipefail
cd "$(dirname "$0")/../codex"

md() { find skills agents -name '*.md'; }

# --- frontmatter: strip Cursor-only keys ---
md | xargs sed -i \
  -e '/^disable-model-invocation: /d' \
  -e '/^mode: true$/d' \
  -e '/^icon: /d' \
  -e '/^color: /d' \
  -e '/^reminder: /d' \
  -e '/^is_background: /d'
sed -i 's/^name: Poteto Mode$/name: poteto-mode/' skills/poteto-mode/SKILL.md
sed -i 's/^name: Comment Sicko$/name: comment-sicko/' agents/comment-sicko.md

# --- config + install paths ---
md | xargs sed -i \
  -e 's|`~/\.cursor/rules/pstack-models\.mdc`|the pstack models section of `~/.codex/AGENTS.md`|g' \
  -e 's|~/\.cursor/rules/pstack-models\.mdc|the pstack models section of ~/.codex/AGENTS.md|g' \
  -e 's|~/\.cursor/skills/|~/.agents/skills/|g' \
  -e 's|~/\.cursor/plugins/|~/.agents/plugins/|g' \
  -e 's|\.cursor/skills/|.agents/skills/|g' \
  -e 's|\.cursor/settings\.json|~/.codex/config.toml|g' \
  -e 's|~/\.cursor/projects/|~/.codex/sessions/|g'

# --- model slugs: <model>@<reasoning effort> ---
md | xargs sed -i \
  -e 's/`grok-4\.6-fast-xhigh`/`gpt-5.6-terra@high`/g' \
  -e 's/\bgrok-4\.6-fast-xhigh\b/gpt-5.6-terra@high/g' \
  -e 's/`gpt-5\.6-sol-max`/`gpt-5.6-sol@high`/g' \
  -e 's/\bgpt-5\.6-sol-max\b/gpt-5.6-sol@high/g' \
  -e 's/`claude-fable-5-thinking-max`/`gpt-5.6-sol@xhigh`/g' \
  -e 's/\bclaude-fable-5-thinking-max\b/gpt-5.6-sol@xhigh/g' \
  -e 's/`claude-opus-5-thinking-xhigh`/`gpt-5.6-luna@xhigh`/g' \
  -e 's/\bclaude-opus-5-thinking-xhigh\b/gpt-5.6-luna@xhigh/g'

# --- tool + subagent vocabulary ---
md | xargs sed -i \
  -e 's/`subagent_type`: `generalPurpose`/role: no custom role, a plain subagent/g' \
  -e 's/subagent_type: "generalPurpose"/a plain subagent with no custom role/g' \
  -e 's/subagent_type: generalPurpose/a plain subagent with no custom role/g' \
  -e 's/subagent_type: "poteto-agent"/the `poteto-agent` role/g' \
  -e 's/subagent_type: "Comment Sicko"/the `comment-sicko` role/g' \
  -e 's/`subagent_type`/the subagent role/g' \
  -e 's/\bgeneralPurpose\b/a plain subagent/g' \
  -e 's/`Comment Sicko`/`comment-sicko`/g' \
  -e 's/\bAskQuestion\b/a structured multiple-choice question/g' \
  -e 's/`Task` calls/parallel subagent spawns/g' \
  -e 's/`Task` call/subagent spawn/g' \
  -e 's/the Task tool/a parallel subagent spawn/g' \
  -e 's/`Task` subagent/subagent/g' \
  -e 's/`Task`/the subagent spawn/g'

# --- readonly param -> Codex sandbox_mode ---
md | xargs sed -i \
  -e 's|^- `readonly`: `true`$|- sandbox: `read-only`, so it reads and reports and never edits|' \
  -e 's|`run_in_background: true`|a background subagent|g'

# --- skill invocation: Codex uses $skill in the CLI, @skill in ChatGPT ---
for s in $(ls -d skills/*/ | xargs -n1 basename); do
  md | xargs sed -i -e "s|\`/$s\`|\`\$$s\`|g" -e "s|Use for /$s,|Use for \$$s,|g" -e "s|\"/$s |\"\$$s |g"
done

# --- Codex ships skill-creator as a bundled skill ---
md | xargs sed -i \
  -e "s|Cursor's built-in \`create-skill\`|Codex's bundled \`\$skill-creator\`|g" \
  -e 's|the \*\*create-skill\*\* skill (Cursor'"'"'s built-in for authoring SKILL.md files)|Codex'"'"'s bundled `$skill-creator` skill|g' \
  -e 's|\*\*create-skill\*\*|`$skill-creator`|g'

echo "codex mechanical pass done"
