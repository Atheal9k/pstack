#!/usr/bin/env bash
# Cursor -> Claude Code mechanical pass. Idempotent: safe to re-run.
# Only the exact strings from the plan's transformation table. Judgment rewrites
# (poteto-mode, setup-pstack, recall, automate-me, swarm, agents, playbooks) are
# handled separately by hand.
set -euo pipefail
cd "$(dirname "$0")/../claude"

md_files() { find skills agents -name '*.md'; }

# --- tool + subagent API names ---
md_files | xargs sed -i \
  -e 's/`Task`/`Agent`/g' \
  -e 's/\bAskQuestion\b/AskUserQuestion/g' \
  -e 's/`generalPurpose`/`general-purpose`/g' \
  -e 's/subagent_type: generalPurpose/subagent_type: "general-purpose"/g' \
  -e 's/subagent_type: "generalPurpose"/subagent_type: "general-purpose"/g' \
  -e 's/\bgeneralPurpose\b/general-purpose/g' \
  -e 's/subagent_type: "Comment Sicko"/subagent_type: "comment-sicko"/g' \
  -e 's/`Comment Sicko`/`comment-sicko`/g'

# --- config + install paths ---
md_files | xargs sed -i \
  -e 's|~/\.cursor/rules/pstack-models\.mdc|the pstack section of `~/.claude/CLAUDE.md`|g' \
  -e 's|~/\.cursor/skills/|~/.claude/skills/|g' \
  -e 's|~/\.cursor/plugins/|~/.claude/plugins/|g' \
  -e 's|\.cursor/skills/|.claude/skills/|g' \
  -e 's|~/\.cursor/projects/|~/.claude/projects/|g' \
  -e 's|\.cursor/settings\.json|.claude/settings.json|g'

# --- model slugs (fast code / instruction-following / judgment / panel 4th / miners) ---
md_files | xargs sed -i \
  -e 's/`grok-4\.6-fast-xhigh`/`sonnet`/g' \
  -e 's/\bgrok-4\.6-fast-xhigh\b/sonnet/g' \
  -e 's/`gpt-5\.6-sol-max`/`sonnet`/g' \
  -e 's/\bgpt-5\.6-sol-max\b/sonnet/g' \
  -e 's/`claude-fable-5-thinking-max`/`opus`/g' \
  -e 's/\bclaude-fable-5-thinking-max\b/opus/g' \
  -e 's/`claude-opus-5-thinking-xhigh`/`opus`/g' \
  -e 's/\bclaude-opus-5-thinking-xhigh\b/opus/g'

echo "claude mechanical pass done"
