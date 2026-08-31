# pstack, three ways

If you want to go fast, go deep first. pstack helps you write less, but higher quality code: rigorous agent workflows you can parallelize with confidence.

44 skills, 23 task playbooks, 21 principles. `poteto-mode` is the router, matching a task to a playbook; the `principle-*` skills are the leaves each decision has to trace back to.

Originally a [Cursor plugin by Lauren Tan](https://github.com/cursor/plugins/tree/main/pstack). This repo carries that original untouched plus two ports, so the same workflows run wherever you work.

Vendored from `cursor/plugins` pstack v0.14.3, upstream commit `46756f8`.

## The three flows

| | [`cursor/`](./cursor) | [`claude/`](./claude) | [`codex/`](./codex) |
|---|---|---|---|
| Target | Cursor | Claude Code | Codex CLI and ChatGPT |
| Packaging | `.cursor-plugin/` | `.claude-plugin/` (plugin) | `.codex-plugin/` (plugin) + install script |
| Invocation | `/skill` | `/pstack:skill` | `$skill` (CLI), `@skill` (ChatGPT) |
| Subagents | `Task` + `subagent_type` | `Agent` + `subagent_type` | parallel subagents + TOML roles |
| Agent files | 2 × `.md` | 2 × `.md` | 2 × `.toml` |
| Models | cross-vendor | `opus`/`sonnet`/`haiku` | `gpt-5.6-sol`/`terra`/`luna` @ effort |
| Model config | `~/.cursor/rules/pstack-models.mdc` | section in `~/.claude/CLAUDE.md` | section in `~/.codex/AGENTS.md` |
| Scripts runtime | bun | Node 24 | Node 24 |
| Explicit-only skills | `disable-model-invocation` | `disable-model-invocation` | `agents/openai.yaml` policy |
| Slack automation (benny) | included | — | — |
| Linear ticketing | — | `tickets`, `daily-report` | — |
| Guide docs | `docs/guide/` | — | — |

`cursor/` is a byte-for-byte copy of upstream. The ports drop benny (Slack-triggered automation, which has no equivalent primitive on either platform) and the Cursor-specific guide docs; everything else carries over.

## Install

**Cursor** — point your plugin install at [`cursor/`](./cursor), or take it from upstream.

**Claude Code** — from the repo root:

```bash
claude plugin marketplace add ./   # the trailing slash matters; bare "." is rejected
claude plugin install pstack@pstack-local
/pstack:setup-pstack
```

**Codex / ChatGPT**:

```bash
codex plugin marketplace add ./ && codex plugin add pstack@pstack-local
# or, without a marketplace: bash codex/scripts/install.sh
# paste the printed [agents] block into ~/.codex/config.toml
$setup-pstack
```

Each flow has its own README with the details: [claude/README.md](./claude/README.md), [codex/README.md](./codex/README.md).

## First steps

Run `setup-pstack` once to pick models per role, then hand it real work:

```
/pstack:poteto-mode      (Claude Code)
$poteto-mode             (Codex / ChatGPT)
/poteto-mode             (Cursor)
```

It reads your task, matches a playbook, and copies that playbook's steps into a todolist before touching anything.

## What the ports changed

The skill bodies are the same prose. What changed is everything platform-shaped around them:

- **Subagent vocabulary.** Tool names, role names, read-only handling, and how a panel of reviewers gets spawned.
- **Model matrices.** The original assigned roles across four vendors on purpose, so panel disagreement carried signal. Each port collapses to one vendor and recovers diversity a different way: a distinct lens per seat, varied tier and reasoning effort, and blinded labels for arena's cross-judge. Both `setup-pstack` skills say this out loud rather than pretending the panels are unchanged.
- **Cloud fan-out.** Cursor's cloud agent fleet becomes local parallel subagents with worktree isolation, and cloud-sleeper wake chains become each platform's own tick mechanism.
- **Transcript mining.** `recall`, `reflect`, `show-me-your-work`, and the session-pickup playbook read real per-platform paths, verified against a live install of each.
- **Standing goals.** Cursor's `/goal` becomes `.pstack/standing-orders.md`, re-read on every tick.
- **Scripts.** bun becomes Node 24: `node:test` plus a small `expect` shim, `npm ci` in place of `bun install`, and one TypeScript parameter property rewritten so plain `node` can strip types without a transform flag.

The port passes live in [`.port/`](./.port) as re-runnable scripts, so every transformation is reviewable and re-appliable when upstream moves.

## License

MIT, per the upstream plugin. See [LICENSE](./LICENSE).
