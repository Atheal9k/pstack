---
name: tickets
description: "Turn a task into a Linear issue and take the branch name from it. Use before cutting a branch for any new piece of work, and for \"make a ticket for this\", \"what branch should I use\", \"is there an issue for this already\". Searches Linear first, creates and estimates the issue only when none exists. For the reverse direction (a branch or PR back to a summary) use daily-report."
---

# Tickets

Every branch starts from a Linear issue. Search first, create only when nothing matches, then take the branch name from Linear rather than inventing one.

## The triple

A unit of work is one triple. A Linear issue, a git branch, a PR. The issue key inside the branch name is the join key that binds all three, and Linear does the binding itself. Name the branch with the key and Linear attaches the PR to the issue with no further action.

A real one, from `get_issue` on `APP-940`:

```
issue    APP-940
branch   victor/app-940-desktop-main-process-crashes-on-wake-object-has-been
PR       https://github.com/aeredium/stablepro-trader/pull/45
```

Two rules follow, and both matter more than they look.

- **Never invent a branch name.** Linear returns the canonical one in the `gitBranchName` field, already slugged and truncated. Copy it verbatim. A hand-written branch that drops or mangles the key silently breaks every link downstream, and nothing warns you.
- **Never open a branch with no issue behind it.** The work becomes invisible to `daily-report`, to the cycle, and to anyone reading the board.

Resolving the triple backwards, from a branch or PR to what was done, is the **daily-report** skill. Don't duplicate it here.

## Steps

### 1. Pick the team

Teams are per repo, so read the repo instead of guessing. Existing branches carry the key:

```bash
gh api 'repos/{owner}/{repo}/branches?per_page=100' --jq '.[].name' \
  | grep -oiE '\b[a-z]+-[0-9]+\b' | cut -d- -f1 | sort | uniq -c | sort -rn | head
```

The dominant key is the team. Map it with `list_teams`. Fall back to the current branch's own key, then to asking, in that order. Ask only when the repo has no keyed branch at all.

### 2. Search before you write

Duplicate issues are the expensive failure here, and they are easy to create because your phrasing is rarely the phrasing already on the board.

```
list_issues(team: <team>, query: <the task in the user's words>,
            fields: ["title", "url", "gitBranchName", "status", "estimate", "assignee"])
```

Run it two or three times with different vocabulary. Search the symptom, the symbol name, and the subsystem separately. A crash ticket may be filed under the error string, the file, or the user-visible effect. Include `includeArchived: false` results only; a closed issue for the same work is a signal to ask before reopening, not a match to reuse.

A match is the same work, not a related area. Same subsystem is not a match. When you are unsure, treat the existing issue as the parent and create a sub-issue with `parentId`.

### 3. When it exists, use it

Read it with `get_issue` and take `gitBranchName`. Then bring the issue up to date with reality, because a stale board is the reason people stop trusting it:

- `assignee: "me"` when it is unassigned.
- `state: "In Progress"` when it is still in Todo or Backlog.
- Leave the estimate alone. Someone already made that call.

Report the issue's existing description back to the user before you start. It usually carries acceptance criteria you would otherwise miss.

### 4. When it does not, write it

Check `list_templates(team: <team>, type: "issue")` first and pass `template:` to `save_issue` when the team has one. The template is the team's own contract and it beats anything written here.

With no template, write four sections. This shape is the one already in use on the board, so match it.

- **What happens.** The observed behavior or the requested change. Concrete, with the real symbol, file, or error string. Paste the stack trace or the error when you have one.
- **Suspected root cause.** For a bug, where you think it lives and why, citing `file:line`. Say "unknown" when it is unknown. A guess dressed as a finding is worse than a gap.
- **Impact.** Who is affected and how badly. This is what sets priority, so do not skip it.
- **Acceptance criteria.** A checklist of what has to be true to close it. Each line is checkable by someone who did not write the ticket. "A repro that fails before the fix and passes after" is a criterion. "Works correctly" is not.

Set `team`, `title`, `description`, `assignee`, `priority`, `estimate`, and `labels`. Link the source in `links` when the task came from Sentry, a PR comment, or a support thread. Set `project` when the work belongs to one; `list_projects` gives the names.

The title is a sentence that says what is wrong or what is being built, not a topic. Write it through the **technical-writing** and **unslop** skills like any other prose.

### 5. Cut the branch

```bash
git fetch origin && git checkout -b '<gitBranchName>' origin/main
```

Then confirm the triple to the user. The issue URL, the branch name, and the estimate with one line of reasoning.

## Estimating

Read the scale before you use it. `get_team` does not return the estimation type, so sample the board instead:

```
list_issues(team: <team>, limit: 50, fields: ["title", "estimate"])
```

The returned `estimate` is `{value, name}`, for example `{"value": 3, "name": "3 Points"}`. Use the values actually in use on that team. A team with no estimates anywhere is a team that does not estimate, so omit the field rather than starting a convention on your own.

On the Fibonacci points scale in use today, anchor on scope and on how much design is still open. Both are observable before the work starts, which is the point. Time is not.

| Points | Shape |
|---|---|
| 1 | One file. The change is obvious and there is nothing to design. |
| 2 | A few files in one subsystem. The approach is already known. |
| 3 | One subsystem, but the approach needs designing, or the repro is the hard part. |
| 5 | Crosses subsystems or repos, or the design is genuinely contested. |
| 8 | Needs its own plan. Split it into sub-issues and estimate those instead. |

Calibrate against the board, not against this table. Pull two or three recent issues at the value you are about to assign and check that yours is the same size. When it is not, move it.

State the estimate and the one fact that set it. "3, because the fix is one subsystem but the repro needs a destroyed-window harness" is useful. A bare number is not.

## Guardrails

- **Search is not optional.** Creating a duplicate costs more than the search does, every time.
- **One issue per branch.** Two unrelated changes on one branch make the daily report wrong and the review worse. Cut a second branch.
- **Do not close issues from here.** This skill opens work. The PR closes it.
- **Creating an issue is reversible; deleting one is not.** Create freely. Never delete or archive an existing issue to make room for yours, and never rewrite someone else's description. Add a comment with `save_comment` instead.
