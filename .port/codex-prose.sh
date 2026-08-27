#!/usr/bin/env bash
# Codex port: prose rewrites and single-site edits.
set -euo pipefail
cd "$(dirname "$0")/../codex"

r() {
  perl -0777 -pi -e 'BEGIN{$f=shift;$t=shift} s/\Q$f\E/$t/g' -- "$2" "$3" "$1"
  if [ "${3#*"$2"}" != "$3" ]; then
    grep -qF -- "$3" "$1" || { echo "FAILED in $1: $2" >&2; exit 1; }
  else
    ! grep -qF -- "$2" "$1" || { echo "FAILED in $1: $2" >&2; exit 1; }
  fi
}

# --- comment-sicko naming ---
[ -f agents/comment-sicko.md ] && r agents/comment-sicko.md '# Comment Sicko' '# comment-sicko'
r skills/no-comments/SKILL.md 'Spawn Comment Sicko, fix accepted findings' 'Spawn comment-sicko, fix accepted findings'
r skills/no-comments/SKILL.md 'Spawn Comment Sicko. Act on accepted findings.' 'Spawn the `comment-sicko` role. Act on accepted findings.'
r skills/no-comments/SKILL.md "Defer to Comment Sicko's fresh perspective." "Defer to comment-sicko's fresh perspective."

# --- explicit-only invocation is an openai.yaml policy on Codex ---
r skills/automate-me/SKILL.md \
  '- Frontmatter `disable-model-invocation: true` by default.' \
  '- `agents/openai.yaml` with `policy.allow_implicit_invocation: false` by default, so the skill loads only when explicitly invoked.'

# --- swarm: no cloud fleet; fix the clumsy mechanical substitution too ---
r skills/swarm/SKILL.md 'Fan out N parallel cloud workers.' 'Fan out N parallel subagents.'
r skills/swarm/SKILL.md 'N is total workers, not the cloud concurrency limit.' \
  'N is total workers, not the concurrency limit; `agents.max_concurrent_threads_per_session` in `~/.codex/config.toml` caps how many run at once, so raise it for a large N.'
r skills/swarm/SKILL.md 'Spawn all N workers in one message with `a plain subagent with no custom role`, `environment: "cloud"`, a background subagent, and the configured model. Use `environment: "local"` only when the worker needs access to something on the user'"'"'s computer.' \
  'Spawn all N workers in one request so they run in parallel, each on the configured model. Give every worker that writes its own git worktree, so parallel arms cannot collide.'
r skills/swarm/SKILL.md 'When a worker must start from a non-default pushed branch, pass `cloud_base_branch`.' \
  'When a worker must start from a non-default pushed branch, tell it to check that branch out as its first step.'

# --- why/reflect: the readonly-strips-MCP rationale ---
r skills/why/SKILL.md '- `readonly`: `false` (agent mode). **Do not use readonly/Ask mode.** It strips MCP access, which disables MCP-backed investigators entirely. The source control investigator would be safe in readonly, but keep modes uniform. Investigators still shouldn'"'"'t write anything. That'"'"'s a posture, not a sandbox.' \
  '- Leave the investigator its MCP tools. Do not put an MCP-backed investigator in a `read-only` sandbox that cuts off its servers, or it cannot do its job at all. Investigators still shouldn'"'"'t write anything. That'"'"'s a posture, not a sandbox.'
r skills/why/SKILL.md '- `readonly`: `false` (agent mode). The synthesizer'"'"'s quality check spot-verifies citations, which can require MCP access. Readonly/Ask mode strips MCPs and defeats that.' \
  '- Leave the synthesizer its MCP tools. Its quality check spot-verifies citations, which can require MCP access.'
r skills/reflect/SKILL.md 'One message, three the subagent spawns, `a plain subagent with no custom role`, explicit `model:` on each, agent mode (`readonly: false`). Reviewers need MCP access for context lookups (tickets, chat threads, observability traces referenced in the transcript); readonly strips MCPs. The prompt forbids file writes; the parent applies edits.' \
  'One request, three subagents in parallel, explicit model on each. Reviewers need their MCP tools for context lookups (tickets, chat threads, observability traces referenced in the transcript), so don'"'"'t sandbox them read-only. The prompt forbids file writes; the parent applies edits.'
r skills/reflect/SKILL.md 'One the subagent spawn, `a plain subagent with no custom role`, using your configured reflect-judgment model (default `gpt-5.6-sol@xhigh`), agent mode (`readonly: false`). The synthesizer'"'"'s quality check includes spot-verifying citations, which can require MCP access; readonly strips MCPs.' \
  'One subagent on your configured reflect-judgment model (default `gpt-5.6-sol@xhigh`). The synthesizer'"'"'s quality check includes spot-verifying citations, which can require MCP access, so leave its MCP tools in place.'
