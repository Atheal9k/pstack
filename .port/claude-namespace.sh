#!/usr/bin/env bash
# Claude port: skill namespacing (/x -> /pstack:x), Cursor-only commands, and
# vendored-path references. Only the exact forms measured in the tree.
set -euo pipefail
cd "$(dirname "$0")/../claude"

r() {
  perl -0777 -pi -e 'BEGIN{$f=shift;$t=shift} s/\Q$f\E/$t/g' -- "$2" "$3" "$1"
  if [ "${3#*"$2"}" != "$3" ]; then
    grep -qF -- "$3" "$1" || { echo "FAILED in $1: $2" >&2; exit 1; }
  else
    ! grep -qF -- "$2" "$1" || { echo "FAILED in $1: $2" >&2; exit 1; }
  fi
}
files() { find skills agents -name '*.md'; }

# --- namespace pstack skills. /loop stays: it is a Claude Code built-in too. ---
PSTACK_SKILLS='no-comments technical-writing unslop create-verification-skill why
poteto-mode how maintain-verification-skill architect swarm show-me-your-work
setup-pstack figure-it-out arena reflect interrogate recall teach tdd bro
blast-radius automate-me typescript-best-practices'
for s in $PSTACK_SKILLS; do
  files() { find skills agents -name '*.md'; }
  # backticked form: `/x` -> `/pstack:x`
  find skills agents -name '*.md' -print0 | xargs -0 sed -i "s|\`/$s\`|\`/pstack:$s\`|g"
  # description form: "Use for /x," -> "Use for /pstack:x,"
  find skills agents -name '*.md' -print0 | xargs -0 sed -i "s|Use for /$s,|Use for /pstack:$s,|g"
  # quoted form: "/x  -> "/pstack:x
  find skills agents -name '*.md' -print0 | xargs -0 sed -i "s|\"/$s |\"/pstack:$s |g"
done

# --- /deslop is gone from the pack; two stragglers ---
r skills/poteto-mode/playbooks/multi-phase-plan.md \
  'Run `/deslop` before each commit and `/pstack:no-comments` before review.' \
  'Run `/pstack:unslop` before each commit and `/pstack:no-comments` before review.'
r skills/poteto-mode/playbooks/opening-a-pr.md \
  'runs `interrogate`, `/deslop`, and `/pstack:no-comments`' \
  'runs `interrogate`, `/pstack:unslop`, and `/pstack:no-comments`'

# --- /goal: Cursor's persistent standing instruction. Claude has no primitive,
#     so the standing orders become a file every tick re-reads. ---
GOALFILE='`.pstack/standing-orders.md`'
r skills/poteto-mode/playbooks/multi-phase-plan.md \
  'On her go, arm a `/goal` with this exact text.' \
  "On her go, write $GOALFILE with this exact text (Claude has no persistent goal primitive, so this file is the goal and every tick re-reads it)."
r skills/poteto-mode/playbooks/multi-phase-plan.md \
  'Re-read the execution playbook from trunk and the armed /goal.' \
  "Re-read the execution playbook and $GOALFILE."
r skills/poteto-mode/playbooks/autopilot-stack.md \
  'arm a `/goal`' "write $GOALFILE"
r skills/poteto-mode/playbooks/autopilot-full.md \
  'the armed `/goal`' "$GOALFILE"

# --- vendored repo paths -> installed plugin paths ---
find skills -name '*.md' -print0 | xargs -0 sed -i \
  -e 's|git show origin/main:pstack/skills/|read `${CLAUDE_PLUGIN_ROOT}`/skills/|g' \
  -e 's|`node pstack/skills/|`node ${CLAUDE_PLUGIN_ROOT}/skills/|g' \
  -e 's|`pstack/skills/|`${CLAUDE_PLUGIN_ROOT}/skills/|g'

# --- remaining Cursor product references ---
r skills/poteto-mode/playbooks/autonomous-run.md \
  "Pick the wake mechanism using Cursor's \`/loop\` command (a built-in, not a pstack skill)." \
  "Pick the wake mechanism using Claude Code's \`/loop\` command (a built-in, not a pstack skill)."
r skills/poteto-mode/SKILL.md 'a Cursor restart' 'a Claude Code restart'
r skills/poteto-mode/playbooks/orchestrate.md \
  'After a Cursor restart: local agents are dead, cloud work is not.' \
  'After a Claude Code restart: in-process subagents are dead, pushed branches and open PRs are not.'
r skills/why/SKILL.md \
  'Before spawning investigators, list the available MCPs from the Cursor environment.' \
  'Before spawning investigators, list the MCP servers available in this session.'

# --- Cursor's built-in create-skill -> Claude equivalent ---
CS='the `skill-creator` skill when your setup ships one, otherwise the **authoring-a-skill** playbook'
r skills/poteto-mode/SKILL.md \
  'Agent-facing prose also follows the **create-skill** skill (Cursor'"'"'s built-in for authoring SKILL.md files).' \
  "Agent-facing prose also follows $CS."
r skills/poteto-mode/playbooks/authoring-a-skill.md \
  '1. Use the **create-skill** skill (Cursor'"'"'s built-in for authoring SKILL.md files).' \
  "1. Follow $CS."
r skills/automate-me/SKILL.md \
  "an inline mining pass (see step 1), Cursor's built-in \`create-skill\` (authoring), and the" \
  "an inline mining pass (see step 1), skill authoring (see step 5), and the"
r skills/automate-me/SKILL.md \
  "Use Cursor's built-in \`create-skill\` skill to author the skill. Placement:" \
  "Author the skill following $CS. Placement:"
r skills/automate-me/SKILL.md \
  "- Cursor's built-in \`create-skill\` skill: skill authoring process and writing guidelines." \
  "- $CS: skill authoring process and writing guidelines."
r skills/reflect/SKILL.md \
  "hand to Cursor's built-in \`create-skill\`" \
  "hand to $CS"
r skills/poteto-mode/SKILL.md \
  "and not Cursor's built-in babysit skill, whose description matches the same words" \
  'and not any similarly-named built-in, whose description matches the same words'

echo "claude namespace pass done"
