---
name: setup-pstack
description: Configure which models pstack uses per role. Detects your available model tiers and writes a pstack section into ~/.claude/CLAUDE.md that overrides the skill defaults. Use for /pstack:setup-pstack, "configure pstack models", or changing pstack's model choices.
disable-model-invocation: true
---

# Setup pstack

Write a marker-delimited pstack section into `~/.claude/CLAUDE.md` that sets pstack's model per role. The skills read it and fall back to their inline defaults when a line is absent, so this is an override layer, not a requirement.

`~/.claude/CLAUDE.md` holds the user's own standing instructions. Never overwrite the whole file. Replace only the block between the two markers, and append the block when it isn't there yet.

## Steps

### 1. Detect available models

Claude Code exposes model tiers, not a long slug list. The values you can pass as a subagent `model` are `opus`, `sonnet`, and `haiku`, plus the aliases `inherit-parent` and `auto` (both mean: omit `model` so the role runs on the parent session's model). Confirm what this account can actually reach before writing a tier you have not seen work; if `opus` is unavailable on the user's plan, say so and map those roles to `sonnet`.

### 2. Load current state

The default role-to-model mapping is the block shape in step 5. If `~/.claude/CLAUDE.md` already has a pstack section, read it and treat its values as the current choices. Otherwise start from the defaults.

### 3. Map and confirm

Show every role with its current model. Ask whether to accept as-is or change specific roles, offering `opus`, `sonnet`, `haiku`, `inherit-parent`, and `auto`. Prefer `AskUserQuestion` over free text. For panel roles (how critics, arena runners, architect runners, interrogate reviewers) the value is a list, and one subagent runs per entry, alias entries included, so the list length sets the count. `arena cross-judge pool` is also a list, and Arena picks one entry from it whose tier differs from the parent's when possible. `swarm workers` is the default model for every worker unless a race or comparison assigns another model per arm.

### 4. Note the diversity tradeoff

Say this once, plainly, when the user is picking panel values. On Cursor these panels ran across vendors, so disagreement between seats carried real signal. Every seat here is a Claude model, so identical prompts on the same tier tend to agree and a panel of four can look like consensus when it is one perspective repeated. Three things recover most of the value.

- Give each seat a distinct lens in its prompt. The critic, reviewer, and divergent-reviewer reference prompts already do this; keep those assignments rather than running four copies of one brief.
- Alternate tiers across seats instead of stacking one tier, so at least the reasoning budgets differ.
- For `arena cross-judge pool`, pick a tier different from the parent's and keep candidate labels blinded, so the judge cannot infer which arm it wrote.

### 5. Write the section

Write `~/.claude/CLAUDE.md`, replacing everything between the markers and leaving the rest of the file untouched. Overwrite the block on every re-run so it stays idempotent. Shape:

```
<!-- pstack:models:start -->
# pstack model configuration. One line per role. Delete a line to fall back to the skill default.
# `inherit-parent` or `auto` as a value: the role runs on the parent session model (omit the subagent `model`). Alias entries in a panel list still count toward its fan-out.
feature, refactoring: sonnet
bug-fix: opus
perf-issue: opus
hillclimb: opus
judgment and prose: opus
hardest tasks: opus
how explorer: sonnet
how explainer: opus
how critics: opus, sonnet, opus, sonnet
why investigators: sonnet
why synthesizer: opus
reflect tooling: sonnet
reflect judgment, divergent, synthesizer: opus
arena runners: opus, sonnet, opus, sonnet
arena cross-judge pool: opus, sonnet
swarm workers: sonnet
architect runners: opus, sonnet, opus, sonnet
interrogate reviewers: opus, sonnet, opus, sonnet
transcript miners: haiku

New task? Playbook match or rigor needed -> apply /pstack:poteto-mode. Casual turn or user opts out -> don't.
<!-- pstack:models:end -->
```

The last line is the routing reminder. Cursor injected it every turn from skill frontmatter; Claude has no such field, so it lives here or nowhere.

### 6. Confirm

Tell the user the section was written and that `CLAUDE.md` applies to new sessions. Re-running this skill updates it in place.

### 7. Offer a verification skill (optional)

Check whether the project has a way to drive the real app for proof (a `verify-*` skill, or an existing harness). If not, offer once: "want a project-local verification skill, so agents can drive the app the way a user does and prove changes work? I can generate one with /pstack:create-verification-skill." On yes, invoke `/pstack:create-verification-skill`. On no, move on without pushing.
