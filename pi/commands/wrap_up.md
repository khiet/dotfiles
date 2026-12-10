---
description: Close out a branch after implementation
argument-hint: "[issue-ref] [scope instructions] | --run-spec <issue-ref>"
---

# Wrap Up

Run the post-implementation pass over the current branch, then lint the whole branch once at the end with auto-fix.

Arguments, if provided: `$ARGUMENTS`

`/implement` passes `--run-spec <issue-ref>` to select the spec it wrote. Otherwise the first word, if present, is the issue reference, and the rest is scope instructions: what the implementer was told beyond the issue.

## Review Findings

A finding is one reported problem with a location in the diff and the claim made about it. Treat each item the review reports as one finding however the review groups them (by axis, file, or severity). Sort every finding into one of three buckets. Steps 9, 15, 16, and 17 consume them.

- **Fix now:** a defect in code the current branch touched, where the correct fix is unambiguous and small enough to review in one commit. A missing test for behavior the branch added is one too; when no reliable test is possible, record `unverified: <behavior> (<reason>)` on the suite result line instead.
- **Needs your decision:** the fix requires a product, API, or architecture choice, or it contradicts the plan the branch is implementing. Present it as a numbered question with lettered options carrying a one-clause trade-off each, two to four options including "leave as is" when viable, exactly one marked `(Recommended)`.
- **Out of scope:** a pre-existing issue, or a fix that would grow the branch beyond its plan. First look up every fact that could change the finding's verdict, in any source you can reach, until the facts settle it or only the user can supply what is missing. Use read-only access to outside systems. When the finding describes a failure, rate its likelihood: `common`, `plausible`, or `rare`, with the condition that causes it in plain words. `rare` means the condition needs broken setup, a misconfiguration, or an unlikely sequence. Then give each finding one verdict, by the first that matches, whatever its age or reviewer count:
  - **Drop as rare:** the likelihood is `rare` and the consequence is not severe: mild, or recovering on its own. Give the reason as `rare: <trigger>; <why mild>`. A rare trigger with a severe consequence, such as data loss, a security hole, or money, goes on to Ticket.
  - **Ticket:** it has a next step, and either a concrete consequence for a user or the system or committed work still missing. Search the spec's tracker for an existing ticket. With no known tracker, say `tracker unknown`.
  - **Check first:** a fact still missing after that lookup, which only the user can supply, could make it a ticket. Examples are their intent or something you cannot access. Say what you checked, then ask for the fact.
  - **Drop:** everything else. Give the reason in a few words.

## Process

Do not push. Decide each gate from the diff and report every skip with its gate.

The run dir is `$(git rev-parse --git-dir)/agent-run/`. It holds `findings.md`, the held findings, and `report.md`, the final report. Steps 16 and 17, and callers such as `/implement`, read these files, since the conversation may hold only a summary by then. An empty file counts as missing; `none` in `findings.md` means step 9 finished with nothing held.

1. **Resolve the branch**
   - Before any check below can stop the run, create the run dir if missing and empty `findings.md` and `report.md` there (`: > <file>`), so the files there are always this run's. Truncate rather than delete; leave `spec.md`, since step 4 reads it. Stop if either file cannot be emptied.
   - `git branch --show-current`. Stop if it prints `main` or nothing (detached HEAD): wrap up needs a feature branch.
   - Pick the base, the ref every later step diffs against. Run `git fetch origin`; the base is `origin/main` when `git rev-parse --verify origin/main` succeeds, otherwise local `main`. Stop if neither exists. GitHub diffs the PR against `origin/main`, and a local `main` that is behind it would add other people's commits to the diff.
   - `git diff <base>...HEAD --stat`. Stop if it is empty.
   - `git status --short`. Stop if the working tree is dirty: wrap up needs a committed branch, since later steps commit.

2. **Evaluate the `test-gap` gate**
   - Run unless every changed path in the step 1 diff is documentation, or the project has no test suite. Refactors and removals run too, since removed code leaves stale tests behind and the skill reviews branch-introduced tests.
   - Record the decision and reason.

3. **Run `test-gap`** (if gated in)
   - Use the `test-gap` skill with the base as its base ref. Its commit carries a `test:` subject.

