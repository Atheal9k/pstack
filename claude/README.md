# pstack for Claude Code

The Claude Code port of [pstack](https://github.com/cursor/plugins/tree/main/pstack). 44 skills, 2 agents, 23 playbooks, packaged as a plugin, plus 2 local skills this port adds.

## Install

From the repository root:

```bash
claude plugin marketplace add ./   # the trailing slash matters; bare "." is rejected
claude plugin install pstack@pstack-local
```

Then configure models once, per session type:

```
/pstack:setup-pstack
```

## Invoking

Plugin skills are namespaced, so every skill is `/pstack:<name>`:

```
/pstack:poteto-mode      the router: matches your task to one of 23 playbooks
/pstack:architect        design types and signatures before code
/pstack:arena            N parallel candidates, pick a base, graft the rest
/pstack:how              explain a subsystem, then critique the explanation
/pstack:interrogate      adversarial multi-reviewer pass before shipping
/pstack:tdd              test-driven loop
/pstack:unslop           strip slop from prose
```

Two skills are local to this port and wire pstack to Linear and GitHub:

```
/pstack:tickets          find or file the Linear issue, then take the branch name from it
/pstack:daily-report     turn a PR, or a day of them, back into dotpoints plus links
```

The 21 `principle-*` skills are leaf references that other skills navigate to; you rarely invoke them directly.

## What differs from the Cursor original

| Area | Cursor | here |
|---|---|---|
| Subagents | `Task` tool, `subagent_type: generalPurpose` | `Agent` tool, `subagent_type: "general-purpose"` |
| Model config | `~/.cursor/rules/pstack-models.mdc` (always-applied rule) | marker-delimited pstack section in `~/.claude/CLAUDE.md` |
| Models | cross-vendor (grok / gpt / claude) | `opus` / `sonnet` / `haiku` tiers |
| Swarm fan-out | cloud agents (`environment: "cloud"`) | background subagents, `isolation: "worktree"` when they write |
| Transcripts | `~/.cursor/projects/<slug>/agent-transcripts/` | `~/.claude/projects/<slug>/<uuid>.jsonl` |
| Turn reminder | `reminder:` skill frontmatter | the routing line in the `CLAUDE.md` section |
| Standing goal | `/goal` | `.pstack/standing-orders.md`, re-read each tick |
| `deslop`, `control-ui`, `control-cli` | from the `cursor-team-kit` plugin | `/pstack:unslop`, and `verify-<app>` from `/pstack:create-verification-skill` |
| Slack automation (benny) | included | not ported, see `../cursor/automations/benny/` |

**Panel diversity.** Skills like `how`, `arena`, `architect`, and `interrogate` fan out to a panel of reviewers. On Cursor those seats sat on four different vendors, so disagreement carried signal. Here every seat is a Claude model. `/pstack:setup-pstack` explains the mitigation: distinct lens per seat, alternating tiers, and blinded labels for arena's cross-judge.

## Scripts

`skills/poteto-mode/scripts/` runs on Node 24 (the Cursor original targets bun). Skill bodies reference it as `${CLAUDE_PLUGIN_ROOT}/skills/poteto-mode/scripts/...`, which resolves to the installed plugin directory.

```bash
cd skills/poteto-mode/scripts && npm install && npm test && npm run typecheck
```

## Updating after you edit the repo

`claude plugin install` copies the tree into
`~/.claude/plugins/cache/pstack-local/pstack/<version>/`. It is a copy, not a
symlink, so edits here do not reach an installed session. After changing a
skill, reinstall:

```bash
claude plugin uninstall pstack@pstack-local
claude plugin install pstack@pstack-local
```

Bump `version` in `.claude-plugin/plugin.json` when the change is worth
tracking, since the cache is keyed by version.

## Token cost

`claude plugin details pstack` reports the real numbers. As shipped:

- **~3.8k tokens always-on**, added to every session. That is 44 skill
  descriptions plus 2 agent descriptions, which is what lets the model route
  to them.
- Bodies load only on invoke. The heavy ones are `poteto-mode` (~6.3k),
  `technical-writing` (~3.8k), `how` (~2.5k), and `unslop` (~2.2k).

If ~3.8k always-on is too much for a given project, `claude plugin disable
pstack` turns it off without uninstalling.