r skills/arena/SKILL.md 'Spawn one readonly judge subagent on that model.' \
  'Spawn one judge subagent on that model in a `read-only` sandbox.'

# --- cursor-team-kit ---
DESLOP='a slop-strip (the **unslop** skill, `$unslop`)'
for f in skills/poteto-mode/playbooks/autopilot-full.md skills/poteto-mode/playbooks/autopilot-stack.md; do
  r "$f" 'a slop-strip (the `deslop` skill from the `cursor-team-kit` plugin (`/deslop`))' "$DESLOP"
done
r skills/poteto-mode/SKILL.md \
  '- Before commit → the `deslop` skill from the `cursor-team-kit` plugin (`/deslop`).' \
  '- Before commit → the **unslop** skill (`$unslop`) over the diff.'
r skills/poteto-mode/playbooks/opening-a-pr.md \
  'Run `/deslop` from `cursor-team-kit` over the diff before commit.' \
  'Run `$unslop` over the diff before commit.'
r skills/poteto-mode/playbooks/multi-phase-plan.md \
  'Run `/deslop` before each commit and `$no-comments` before review.' \
  'Run `$unslop` before each commit and `$no-comments` before review.'
r skills/poteto-mode/playbooks/opening-a-pr.md \
  'runs `interrogate`, `/deslop`, and `$no-comments`' \
  'runs `interrogate`, `$unslop`, and `$no-comments`'

CTRL='the project'"'"'s `verify-<app>` skill (from `$create-verification-skill`)'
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

# --- cloud agents -> parallel subagents in worktrees ---
r skills/poteto-mode/playbooks/autopilot-full.md \
  'One Cursor cloud agent per PR owns' 'One subagent per PR, in its own worktree, owns'
r skills/poteto-mode/playbooks/autopilot-stack.md \
  'One Cursor cloud agent per PR owns its change end to end' \
  'One subagent per PR, in its own worktree, owns its change end to end'
r skills/poteto-mode/playbooks/shipping.md \
  'One subagent per PR, not batched, each a Cursor cloud agent, each exercising' \
  'One subagent per PR, not batched, each in its own worktree, each exercising'
r skills/poteto-mode/playbooks/orchestrate.md \
  '- **Worker / verifier.** Always `environment: "cloud"` unless the task needs this machine:' \
  '- **Worker / verifier.** Always its own git worktree unless the task needs shared local state:'
r skills/poteto-mode/playbooks/orchestrate.md \
  'Cloud agents cannot read the local store, so their briefs inline what they need or point at repo paths.' \
  'A worktree-isolated subagent sees only its own checkout, so its brief inlines what it needs or points at repo paths.'
r skills/poteto-mode/playbooks/orchestrate.md \
  'After a Cursor restart: local agents are dead, cloud work is not.' \
  'After a Codex restart: in-flight subagents are dead, pushed branches and open PRs are not.'
r skills/poteto-mode/SKILL.md 'a Cursor restart' 'a Codex restart'
r skills/why/SKILL.md \
  'Before spawning investigators, list the available MCPs from the Cursor environment.' \
  'Before spawning investigators, list the MCP servers configured in `~/.codex/config.toml`.'
r skills/poteto-mode/playbooks/autonomous-run.md \
  "Pick the wake mechanism using Cursor's \`/loop\` command (a built-in, not a pstack skill)." \
  'Pick the wake mechanism yourself: Codex has no loop primitive, so drive long runs with `codex exec` from a scheduler, or keep a tick file the run re-reads.'

# --- /goal -> standing orders file ---
GOALFILE='`.pstack/standing-orders.md`'
r skills/poteto-mode/playbooks/multi-phase-plan.md \
  'On her go, arm a `/goal` with this exact text.' \
  "On her go, write $GOALFILE with this exact text (Codex has no persistent goal primitive, so this file is the goal and every tick re-reads it)."
r skills/poteto-mode/playbooks/multi-phase-plan.md \
  'Re-read the execution playbook from trunk and the armed /goal.' \
  "Re-read the execution playbook and $GOALFILE."
r skills/poteto-mode/playbooks/autopilot-stack.md 'arm a `/goal`' "write $GOALFILE"
r skills/poteto-mode/playbooks/autopilot-stack.md 'then re-read the armed `/goal`' "then re-read $GOALFILE"
r skills/poteto-mode/playbooks/autopilot-full.md \
  'On that go, arm a `/goal` with the full program objective. The goal continues across turns' \
  "On that go, write $GOALFILE with the full program objective. The file continues across turns"
r skills/poteto-mode/playbooks/autopilot-full.md 'the armed `/goal`' "$GOALFILE"