4. **Resolve the spec**
   - With `--run-spec`, the spec file is `spec.md` in the run dir. Stop if it is missing: the reviewers need the scope `/implement` used.
   - Otherwise the issue is the reference above when given, or the reference in the branch's commit footers. Read it from its tracker, comments included, and write its contents to a temp file, the spec file. Append any scope instructions under a heading that says they override the issue where the two conflict. Without this the reviewers report work the instructions excluded as missing.
   - Record `no spec` when that run finds none. The review still runs and reports the missing spec itself.

5. **Evaluate the pi code review gate**
   - Run when `CLAUDECODE` is `1` in the shell.
   - Record the decision and reason. Every pi code review skip is recorded as `skipped (<reason>)`, for example `skipped (host is not Claude Code)`.

6. **Start the pi code review** (if gated in)
   - Run `~/dotfiles/scripts/pi-review.sh <base> <spec file>` as a background command with stdout and stderr captured. Omit the spec file when step 4 recorded `no spec`.
   - Record a launch failure as a skip in step 5's format.

7. **Run `code-review`**
   - Use the `code-review` skill with the base as the fixed point and the spec file as the spec.
   - Hold its findings for step 9.

8. **Collect the pi code review** (if started)
   - Wait for the step 6 command to exit. Its stdout is pi's report. On any failure it exits non-zero with the reason on stderr.
   - Exit 3 means the repo changed during the review. Stop and print the script's stderr, which shows what changed. Continuing would let step 9 commit them.
   - Record any other non-zero exit as a skip in step 5's format with the stderr reason, and continue with the step 7 findings alone.

9. **Sort the review findings**
   - Merge the step 7 and step 8 findings. A finding both reviewers report appears once, tagged `(both reviewers)` as higher confidence.
   - Sort every finding through Review Findings. Apply only the "fix now" findings and commit them on their own with a `fix:` or `refactor:` subject. Hold the other two buckets for step 17.
   - Write the held findings to `findings.md` in the run dir, each under its bucket with everything step 17 prints for it; write `none` when nothing is held. Done when the decision and out of scope sections could be printed from the file alone.

10. **Evaluate the `comment-refactor` gate**
    - `git diff <base>...HEAD --unified=0`. Run when the diff adds, modifies, or removes at least one comment line. Record the decision and reason.

11. **Run `comment-refactor`** (if gated in)
    - Use the `comment-refactor` skill with the base as its base ref. Its commit carries a `docs:` subject.

12. **Lint**
    - Run the project's linter with auto-fix. Commit anything it changed with a `style:` subject.

13. **Run the test suite**
    - Run the project's tests, or record `skipped` when the project has no test suite. Report failures with the actual output.

14. **Evaluate the `smoke-test` gate**
    - Run when step 13 passed (or was skipped for lack of a suite) and at least one changed path renders UI, as step 1 of the `smoke-test` skill defines UI. Record the decision and reason; a failed suite is a skip with that gate.

15. **Run `smoke-test`** (if gated in)
    - Use the `smoke-test` skill with the base as its base.
    - Sort its `Failed` findings through Review Findings. Apply only the "fix now" findings, commit them on their own with a `fix:` subject, then re-run step 12's linter and step 13's suite once. Hold the other two buckets for step 17 by appending them to `findings.md` in step 9's form.

16. **Triage out of scope with pi**
    - Run when `CLAUDECODE` is `1` and `findings.md` holds at least one Ticket, Check first, or Drop as rare item. Record each skip as `skipped (<reason>)`, for example `skipped (no ticket, check first, or rare items)`.
    - Use the `consult-pi` skill on those items, all in one neutral brief: per item its ID, claim, location, the facts you looked up from sources pi cannot reach, and the candidate fix or `No fix proposed`. Quote the out of scope rules from Review Findings. Hold back your verdicts, likelihoods, and reasoning. Ask pi, per ID: the condition that causes it or why none can occur; its likelihood; the consequence and whether it recovers; whether the candidate fix is right or a better one exists, such as fixing it upstream; and its own verdict under the quoted rules.
    - When consult-pi reports no answer, or pi's answer misses an ID or a requested field, keep every verdict and record the skip with its reason, such as `skipped (incomplete response for S2)`. Exit 3 stops the run, as consult-pi says.
    - In place of consult-pi's chat report, open the cited lines for every pi claim that would change a verdict, likelihood, or fix, and re-sort the item. Your verdict is final. Then compare pi's view with each item's final state and add its pi line to `findings.md`: `pi: agrees.`, followed by the one verified fact pi found that changes how the item reads without changing its verdict, if there is one, or `pi disagrees: <the remaining difference>. Kept: <your evidence, path:line>.` An item whose verdict changed also carries `moved from <old verdict> after pi review` in its reason.
    - Done when every reviewed item carries its pi line, every moved item its move note, and `findings.md` holds the re-sorted buckets. Count for step 17: reviewed is every ID sent, moved is every changed verdict, disputed is every `pi disagrees` line; one item can count as both moved and disputed.

