# pstack for Codex and ChatGPT

The Codex port of [pstack](https://github.com/cursor/plugins/tree/main/pstack). 44 skills, 2 agent roles, 23 playbooks.

Codex adopted the open `SKILL.md` standard, so the skill bodies port directly. What changes is the surrounding machinery: explicit-only invocation moves to `agents/openai.yaml`, the two subagents become TOML roles, and the model config lands in `~/.codex/AGENTS.md`.

## Install

```bash
bash codex/scripts/install.sh            # copies skills and roles into place
bash codex/scripts/install.sh --dry-run  # preview first
```

That copies `skills/*` into `~/.agents/skills/` and `agents/*.toml` into `~/.codex/agents/`, then prints the `[agents]` block to paste into `~/.codex/config.toml`. It never edits your config for you.

This directory is also a valid Codex plugin (`.codex-plugin/plugin.json`, verified with Codex's own `validate_plugin.py`), so you can wire it into a marketplace instead. The repo ships `.agents/plugins/marketplace.json` pointing at `./codex`:

```bash
codex plugin marketplace add .
codex plugin list
```

Then configure models once:

```
$setup-pstack
```

## Invoking

In the Codex CLI, skills are invoked with `$name` (or via `/skills`). In ChatGPT, use `@name`.

```
$poteto-mode      the router: matches your task to one of 23 playbooks
$architect        design types and signatures before code
$arena            N parallel candidates, pick a base, graft the rest
$how              explain a subsystem, then critique the explanation
$interrogate      adversarial multi-reviewer pass before shipping
$unslop           strip slop from prose
```

39 of the 44 skills ship `agents/openai.yaml` with `policy.allow_implicit_invocation: false`, matching the Cursor original's `disable-model-invocation: true`. They load only when you ask for them by name. The 5 that stay implicitly available are the ones Cursor also left open.

## What differs from the Cursor original

| Area | Cursor | here |
|---|---|---|
| Explicit-only invocation | `disable-model-invocation: true` frontmatter | `agents/openai.yaml` → `policy.allow_implicit_invocation: false` |
| Subagents | `Task` tool, `subagent_type` | parallel subagents; custom roles in `~/.codex/agents/*.toml` registered under `[agents.<name>]` |
| Agent files | `agents/*.md` with frontmatter | `agents/*.toml` with `developer_instructions` |
| Model config | `~/.cursor/rules/pstack-models.mdc` | marker-delimited pstack section in `~/.codex/AGENTS.md` |
| Models | cross-vendor (grok / gpt / claude) | `gpt-5.6-sol` / `terra` / `luna`, written `model@effort` |
| Read-only roles | `readonly: true` | `sandbox_mode = "read-only"` |
| Swarm fan-out | cloud agents | parallel subagents, capped by `agents.max_concurrent_threads_per_session` |
| Transcripts | `~/.cursor/projects/<slug>/agent-transcripts/` | `~/.codex/sessions/YYYY/MM/DD/rollout-*.jsonl`, filtered by `session_meta.payload.cwd` |
| Turn reminder | `reminder:` frontmatter | the routing line in the `AGENTS.md` section |
| Standing goal | `/goal` | `.pstack/standing-orders.md`, re-read each tick |
| Long runs | `/loop` | a `codex exec` tick from your scheduler |
| `deslop`, `control-ui`, `control-cli` | `cursor-team-kit` plugin | `$unslop`, and `verify-<app>` from `$create-verification-skill` |
| Slack automation (benny) | included | not ported, see `../cursor/automations/benny/` |

**Recall and sessions.** Codex pools sessions globally rather than per project, so `$recall` scopes by date directory, shortlists from `~/.codex/session_index.jsonl` (`id`, `thread_name`, `updated_at`), and confirms each candidate's `payload.cwd` before reading it.

**Panel diversity.** `how`, `arena`, `architect`, and `interrogate` fan out to a panel. On Cursor those seats sat on four vendors, so disagreement carried signal. Here every seat is an OpenAI model. `$setup-pstack` explains the mitigation: a distinct lens per seat, varied model and effort across seats, and blinded labels for arena's cross-judge.

## Scripts

`skills/poteto-mode/scripts/` runs on Node 24 (the Cursor original targets bun).

```bash
cd skills/poteto-mode/scripts && npm install && npm test && npm run typecheck
```

52 tests, 50 passing, 2 skipped on Windows: the fake-`gt` fixture is a bash script and `execFileSync` cannot resolve it there. They run on macOS and Linux.

## Installing as a plugin (verified)

```bash
codex plugin marketplace add ./          # bare "." is rejected; use "./"
codex plugin add pstack@pstack-local     # the subcommand is `add`, not `install`
```

That lands 44 skills at `~/.codex/plugins/cache/pstack-local/pstack/<version>/`.

**The plugin manifest cannot register the subagent roles.** Codex's plugin
schema takes `skills`, `hooks`, `mcpServers`, and `apps` only, so the two
roles need a separate step:

```bash
cp codex/agents/*.toml ~/.codex/agents/
```

then a block in `~/.codex/config.toml` (use absolute paths; `~` expansion in
`config_file` is unverified on Windows):

```toml
[agents]
enabled = true

[agents.poteto-agent]
config_file = "C:/Users/you/.codex/agents/poteto-agent.toml"
description = "poteto-mode's full agent style for delegated work"

[agents.comment-sicko]
config_file = "C:/Users/you/.codex/agents/comment-sicko.toml"
description = "read-only comment reviewer, invoked through $no-comments"
```

## How invocation actually behaves

Measured against Codex 0.150 with `codex exec`:

| | in context automatically | reachable by `$name` in `codex exec` |
|---|---|---|
| `how`, `why`, `unslop`, `setup-pstack`, `typescript-best-practices` | yes | n/a, already loaded |
| the other 39 | no, by design | **no** |

`policy.allow_implicit_invocation: false` keeps a skill out of the model's
context, which is the point: 44 descriptions would be a large permanent tax.
The documented way back in is `$name` in the interactive CLI or `@name` in
ChatGPT. In `codex exec` there is no skills picker, so `$poteto-mode` is just
text and the skill does not load.

What does work everywhere, including `exec`: ask Codex to read the skill. Given
"find and read the poteto-mode skill", it locates
`~/.codex/plugins/cache/pstack-local/pstack/<version>/skills/poteto-mode/SKILL.md`
on its own and follows it.

If you want the router always routable, drop
`policy.allow_implicit_invocation: false` from
`skills/poteto-mode/agents/openai.yaml` and reinstall. That puts one more
description in every session's context and lets Codex reach for poteto-mode
without being told.