# --- worktree path + vendored paths ---
r skills/poteto-mode/playbooks/worktree-cleanup.md \
  'since a hand-typed `myrepo-worktrees/x` misses one that lives at `.cursor/worktrees/myrepo/x`' \
  'since a hand-typed `myrepo-worktrees/x` misses one that lives somewhere unexpected'
find skills -name '*.md' -print0 | xargs -0 sed -i \
  -e 's|git show origin/main:pstack/skills/|read ~/.agents/skills/|g' \
  -e 's|`node pstack/skills/poteto-mode/|`node ~/.agents/skills/poteto-mode/|g' \
  -e 's|`pstack/skills/|`~/.agents/skills/|g'

# --- scripts (not .md, so the mechanical pass skipped them) ---
r skills/poteto-mode/scripts/check-plan.mjs 'Ten lanes on `grok-4.6-fast-xhigh` at the PR head' 'Ten lanes on `gpt-5.6-terra@high` at the PR head'
r skills/poteto-mode/scripts/check-plan.mjs \
  'const PROGRAM_MARKERS = ["/goal", "git show origin/main:", /30[- ]minute/, "status message"];' \
  'const PROGRAM_MARKERS = ["standing-orders", "~/.agents/skills/", /30[- ]minute/, "status message"];'
# Line-anchored, because nesting shell quotes around a $(printf ...) line lets
# bash expand $main_wt/$HOME before perl ever sees the pattern. $slug is used
# only on the line being replaced, so dropping it is safe.
sed -i \
  -e '/^# Transcripts dir: ~\/\.cursor\/projects/d' \
  -e '/^slug=\$(printf /d' \
  -e 's|^transcripts="\$HOME/\.cursor/projects/\$slug/agent-transcripts"$|# Codex pools sessions globally rather than per project, so callers filter\n# rollouts by their session_meta payload.cwd instead of a per-repo directory.\ntranscripts="$HOME/.codex/sessions"|' \
  skills/poteto-mode/scripts/worktree-audit.sh
! grep -q '\.cursor' skills/poteto-mode/scripts/worktree-audit.sh || { echo "FAILED: worktree-audit.sh still references .cursor" >&2; exit 1; }

echo "codex prose pass done"

# --- transcript-location idioms. Codex pools sessions globally, so "the
#     workspace's transcripts directory" has no analogue; the recall skill owns
#     the date-directory + payload.cwd filter and these sites point at it.
TDIR='this workspace'"'"'s sessions under `~/.codex/sessions/` (the **recall** skill gives the date-directory scan and the `payload.cwd` filter)'
CWDWARN='Never read a rollout whose `payload.cwd` belongs to another project; that reads private chats from unrelated work.'
r skills/automate-me/SKILL.md \
  'The system prompt names the workspace'"'"'s `agent-transcripts/` directory. Use only that path. Don'"'"'t glob across `~/.codex/sessions/*/`. That crosses workspace boundaries and reads private chats from unrelated projects.' \
  "Read from $TDIR. $CWDWARN"
r skills/poteto-mode/playbooks/eval.md \
  'under the active workspace'"'"'s `agent-transcripts/` directory (the system prompt names this path). Do not glob across `~/.codex/sessions/*/`; that crosses workspace boundaries and reads private chats from unrelated projects.' \
  "in $TDIR. $CWDWARN"
r skills/poteto-mode/playbooks/session-pickup.md \
  'under the active workspace'"'"'s `agent-transcripts/` directory (the system prompt names the path; do not glob across `~/.codex/sessions/*/`, that crosses workspace boundaries and reads private chats from unrelated projects)' \
  "in $TDIR (never read a rollout whose \`payload.cwd\` belongs to another project)"
r skills/reflect/SKILL.md \
  'The system prompt names the active workspace'"'"'s `agent-transcripts/` directory; use that path. Do not glob across `~/.codex/sessions/*/`. That crosses workspace boundaries and reads private chats from unrelated projects.' \
  "Look in $TDIR. $CWDWARN"
r skills/show-me-your-work/SKILL.md \
  'under the active workspace'"'"'s `agent-transcripts/` directory (the system prompt names the path). Don'"'"'t glob across `~/.codex/sessions/*/`; that reads unrelated private chats.' \
  "in $TDIR. $CWDWARN"
r skills/poteto-mode/playbooks/orchestrate.md \
  'reading local transcripts under `agent-transcripts/`' \
  'reading local session rollouts under `~/.codex/sessions/`'
r skills/reflect/SKILL.md \
  'ls -t <agent-transcripts>/*.jsonl <agent-transcripts>/*/*.jsonl <agent-transcripts>/*/subagents/*.jsonl 2>/dev/null | head -10' \
  'ls -t ~/.codex/sessions/*/*/*/rollout-*.jsonl 2>/dev/null | head -10'

echo "codex transcript idioms done"
