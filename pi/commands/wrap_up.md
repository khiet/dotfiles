---
description: Close out a branch after implementation
argument-hint: "[issue-ref] [scope instructions]"
---

# Wrap Up

Run the post-implementation pass over the current branch, then lint the whole branch once at the end with auto-fix.

Arguments, if provided: `$ARGUMENTS`

The first word is the issue reference. Anything after it is scope instructions: what the implementer was told beyond the issue.

## Review Findings

A finding is one reported problem with a location in the diff and the claim made about it. Treat each item the review reports as one finding however the review groups them (by axis, file, or severity). Sort every finding into one of three buckets. Steps 9, 15, and 16 consume them.

- **Fix now:** a defect in code the current branch touched, where the correct fix is unambiguous and small enough to review in one commit.
- **Needs your decision:** the fix requires a product, API, or architecture choice, or it contradicts the plan the branch is implementing. Present it as a numbered question with lettered options carrying a one-clause trade-off each, two to four options including "leave as is" when viable, exactly one marked `(Recommended)`.
- **Out of scope:** a pre-existing issue, or a fix that would grow the branch beyond its plan. Use one numbered item per finding, then offer to open tickets for any of them.

## Process

Do not push. Decide each gate from the diff and report every skip with its gate.

1. **Resolve the branch**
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
   - The issue is the reference above when given, otherwise the reference in the branch's commit footers. Read it from its tracker, comments included, and write its contents to a temp file, the spec file.
   - Append any scope instructions to the spec file under a heading that says they override the issue where the two conflict. Without this the reviewers report work the instructions excluded as missing.
   - Record `no spec` when there is none. The review still runs and reports the missing spec itself.

5. **Evaluate the pi code review gate**
   - Run when `CLAUDECODE` is `1` in the shell.
   - Record the decision and reason. Every pi code review skip is recorded as `skipped (pi code review: <reason>)`, for example `skipped (pi code review: host is not Claude Code)`.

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
   - Sort every finding through Review Findings. Apply only the "fix now" findings and commit them on their own with a `fix:` or `refactor:` subject. Hold the other two buckets for step 16.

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
    - Sort its `Failed` findings through Review Findings. Apply only the "fix now" findings, commit them on their own with a `fix:` subject, then re-run step 12's linter and step 13's suite once. Hold the other two buckets for step 16.

16. **Report**
    - Print one line per step: `ran` with a one-line result, or `skipped` with the gate that caused it. The smoke line names the screenshot dir so `/pr_screenshots` can find it. Steps 5, 6, and 8 share one pi code review line: `ran` with pi's finding count, or the skip from step 5's format.
    - State the suite result on its own line, from the latest run: step 13, or the step 15 re-run when a smoke fix landed.
    - After the step lines, two sections on their own, each headed `Needs your decision:` or `Out of scope:`. An empty section reads `Needs your decision: none` on one line; otherwise its findings follow on the lines below. A non-empty decision list stops the run for an answer.
    - The branch is finished when the suite passes and the decision list is empty. Say so.

## Ordering

`code-review` runs after `test-gap` so the review sees the final tests. The pi code review starts before the host's `code-review` so the two run concurrently on the same commit, and is collected after it so the findings merge and sort once, with one fix commit. `comment-refactor` runs after both reviews so it covers every comment the branch changes in one pass, including those from the review fixes. Lint runs last to catch anything the earlier steps wrote. `smoke-test` runs after the suite so a browser session is only spent on a green branch, and after lint so it drives the code that ships; a smoke fix re-runs lint and the suite once, so every result in the report comes from the commit that ships.
