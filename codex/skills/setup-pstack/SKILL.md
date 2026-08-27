---
name: setup-pstack
description: Configure which models pstack uses per role. Detects your available models and writes a pstack section into ~/.codex/AGENTS.md that overrides the skill defaults. Use for $setup-pstack, "configure pstack models", or changing pstack's model choices.
---

# Setup pstack

Write a marker-delimited pstack section into `~/.codex/AGENTS.md` that sets pstack's model per role. The skills read it and fall back to their inline defaults when a line is absent, so this is an override layer, not a requirement. `~/.codex/AGENTS.md` is loaded for every session, which gives it the same always-applied behavior pstack relies on.

`AGENTS.md` holds the user's own standing instructions. Never overwrite the whole file. Replace only the block between the two markers, and append the block when it isn't there yet.

## Steps

### 1. Detect available models

Read the current `model` and `model_reasoning_effort` from `~/.codex/config.toml`, and check `~/.codex/models_cache.json` for the slugs this account can reach. As of August 2026 the current family is `gpt-5.6-sol` (flagship), `gpt-5.6-terra` (workhorse), and `gpt-5.6-luna` (fast and cheap). Reasoning effort is one of `minimal`, `low`, `medium`, `high`, `xhigh`.

pstack writes each role as `<model>@<effort>`. The aliases `inherit-parent` and `auto` are always valid and mean the role runs on the parent session's model and effort. Never write a slug you have not confirmed is available; a role pointing at a model the user cannot reach breaks every delegation that reads it.

### 2. Load current state

The default role mapping is the block shape in step 5. If `~/.codex/AGENTS.md` already has a pstack section, read it and treat its values as the current choices. Otherwise start from the defaults.

### 3. Map and confirm

Show every role with its current value, marking any slug not in the detected set as needing a choice. Ask whether to accept as-is or change specific roles, offering the detected models, each of the effort levels, plus `inherit-parent` and `auto`. Ask it as a structured multiple-choice question rather than free text. For panel roles (how critics, arena runners, architect runners, interrogate reviewers) the value is a list, and one subagent runs per entry, alias entries included, so the list length sets the count. `arena cross-judge pool` is also a list, and Arena picks one entry from it that differs from the parent's model or effort when possible. `swarm workers` is the default for every worker unless a race or comparison assigns another model per arm.

### 4. Note the diversity tradeoff

Say this once, plainly, when the user is picking panel values. On Cursor these panels ran across vendors, so disagreement between seats carried real signal. Every seat here is an OpenAI model, so identical prompts at the same model and effort tend to agree, and a panel of four can look like consensus when it is one perspective repeated. Three things recover most of the value.

- Give each seat a distinct lens in its prompt. The critic, reviewer, and divergent-reviewer reference prompts already do this; keep those assignments rather than running four copies of one brief.
- Vary model and effort across seats. `sol@xhigh` and `terra@high` reason differently enough to disagree usefully; four copies of `sol@high` do not.
- For `arena cross-judge pool`, pick a model or effort different from the parent's and keep candidate labels blinded, so the judge cannot infer which arm it wrote.

### 5. Write the section

Write `~/.codex/AGENTS.md`, replacing everything between the markers and leaving the rest of the file untouched. Overwrite the block on every re-run so it stays idempotent. Shape:

```
<!-- pstack:models:start -->
# pstack model configuration. One line per role, written as <model>@<effort>.
# Delete a line to fall back to the skill default.
# `inherit-parent` or `auto` as a value: the role runs on the parent session's model and effort. Alias entries in a panel list still count toward its fan-out.
feature, refactoring: gpt-5.6-terra@high
bug-fix: gpt-5.6-sol@high
perf-issue: gpt-5.6-sol@high
hillclimb: gpt-5.6-sol@high
judgment and prose: gpt-5.6-sol@xhigh
hardest tasks: gpt-5.6-sol@xhigh
how explorer: gpt-5.6-terra@medium
how explainer: gpt-5.6-sol@high
how critics: gpt-5.6-sol@xhigh, gpt-5.6-sol@high, gpt-5.6-terra@high, gpt-5.6-luna@xhigh
why investigators: gpt-5.6-terra@medium
why synthesizer: gpt-5.6-sol@high
reflect tooling: gpt-5.6-terra@high
reflect judgment, divergent, synthesizer: gpt-5.6-sol@xhigh
arena runners: gpt-5.6-sol@xhigh, gpt-5.6-sol@high, gpt-5.6-terra@high, gpt-5.6-luna@xhigh
arena cross-judge pool: gpt-5.6-sol@xhigh, gpt-5.6-terra@high
swarm workers: gpt-5.6-luna@medium
architect runners: gpt-5.6-sol@xhigh, gpt-5.6-terra@high, gpt-5.6-sol@high, gpt-5.6-luna@xhigh
interrogate reviewers: gpt-5.6-sol@xhigh, gpt-5.6-terra@high, gpt-5.6-sol@high, gpt-5.6-luna@xhigh
transcript miners: gpt-5.6-luna@low

New task? Playbook match or rigor needed -> apply $poteto-mode. Casual turn or user opts out -> don't.
<!-- pstack:models:end -->
```

The last line is the routing reminder. Cursor injected it every turn from skill frontmatter; Codex has no such field, so it lives here or nowhere.

### 6. Offer the subagent defaults (optional)

pstack spawns a lot of subagents. Offer once to set the matching defaults in `~/.codex/config.toml`, and show the snippet rather than editing the file silently:

```toml
[agents]
enabled = true
default_subagent_model = "gpt-5.6-terra"
default_subagent_reasoning_effort = "high"
max_concurrent_threads_per_session = 8
```

`max_concurrent_threads_per_session` is what caps a large `$swarm` fan-out, so raise it if the user runs wide swarms.

### 7. Confirm

Tell the user the section was written and that `AGENTS.md` applies to new sessions. Re-running this skill updates it in place.

### 8. Offer a verification skill (optional)

Check whether the project has a way to drive the real app for proof (a `verify-*` skill, or an existing harness). If not, offer once: "want a project-local verification skill, so agents can drive the app the way a user does and prove changes work? I can generate one with $create-verification-skill." On yes, invoke `$create-verification-skill`. On no, move on without pushing.