17. **Report**
    - Write the report to `report.md` in the run dir under a first line `HEAD: <git rev-parse HEAD>`, then print the same report. The bullets below define it.
    - It opens with one line per step: `ran` with a one-line result, or `skipped` with the gate that caused it. The smoke line names the screenshot dir so `/pr_screenshots` can find it. Steps 5, 6, and 8 share one pi code review line: `ran` with pi's finding count, or the skip from step 5's format. The pi triage line reads `ran (<N> reviewed: <X> moved, <Y> disputed)` or its skip.
    - State the suite result on its own line, from the latest run: step 13, or the step 15 re-run when a smoke fix landed.
    - After the step lines come the decision section, then the out of scope section, both rendered from `findings.md`. The decision section is headed `Needs your decision:` with its findings on the lines below, or reads `Needs your decision: none`. A non-empty decision list stops the run for an answer once the report is written and printed.
    - Render the out of scope section as Out Of Scope Report describes. Complete when every finding in the bucket appears under exactly one verdict with its own ID, the counts match, every Ticket and Check first item that describes a failure has a `Likelihood:` line, every item step 16 reviewed has its pi line, and every Check first item says what was checked and what only the user can answer.
    - The branch is finished when the suite passes and the decision list is empty. Say so.

## Out Of Scope Report

IDs run `S1`, `S2`, ... across the verdicts, so a reply cannot be confused with a decision answer such as `1a`. Print the counts line even when every count is zero, and only the headings that have items. When at least one item is marked Ticket or Check first, print the out of scope reply line with only the applicable options.

```
Out of scope: 2 to ticket, 1 to check, 3 dropped

Worth a ticket
  S1. Complete and cancel can clash. `Orders::Complete` takes no lock, so a cancelled order could end up completed.
      Likelihood: plausible (a user cancels while the courier app completes)
      Next: lock the order in both paths.
      pi disagrees: would only guard the cancel path. Kept: complete also writes status (orders/complete.rb:31).
  S2. The order list runs one query per order, so it slows down as orders grow.
      Likelihood: common (any account past a few hundred orders)
      Already tracked: #812
      pi: agrees.

Check first
  S3. Retry payment has no coupon field; the web has one.
      Likelihood: common (every retry)
      Checked: git history, the spec, and the tracker do not say why.
      Only you can say: is that difference on purpose?
      pi: agrees. The web field came in with the promo launch (web/checkout.tsx:88).

Dropped
- S4. `query` passed twice (naming only)
- S5. Hook returns JSX (precedent)
- S6. Spinner stays up if the permission check rejects (rare: rejects only when the native module is not registered; clears on the next foreground check; moved from Ticket after pi review)
      pi: agrees.

Reply "tickets" to open S1, "S3: <answer>" to settle a check, or list IDs to open, e.g. "S1 S4".
```

Open a ticket only on a reply:

- `tickets` opens every untracked item under Worth a ticket.
- A listed ID opens that item, a check or a drop included. For an already tracked item, return its reference.
- `<ID>: <answer>` re-sorts that item. When the answer settles it, print the whole out of scope section again with the same IDs; otherwise name the fact still missing.

When the tracker is unknown, ask which one to use and search it before opening anything.

## Ordering

`code-review` runs after `test-gap` so the review sees the final tests. The pi code review starts before the host's `code-review` so the two run concurrently on the same commit, and is collected after it so the findings merge and sort once, with one fix commit. `comment-refactor` runs after both reviews so it covers every comment the branch changes in one pass, including those from the review fixes. Lint runs last to catch anything the earlier steps wrote. `smoke-test` runs after the suite so a browser session is only spent on a green branch, and after lint so it drives the code that ships; a smoke fix re-runs lint and the suite once, so every result in the report comes from the commit that ships. The pi triage runs once, after the last possible commit, because pi's run fails when the repo changes under it, and it sees the out of scope items smoke-test adds.
