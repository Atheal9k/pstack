#!/usr/bin/env bash
# Claude port: the remaining single-site edits. Same idempotent exact-string
# discipline as the prose pass, with the same post-condition guard.
set -euo pipefail
cd "$(dirname "$0")/../claude"

r() {
  perl -0777 -pi -e 'BEGIN{$f=shift;$t=shift} s/\Q$f\E/$t/g' -- "$2" "$3" "$1"
  # When TO extends FROM, "FROM is gone" is the wrong post-condition; assert
  # TO landed instead. Otherwise assert FROM is gone.
  if [ "${3#*"$2"}" != "$3" ]; then
    grep -qF -- "$3" "$1" || { echo "FAILED to apply in $1: $2" >&2; exit 1; }
  else
    ! grep -qF -- "$2" "$1" || { echo "FAILED to apply in $1: $2" >&2; exit 1; }
  fi
}

# --- agents: Claude needs kebab-case names and has no is_background key ---
r agents/comment-sicko.md 'name: Comment Sicko' 'name: comment-sicko'
r agents/comment-sicko.md '# Comment Sicko' '# comment-sicko'
sed -i '/^is_background: true$/d' agents/poteto-agent.md
CALLERS='Callers pass `run_in_background: true` on the `Agent` call when they want it detached.'
grep -qF -- "$CALLERS" agents/poteto-agent.md || \
  r agents/poteto-agent.md 'Substituting `general-purpose` skips that read and drifts.' \
    "Substituting \`general-purpose\` skips that read and drifts. $CALLERS"

# --- no-comments prose: agent is addressed by its slug now ---
r skills/no-comments/SKILL.md 'Spawn Comment Sicko, fix accepted findings' 'Spawn comment-sicko, fix accepted findings'
r skills/no-comments/SKILL.md 'Spawn Comment Sicko. Act on accepted findings.' 'Spawn comment-sicko. Act on accepted findings.'
r skills/no-comments/SKILL.md "Defer to Comment Sicko's fresh perspective." "Defer to comment-sicko's fresh perspective."

# --- read-only phrasing ---
r skills/how/SKILL.md '- read-only: say in the prompt that it must not edit files (there is no `readonly` parameter)' \
  '- read-only: Claude has no `readonly` flag, so state in the prompt that the explorer reads and reports and never edits'
r skills/interrogate/SKILL.md '- read-only: say in the prompt that it must not edit files (there is no `readonly` parameter)' \
  '- read-only: Claude has no `readonly` flag, so state in the prompt that the reviewer reads and reports and never edits'
r skills/arena/SKILL.md 'Spawn one readonly judge subagent on that model.' \
  'Spawn one judge subagent on that model, told to read and score only and never edit.'

# --- why/reflect: the readonly-strips-MCP rationale is Cursor-specific ---
r skills/why/SKILL.md '- `readonly`: `false` (agent mode). **Do not use readonly/Ask mode.** It strips MCP access, which disables MCP-backed investigators entirely. The source control investigator would be safe in readonly, but keep modes uniform. Investigators still shouldn'"'"'t write anything. That'"'"'s a posture, not a sandbox.' \
  '- Leave the investigator its MCP tools. An MCP-backed investigator with its servers stripped cannot do its job at all, so do not route these through a read-only agent type. Investigators still shouldn'"'"'t write anything. That'"'"'s a posture, not a sandbox.'
r skills/why/SKILL.md '- `readonly`: `false` (agent mode). The synthesizer'"'"'s quality check spot-verifies citations, which can require MCP access. Readonly/Ask mode strips MCPs and defeats that.' \
  '- Leave the synthesizer its MCP tools. Its quality check spot-verifies citations, which can require MCP access.'
r skills/reflect/SKILL.md 'explicit `model:` on each, agent mode (`readonly: false`). Reviewers need MCP access for context lookups (tickets, chat threads, observability traces referenced in the transcript); readonly strips MCPs. The prompt forbids file writes; the parent applies edits.' \
  'explicit `model:` on each. Reviewers need their MCP tools for context lookups (tickets, chat threads, observability traces referenced in the transcript), so don'"'"'t route them through a read-only agent type. The prompt forbids file writes; the parent applies edits.'
r skills/reflect/SKILL.md 'using your configured reflect-judgment model (default `opus`), agent mode (`readonly: false`). The synthesizer'"'"'s quality check includes spot-verifying citations, which can require MCP access; readonly strips MCPs.' \
  'using your configured reflect-judgment model (default `opus`). The synthesizer'"'"'s quality check includes spot-verifying citations, which can require MCP access, so leave its MCP tools in place.'

# --- reflect transcript glob ---
r skills/reflect/SKILL.md 'ls -t <agent-transcripts>/*.jsonl <agent-transcripts>/*/*.jsonl <agent-transcripts>/*/subagents/*.jsonl 2>/dev/null | head -10' \
  'ls -t ~/.claude/projects/<slug>/*.jsonl ~/.claude/projects/<slug>/*/subagents/*.jsonl 2>/dev/null | head -10'

# --- worktree paths: Cursor put worktrees under .cursor/worktrees ---
r skills/poteto-mode/playbooks/worktree-cleanup.md \
  'since a hand-typed `myrepo-worktrees/x` misses one that lives at `.claude/worktrees/myrepo/x`' \
  'since a hand-typed `myrepo-worktrees/x` misses one that lives somewhere unexpected'

# --- check-plan.mjs lane string ---
r skills/poteto-mode/scripts/check-plan.mjs 'Ten lanes on `grok-4.6-fast-xhigh` at the PR head' 'Ten lanes on `sonnet` at the PR head'

echo "claude hand pass done"
