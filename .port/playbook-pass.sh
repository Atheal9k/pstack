#!/usr/bin/env bash
# Playbook pass for both ports. The Cursor original assumes a cloud agent fleet
# (cloud-vs-local spawn duality, cloud-sleeper wake chains, a Cursor dashboard).
# Neither Claude Code nor Codex has that shape, so those mechanics collapse to
# local parallel subagents plus each platform's own wake mechanism.
#
#   bash .port/playbook-pass.sh claude
#   bash .port/playbook-pass.sh codex
set -euo pipefail

FLOW="${1:?usage: playbook-pass.sh <claude|codex>}"
cd "$(dirname "$0")/../$FLOW"
PB=skills/poteto-mode/playbooks

case "$FLOW" in
  claude) PRODUCT="Claude Code"; LOOP='Claude Code'"'"'s `/loop` command'; SPAWN='background subagents' ;;
  codex)  PRODUCT="Codex";       LOOP='a `codex exec` tick from your scheduler'; SPAWN='parallel subagents' ;;
  *) echo "unknown flow: $FLOW" >&2; exit 1 ;;
esac

r() {
  [ -f "$1" ] || return 0
  perl -0777 -pi -e 'BEGIN{$f=shift;$t=shift} s/\Q$f\E/$t/g' -- "$2" "$3" "$1"
  if [ "${3#*"$2"}" != "$3" ]; then
    grep -qF -- "$3" "$1" || { echo "FAILED in $FLOW/$1: $2" >&2; exit 1; }
  else
    ! grep -qF -- "$2" "$1" || { echo "FAILED in $FLOW/$1: $2" >&2; exit 1; }
  fi
}

# --- product references ---
r $PB/babysit.md \
  "This playbook replaces Cursor's built-in babysit skill for these requests, so do not route there even though" \
  "This playbook owns these requests, so do not route to any similarly-named built-in even though"
r $PB/bug-fix.md \
  "Drive a long or stubborn hunt with Cursor's \`/loop\` command." \
  "Drive a long or stubborn hunt with $LOOP."
r $PB/pause-safely.md 'For "pause safely", "I need to go offline", "restart Cursor", or "board my flight"' \
  "For \"pause safely\", \"I need to go offline\", \"restart $PRODUCT\", or \"board my flight\""
r $PB/worktree-cleanup.md '`~/Library/Application Support/Cursor`' \
  '`~/Library/Application Support/<your editor>`'
r $PB/orchestrate.md \
  "the cloud agent's status in the Cursor dashboard. Transcript mtime is not liveness." \
  'each agent'"'"'s own reported status. Transcript mtime is not liveness.'

# --- cloud/local spawn duality -> one local model ---
r $PB/orchestrate.md \
  'its spawn budget with the cloud default and the local exception list' \
  'its spawn budget'
r $PB/orchestrate.md \
  'Local spawns may reference the standing-orders file by store path; verbatim paste is for cloud spawns and every resume.' \
  'A spawn may reference the standing-orders file by path, but paste it verbatim into every resume.'
r $PB/orchestrate.md \
  'Restacks run in cloud; a local restack at this scale takes the laptop down.' \
  'Serialize restacks at this scale; running them all at once takes the machine down.'
r $PB/orchestrate.md \
  '`gt submit` walks from trunk, and a cloud agent must never pull branches below its own into that walk' \
  '`gt submit` walks from trunk, and an agent must never pull branches below its own into that walk'
r $PB/orchestrate.md \
  'reattach cloud work by PR and branch rather than agent id' \
  'reattach in-flight work by PR and branch rather than agent id'
r $PB/orchestrate.md 'Stack mechanics follow Graphite (`gt`), with the division of labor the cloud environment forces.' \
  'Stack mechanics follow Graphite (`gt`), with one writer per stack.'
r $PB/babysit.md \
  'Two babysitters produce stand-downs that discard finished work, and a cloud one plus a local one produce it twice.' \
  'Two babysitters produce stand-downs that discard finished work.'
r $PB/autopilot-stack.md 'A cloud root uses the existing cloud-sleeper wake chain instead.' \
  "A detached root uses $LOOP instead."
r $PB/multi-phase-plan.md 'In a local session, a real terminal `/loop`. In a cloud root, a cloud-sleeper wake chain.' \
  "Use $LOOP."
r $PB/autopilot-stack.md 'A local root arms each tick as a real terminal `/loop`. The cloud root arms a cloud-sleeper wake chain.' \
  "The root arms each tick with $LOOP."
r $PB/autopilot-full.md 'a cloud-sleeper wake chain' "$LOOP"
r $PB/autopilot-stack.md 'Restacks run in cloud' 'Restacks run serialized'
r $PB/autopilot-full.md 'Restacks run in cloud' 'Restacks run serialized'

# --- cloud-agent URL handoffs ---
r $PB/session-pickup.md 'a cloud-agent URL handoff' 'a handoff URL from a detached run'
r $PB/session-pickup.md 'a cloud-agent URL, or a pushed branch' 'a detached run'"'"'s URL, or a pushed branch'
r skills/poteto-mode/SKILL.md 'from a transcript, cloud-agent URL, or pushed branch' \
  'from a transcript, a detached run'"'"'s URL, or a pushed branch'

echo "$FLOW playbook pass done"

# --- stragglers that live in autopilot-full/stack rather than the files above ---
r $PB/autopilot-full.md 'A cloud root uses the existing cloud-sleeper wake chain instead.' \
  "A detached root uses $LOOP instead."
r $PB/autopilot-stack.md 'Stack mechanics follow Graphite (`gt`), with the division of labor the cloud environment forces.' \
  'Stack mechanics follow Graphite (`gt`), with one writer per stack.'
r $PB/autopilot-stack.md '`gt submit` walks from trunk, and a cloud agent must never pull branches below its own into that walk' \
  '`gt submit` walks from trunk, and an agent must never pull branches below its own into that walk'

echo "$FLOW straggler pass done"
