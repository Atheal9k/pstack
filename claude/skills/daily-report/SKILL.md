---
name: daily-report
description: "Turn shipped work back into a short report. Use for \"what did I do today\", \"daily report\", \"standup\", \"write up my day\", and for any single PR link, PR number, or branch name handed over with no question attached. Each entry is a few dotpoints on what was done plus the PR link and the Linear issue link. The day runs 08:00 to 02:00 the next morning unless told otherwise. For the forward direction (a task into a new issue and branch) use tickets."
---

# Daily report

Resolve shipped work back to what it was for. One PR or a whole day of them, same output either way.

## The triple

A unit of work is one triple. A Linear issue, a git branch, a PR. You are handed one corner and you complete the rest. The **tickets** skill builds the triple going forward; this skill reads it back.

The join key is the issue key inside the branch name. Two ways to cross, and you should confirm with both when they are cheap:

- **Branch to issue.** Extract `[a-z]+-[0-9]+` from the head ref. `victor/app-940-desktop-main-process-crashes-on-wake` gives `APP-940`. Feed it to `get_issue`.
- **Issue to PR.** `get_issue` returns `attachments[]`, and Linear puts the PR there itself. Any attachment URL matching `github.com/{owner}/{repo}/pull/{n}` is a linked PR. Commit URLs also land in that array, so filter on `/pull/`.

When the branch carries no key, say so in the entry rather than guessing. An unticketed PR is a real finding and the user wants to see it, because the fix is to file the issue.

## The day

Default window. 08:00 local on day D through 02:00 local on D+1. That is 18 hours, and it deliberately crosses midnight.

Which D is "today" depends on when you are asked. One rule covers it:

> **D is today when the local time is 08:00 or later. Otherwise D is yesterday.**

Asked at 09:00, the window is today 08:00 to tomorrow 02:00, still open. Asked at 00:30, you are inside yesterday's window, so D is yesterday. Asked at 05:00, in the gap between windows, D is yesterday and its window has just closed. Say which window you used, with real dates, before the entries. Do not make the user work it out.

Overrides the user can hand you. A named date, a range ("this week", "since Friday"), a different clock ("make it 9 to 6"), or a plain calendar day. Take them literally and restate what you used.

Do not do this arithmetic in your head. A window that crosses midnight, a month end, and a timezone offset at once is where it goes wrong quietly, and a day-off report looks entirely plausible. Run the script:

```bash
node "${CLAUDE_PLUGIN_ROOT}/skills/daily-report/scripts/window.mjs"
```

It prints the window and the ready-made search qualifier for it. `--now ISO` computes any other moment, `--date YYYY-MM-DD` pins D outright, `--start H --end H` changes the clock, and `--contains ISO` answers whether one timestamp falls inside the window, which is the filter step 2 needs. `--self-test` proves the boundaries still hold.

## Steps

### 1. Collect the candidates

`gh search prs --updated` filters on last-touched, so a PR you worked on inside the window can sit outside it once someone comments later. Take a superset and narrow afterwards. Anything you touched in the window has `updatedAt` at or after the window start, so the open-ended lower bound the script prints is a safe net. Run that command as printed.

Add `--owner <org>` when the user only wants work work. Leave it off by default; personal repos are still their day.

For a single PR or branch handed to you directly, skip this step. Resolve that one and go to step 4.

### 2. Narrow on real events

Pull the actual timestamps for each candidate and keep it only when something you did lands inside the window.

```bash
gh pr view <n> --repo <owner>/<repo> \
  --json number,title,url,state,headRefName,body,createdAt,mergedAt,closedAt,additions,deletions,changedFiles,commits
```

It counts when `createdAt`, `mergedAt`, or any `commits[].committedDate` falls inside the window. Test each with `window.mjs --contains <iso>` rather than by eye. It does not count when the only thing in the window is someone else's comment or a bot push. Drop it silently in that case.

A PR opened days ago and merged inside the window belongs to the window. So does one opened inside the window and still open. Both are the day's work.

### 3. Resolve each to Linear

Take `headRefName`, extract the key, call `get_issue`. Batch the lookups; they are independent.

Cross-check that the issue's `attachments[]` actually contains this PR. When it does not, the branch name and Linear have drifted apart, which usually means the branch was hand-written. Flag it in the entry.

### 4. Write the entry

Say what changed and who notices. Not what the diff touched.

The PR body is the best source when the repo writes PRs through the **opening-a-pr** playbook, so read its `## Why` and `## Scope` first. Otherwise build from the commit subjects and bodies, which carry the reasoning, and use `changedFiles` only to check that you have not missed a whole area. Read the diff only when the PR body and commits leave you unable to say what changed.

Two or three dotpoints. One when the PR is small. Never more than four; a PR that needs five was two PRs.

```
**fix(desktop): guard the main window read behind liveMainWindow**
- Stops the main process crashing on wake when the window is already gone.
- Closes the stale-`mainWindow` pointer at the source, so every consumer gets a live window or nothing.
- Adds a repro that drives the real `powerMonitor` listeners and fails without the fix.
PR https://github.com/aeredium/stablepro-trader/pull/45 (open)
Linear https://linear.app/aeredium/issue/APP-940/... (In Review, 3 points)
```

Every line names a real symbol, file, or behavior. "Various improvements", "refactored code", and "updated dependencies" are not entries. If a PR genuinely did nothing worth a sentence, one line is the honest answer.

### 5. Assemble the report

Group by repository, then order by merge time inside each group. Put merged work above open work; the day's shipped output is what the reader came for.

Open with one line stating the window and the totals, for example `Sun 31 Aug 08:00 to Mon 1 Sep 02:00 (AEST). 4 PRs, 3 merged, across 2 repos.`

Close with two short sections, and drop either when it is empty:

- **Still open.** The PRs from this window that have not merged, and what each is waiting on. Read it from the PR, not from memory.
- **No ticket.** PRs whose branch carried no issue key. These are the ones to file after standup.

Write the whole thing through the **unslop** skill. Sanitize anything private before it goes into a channel the whole company reads.

## Guardrails

- **Never invent a link.** Every PR and issue URL comes from a `gh` or Linear response in this session. A plausible-looking URL that 404s costs more trust than a missing line.
- **State the window before the entries.** A report whose window the reader has to infer is a report they have to redo.
- **Empty is a valid report.** Say the window was empty. Do not widen it to find something.
- **Report, do not edit.** This skill reads. Moving issues, closing them, or posting the report anywhere is a separate action the user asks for.
- **A day that spans two calendar dates keeps one D.** Work at 01:00 on the 1st belongs to the 31st's report and must not appear in both.
