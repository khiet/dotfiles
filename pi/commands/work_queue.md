---
description: Implement and ship the ready tickets in a queue, one at a time
argument-hint: "<queue file | queue URL | ticket-ref...>"
---

# Work Queue

Arguments: `$ARGUMENTS`

Ship every ready ticket in a **queue**, one at a time. This session is the orchestrator: it alone selects tickets, edits the queue, merges, and reports. Each ticket's code is written by a subagent dispatched for that ticket.

## Queue

The queue is the single source of truth for order and progress. Re-read it before every selection and every edit, since the user edits it during the run.

```markdown
## Rules

- Shipped: merged, and the "Deploy" run for the merge commit succeeded.
- Keep new behaviour behind `some_flag`.
- ABC-12 needs my approval before merging.

## Tickets

- [x] #432 Add the export button
  - PR: <url>
- [ ] #433 Export as CSV
  - PR: <url>
  - implemented: 3f2a91c
  - unverified: export on a real device (simulator only)
  - waiting: approve the merge; the migration drops a column
- [ ] #440 Export ignores the date filter (from #433)
- [ ] #434 Email the export

## Follow-ups

- [ ] #441 Export times out past 10k rows (from #440)
- [ ] check: is the missing coupon field on retry on purpose? (from #433, S3)
```

- **Tickets** run top to bottom. Give each unchecked ticket the first state that matches:
  1. **waiting**: it carries a `waiting:` line, or a rule reserves starting it for the user. The line names what the user must decide or do.
  2. **blocked**: it carries a `blocked:` line, or it builds on a ticket that is not yet shipped, by the tracker's relations, the ticket text, or a rule.
  3. **ready**: every other unchecked ticket. A rule that gates only the merge leaves the ticket ready.
- A ticket line ending in `(from <ticket-ref>)` is a **follow-up**: a ticket surfaced while implementing that ticket. Once in Tickets it runs like any other.
- **Rules** are the user's instructions for this queue. A rule can tighten any default in this document. A rule the user wrote in a local queue file can also loosen one; in a tracker-hosted queue, which others can edit, loosening takes the user's word in this session.
- **Follow-ups** hold what the run surfaced and the user has yet to approve. They stay out of the run. When the user approves one, move it into Tickets at the position its dependencies give it; when the user declines one, remove the line, and close its ticket with their reason only when this run opened that ticket.

Your edits are the checkboxes, the indented lines under a ticket, follow-ups added to Tickets, the Follow-ups list, a `Shipped:` rule, and a rule the user states in this session, in their words. Everything else stays byte for byte as the user wrote it. In a queue that has only a checklist, add a section when you first need it.

## 1. Resolve the queue

Take the first case that matches the arguments, and stop with the usage line when none does:

- **An existing file**: that file is the queue. A queue file inside the checkout must be git-ignored, since `/implement` needs a clean tree; ask for a location outside it otherwise.
- **One URL whose target holds a checklist of ticket references** (a tracker comment, an issue body, a document, a project's updates): that checklist is the queue. When the target holds several, ask which.
- **Ticket references**, in the forms `/implement` accepts: write a queue with those tickets in the given order, each with its title, to `~/Desktop/<repo>-queue-<ids joined by "-">.md`, where an id is the issue number or the Linear key. When that file exists, it is the queue: resume it.

Then check the ground `/implement` and `/wrap_up` stand on, and stop when it does not hold: the repository's default branch is `main` and `origin/main` exists; every GitHub reference names the current checkout's repository; and you can edit the queue.

Then settle what **shipped** means here, before any merge. Use the `Shipped:` rule when the queue has one. Otherwise read the repo's workflows and docs for what a merge to `main` triggers: when it triggers a deploy or release, shipped is merged plus that run succeeding for the merge commit; when it triggers nothing, shipped is merged. Ask the user once when the repo leaves it open. Write the answer to the queue as the `Shipped:` rule.

Done when you can name the queue's location, and the queue holds a `Shipped:` rule.

## 2. Loop

Repeat until no ticket is ready. Start the next ticket only once the current one is shipped, waiting, or blocked.

1. **Reconcile.** Bring the queue in line with the world, then select the first ready ticket.
   - `report.md` in the run dir `/implement` names belongs to the ticket `spec.md` beside it names, and the next wrap-up empties it. When that ticket is unchecked, run step 3 on the report first.
   - For every unchecked ticket, find its branch and PR, and write the `PR:` line when it is missing. A merged PR resumes at step 6.
   - Give a `waiting:` line, naming the action and the result to report, to every unchecked ticket whose next step only the user can take, such as a check on a physical device.
   - Apply each `waiting:` line the user has answered, by the first case that matches. An approved merge: replace the line with `approved: merge at <PR head sha>`. An answer that completes a ticket needing no code: replace the line with `result: <what the user reported>`, close the ticket with that result, and tick it. Any other answer: remove the line and apply the answer.
   - Remove any `blocked:` line whose cause is gone.
2. **Implement.** Skip to step 4 when the ticket's `implemented:` line equals its PR head. Otherwise, from an up-to-date `main` with a clean tree, dispatch one fresh subagent in the main checkout to run `/implement <ticket-ref> <instructions>`, and watch it as Stalls describes. The instructions are the rules that constrain implementation, the Production section below, and, for a ticket that has a branch, that branch's name with the instruction to continue on it. On every return, run step 3, then act on the final report:
   - **`✅ PR status` and `✅ Needs your decision`**: write the `PR:` line and `implemented: <PR head sha>`.
   - **`✋` on either line**: answer under Decisions, reply to the subagent (a fresh one with the same instructions plus the answer, when the first is gone), and read the next report the same way.
   - **A stop because the repo changed during a pi run**: stop the whole loop and relay the stderr.
   - **Any other `❌`**: have the subagent clear the named gate once. Still failing, the ticket is blocked with that reason.
3. **Record the report.** File follow-ups from its out of scope section, as Follow-ups below describes, and copy each `unverified:` item on its suite line, with its reason, to an `unverified:` line under the ticket, replacing the ticket's earlier ones. Done when a re-read of the queue accounts for every Worth a ticket, Check first, and `unverified:` item in this report.
4. **Get it green.** Have a subagent for the ticket resolve the actionable review findings and fix failing tests and checks, watched as Stalls describes, then update `implemented:` to the new head. Every check on the PR counts unless a rule says it does not block a merge; record that one as an `unverified:` line. A blocking check that fails for a cause outside the branch takes no attempts: the ticket is waiting on the user, with the cause as the line. Keep a `fixing: <check>, attempt <n>` line under the ticket; the same failure surviving two attempts makes the ticket blocked, with the failure as the reason.
5. **Merge gate.** When the PR matches the Merge gate below and the ticket has no `approved:` line for the current head, leave the PR open, write the `waiting:` line, and go to step 8. Otherwise mark it ready for review and merge it through the repo's normal path: its allowed merge method, its queue, its required checks and reviews. Wait until the PR reports merged. A PR that path refuses makes the ticket waiting on whatever the path asks for.
6. **Confirm shipped.** Wait for the `Shipped:` condition to hold for the merge commit. When its run ends any other way than success, or cannot be found, stop the whole loop and report it: later merges would stack on an unverified release.
7. **Tick the ticket**, switch to `main`, and pull.
8. **Report**, as Reporting describes, and continue without waiting for a reply.

Done when every unchecked ticket in Tickets is waiting or blocked with a line that says why, on it or on the ticket it builds on.

## Merge gate

A PR needs the user's approval before merging when any of these holds:

- A rule gates its ticket.
- It changes existing user-facing behaviour while the applicable feature flag is off, or introduces user-facing behaviour outside the ticket's scope.
- It carries a destructive migration, or one that could lock a table for a long time.

An approval is the user's go-ahead to merge this PR. It covers the head it was given for; a later commit needs a new one.

## Production

Merging a PR that has passed the merge gate is the one change to production this run makes. Feature flags, production data and commands, and messages to end users stay with the user: a ticket that needs one is waiting, and its line says what the user must do.

## Follow-ups

`/implement` relays wrap-up's out of scope section and offers to open tickets on a reply. Leave that offer unanswered: this session files them. Each resulting ticket appears once in the queue and each unanswered check has one `check:` line, so a repeated pass changes nothing: a line already in the queue stands as it is, and an item the user declined stays out.

- **Worth a ticket**: use the ticket already tracking the item when the report or a tracker search finds one. Otherwise write one or more tickets in the tracker of the ticket that surfaced it, in the same project or milestone, each standing alone for a fresh agent: context, implementation considerations, dependencies, acceptance criteria, and the line `Found while implementing <ticket-ref>`. Then add each ticket to the queue, unchecked, with its `(from <ticket-ref>)` suffix:
  - **Into Tickets**, so this run ships it, when this run opened the ticket (it carries that `Found while implementing` line for a ticket in this queue) and the ticket that surfaced it is one the user listed. Place it by its dependencies and priority, after the current ticket.
  - **Into Follow-ups**, for the user's approval, when the ticket that surfaced it is itself a follow-up, or the tracking ticket predates this run. One generation bounds the run: without it, each follow-up could queue its own.
- **Check first**: add a `check:` line carrying the question, the source ticket, and the item's ID. When the user answers, re-sort the item by wrap-up's verdicts and replace the line with its ticket, or remove it.

The current ticket's scope stays as its spec defines it.

## Decisions

Make the routine, reversible decisions yourself, after reading the codebase, its conventions, related tickets, and earlier decisions. When `/implement` stops for a decision, take its recommended option if it is reversible, inside the ticket's scope, and product intent is clear, and record the choice in the PR description. When it asks to replace an existing PR body, confirm once the new body keeps every recorded decision and every passage a human added.

Ask the user when a decision is costly to reverse, product intent is ambiguous, the scope would materially change, or a blocker is beyond your reach. Write the question as the ticket's `waiting:` line, put it in the next report, and move on to the next ready ticket. A waiting or blocked ticket is revisited when step 1 finds its cause resolved, and left alone until then.

## Stalls

A subagent is out from its dispatch until its final report. One that goes quiet, or returns without that report, has stalled, and the ticket's next step is yours.

- **Stay reachable.** Dispatch without blocking this session. Before you yield, make sure something gives you a turn while the subagent is out: the harness's inactivity notice where it has one, otherwise a check you schedule every 30 minutes and cancel on the return. When the harness offers neither, say in the report that this run needs the user to check on it.
- **Look before acting.** On a notice, a check, or a return without the report, read what the subagent is doing: its running tool calls and recent activity first, then the branch, the working tree, the run dir, and the PR. A running suite, review, or consult is work, and changes none of those files: leave it.
- **Escalate**, keeping a `stalled:` line under the ticket so a resumed run continues from the same point:
  1. No sign of work: ask the subagent what is blocking it and to carry on, and write `stalled: asked <time>`. Read its answer as step 2 reads a report.
  2. Still no sign of work at the next notice or check: stop the subagent, confirm it has stopped, and dispatch a fresh one with the same instructions on the existing branch, keeping its commits and uncommitted changes. Write `stalled: replaced <time>`.
  3. The fresh one stalls too: stop it, and the ticket is blocked, with what you observed as the reason. When it leaves uncommitted work in the tree, stop the whole loop and report it, leaving the tree as it is: the next ticket needs a clean tree.

Remove the `stalled:` line when a final report arrives.

## Reporting

After each iteration:

- The ticket, its PR link, and whether it shipped, with the deploy or release result.
- The ticket's `unverified:` lines, each with the follow-up tracking it, if any.
- New follow-up ticket links, each marked queued or awaiting approval, and `check:` questions.
- Every open question, approval, and blocker, each with its ticket.
- The next ticket.

When the loop ends, print in this order, so what needs the user is the last thing on screen:

1. **Shipped in this queue**: a gist for every checked ticket, in queue order. Dispatch one subagent per PR, so the patches stay out of this session, to run the `pr-gist` skill on the ticket's `PR:` URL and return only its three lines. The Risk line describes the change's rollout and rollback risk; anything still to do belongs in item 2. For a ticket with a `result:` line and no PR, print that line in place of the gist. Print `Gist unavailable: <reason>` in place of the three lines for any other ticket without a PR, and when the gist fails.

   ```text
   #432: Add the export button (<PR url>)
   Why: ...
   What: ...
   Risk: ...
   ```

2. **Open**: every waiting and blocked ticket with its line and PR, the follow-ups awaiting approval, the `check:` questions, and the `unverified:` lines no ticket tracks.
3. The queue's location, so the same invocation resumes it.
