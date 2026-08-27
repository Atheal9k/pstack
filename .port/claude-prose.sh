#!/usr/bin/env bash
# Cursor -> Claude Code prose pass: multi-site idioms that need a real reword,
# not a token swap. Exact-string replacements only, so re-running is a no-op.
set -euo pipefail
cd "$(dirname "$0")/../claude"

r() { # r <file> <from> <to>
  # The `--` matters: without it perl parses a FROM string starting with `-`
  # as its own switches and the substitution silently no-ops.
  perl -0777 -pi -e 'BEGIN{$f=shift;$t=shift} s/\Q$f\E/$t/g' -- "$2" "$3" "$1"
  # Post-condition: the source string must be gone. Absent-before is fine
  # (re-run or not-in-this-file); still-present means the match failed.
  ! grep -qF -- "$2" "$1" || { echo "FAILED to apply in $1: $2" >&2; exit 1; }
}

# --- tool name missed by the backtick-only pass ---
for f in skills/interrogate/SKILL.md skills/how/SKILL.md skills/reflect/SKILL.md skills/arena/SKILL.md; do
  [ -f "$f" ] && r "$f" 'the Task tool' 'the Agent tool'
done

# --- readonly param: Claude has no such flag; state the constraint instead ---
for f in skills/how/SKILL.md skills/interrogate/SKILL.md; do
  r "$f" '- `readonly`: `true`' '- read-only: say in the prompt that it must not edit files (there is no `readonly` parameter)'
done

# --- transcript locations (canonical rule lives in the recall skill) ---
TDIR='this workspace'"'"'s transcript directory, `~/.claude/projects/<slug>/` (the **recall** skill gives the slug rule)'
r skills/automate-me/SKILL.md \
  'The system prompt names the workspace'"'"'s `agent-transcripts/` directory. Use only that path. Don'"'"'t glob across `~/.claude/projects/*/`.' \
  "Read only from $TDIR. Don't glob across \`~/.claude/projects/*/\`."
r skills/poteto-mode/playbooks/eval.md \
  'under the active workspace'"'"'s `agent-transcripts/` directory (the system prompt names this path). Do not glob across `~/.claude/projects/*/`;' \
  "under $TDIR. Do not glob across \`~/.claude/projects/*/\`;"
r skills/poteto-mode/playbooks/session-pickup.md \
  'under the active workspace'"'"'s `agent-transcripts/` directory (the system prompt names the path; do not glob across `~/.claude/projects/*/`,' \
  "under $TDIR (do not glob across \`~/.claude/projects/*/\`,"
r skills/reflect/SKILL.md \
  'The system prompt names the active workspace'"'"'s `agent-transcripts/` directory; use that path. Do not glob across `~/.claude/projects/*/`.' \
  "Look in $TDIR. Do not glob across \`~/.claude/projects/*/\`."
r skills/show-me-your-work/SKILL.md \
  'under the active workspace'"'"'s `agent-transcripts/` directory (the system prompt names the path). Don'"'"'t glob across `~/.claude/projects/*/`;' \
  "under $TDIR. Don't glob across \`~/.claude/projects/*/\`;"
r skills/poteto-mode/playbooks/orchestrate.md \
  'reading local transcripts under `agent-transcripts/`' \
  'reading local transcripts under `~/.claude/projects/<slug>/`'

# --- cursor-team-kit: no such plugin on Claude. Point at in-pack equivalents. ---
DESLOP='a slop-strip (the **unslop** skill, `/pstack:unslop`)'
for f in skills/poteto-mode/playbooks/autopilot-full.md skills/poteto-mode/playbooks/autopilot-stack.md; do
  r "$f" 'a slop-strip (the `deslop` skill from the `cursor-team-kit` plugin (`/deslop`))' "$DESLOP"
done
r skills/poteto-mode/SKILL.md \
  '- Before commit → the `deslop` skill from the `cursor-team-kit` plugin (`/deslop`).' \
  '- Before commit → the **unslop** skill (`/pstack:unslop`) over the diff.'
r skills/poteto-mode/playbooks/opening-a-pr.md \
  'Run `/deslop` from `cursor-team-kit` over the diff before commit.' \
  'Run `/pstack:unslop` over the diff before commit.'

CTRL='the project'"'"'s `verify-<app>` skill (from `/pstack:create-verification-skill`)'
r skills/poteto-mode/SKILL.md \
  '- Shipping UI / IDE / CLI → the matching control skill. `cursor-team-kit` publishes `control-cli` (CLIs and TUIs) and `control-ui` (browser / Electron / web UIs).' \
  "- Shipping UI / IDE / CLI → the matching control skill, meaning $CTRL for whichever surface the change touches."
r skills/poteto-mode/playbooks/autopilot-full.md \
  '(`control-cli` or `control-ui` from `cursor-team-kit` as the change demands)' "($CTRL)"
r skills/poteto-mode/playbooks/shipping.md \
  '(`control-ui` or `control-cli` from `cursor-team-kit` as the change demands)' "($CTRL)"
r skills/poteto-mode/playbooks/multi-phase-plan.md \
  '**Control skill.** Pick it by surface. Browser, Electron, and web UIs use `control-ui` from `cursor-team-kit`. CLIs and TUIs use `control-cli` from `cursor-team-kit`. Native mobile uses whatever simulator-driving skill the repo has.' \
  "**Control skill.** Drive every surface through $CTRL, generating it first if the repo has none. Native mobile uses whatever simulator-driving skill the repo has."
r skills/poteto-mode/playbooks/multi-phase-plan.md \
  'Each live lane runs on its own cloud VM at the PR head. Drive through `control-ui` or `control-cli` from `cursor-team-kit`.' \
  "Each live lane runs in its own worktree at the PR head. Drive through $CTRL."
r skills/poteto-mode/playbooks/orchestrate.md \
  '`control-ui` or `control-cli` runtime verification (from `cursor-team-kit`)' \
  "runtime verification through $CTRL"

# --- Cursor cloud agents -> Claude background subagents / worktree isolation ---
r skills/poteto-mode/playbooks/autopilot-full.md \
  'One Cursor cloud agent per PR owns' 'One background subagent per PR, in its own worktree, owns'
r skills/poteto-mode/playbooks/autopilot-stack.md \
  'One Cursor cloud agent per PR owns its change end to end' \
  'One background subagent per PR, in its own worktree, owns its change end to end'
r skills/poteto-mode/playbooks/shipping.md \
  'One subagent per PR, not batched, each a Cursor cloud agent, each exercising' \
  'One subagent per PR, not batched, each in its own worktree, each exercising'
r skills/poteto-mode/playbooks/orchestrate.md \
  '- **Worker / verifier.** Always `environment: "cloud"` unless the task needs this machine:' \
  '- **Worker / verifier.** Always `isolation: "worktree"` unless the task needs shared local state:'
r skills/poteto-mode/playbooks/orchestrate.md \
  'Cloud agents cannot read the local store, so their briefs inline what they need or point at repo paths.' \
  'A worktree-isolated agent sees its own checkout, so its brief inlines what it needs or points at repo paths.'

echo "claude prose pass done"
