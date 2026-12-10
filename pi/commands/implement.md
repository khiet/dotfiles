---
description: Implement a GitHub or Linear issue, wrap up the branch, and open a draft PR
argument-hint: "<issue-ref> [instructions]"
---

Arguments: `$ARGUMENTS`

The first word is the issue reference to implement. Anything after it is additional instructions.

## Issue reference

The shape of the reference picks the tracker:

- A bare number, `#N`, or a github.com issue URL is a GitHub issue in the current repository. Read it with `gh issue view --comments`.
- A Linear key in either case, such as `ABC-123` or `abc-123`, or a linear.app URL is a Linear issue. Read it with the Linear tools, and fetch its comments and embedded images as well, since reading the issue alone returns neither.

The spec is the issue body as its comments amend it, narrowed by the additional instructions. Where a later comment contradicts the body, the comment wins; where the additional instructions contradict either, the instructions win.

Put the reference in every commit message footer (`Closes #N` for GitHub, `Fixes ABC-123` for Linear) so wrap-up, code review, and the PR description can find the spec.

## Run files

The run dir is `$(git rev-parse --git-dir)/agent-run/`. It holds `spec.md`, which step 1 writes, and `report.md`, which `/wrap_up` writes. Each step that names a run file reads it, since the conversation may hold only a summary of what the file records. An empty file counts as missing.

## Steps

1. Read the issue, then check out its branch before changing any working-tree file. The branch checked out now, worktree or not, is a candidate to replace.
   - Before reading any project code, write the spec to `spec.md` in the run dir from the issue and the additional instructions, replacing any earlier one. It holds only these four parts: the issue body, every comment, a description of each embedded image that bears on scope, and the additional instructions verbatim under a heading saying they override the issue. Write `none` for each part you checked and found empty.
   - Name the branch: Linear's `gitBranchName` verbatim for a Linear issue; `<type>/<issue-number>-<short-slug>` for a GitHub issue, with `<type>` the Conventional Commits type the work fits.
   - Stop if `git status --short` shows a dirty tree. Run `git fetch origin`; `origin/main` is the base.
   - Act on the first case that matches:
     - **The named branch exists** locally or on `origin`: ask whether to continue on it or reset it to `origin/main`, then check it out.
     - **On `main`**: `git switch -c <name> origin/main --no-track`.
     - **No commits ahead of `origin/main`** (a fresh worktree branch): `git branch -m <name>` and `git reset --hard origin/main`, so the worktree keeps its checkout.
     - **Commits ahead of `origin/main`**: stop and ask; the branch holds unrelated work.
   - For a GitHub issue, link the branch with `gh issue develop <issue-number> --name <name> --base main`, unless `gh issue develop --list <issue-number>` already shows it. This creates the link only; the local branch is already checked out.
   - Done when `spec.md` holds all four parts, `git branch --show-current` prints the named branch, and its base is `origin/main`.
2. Read `spec.md` and pick the seams to test at from it. Use /tdd at those seams.
3. Typecheck and run the touched test file after each change. Implementation is complete when every acceptance criterion in `spec.md` has a passing test and the full suite is green. A removal is the exception: the compiler enforces it, so test what the removal changed in surviving behavior instead, and keep an absence assertion only for a contract the product still requires.
4. Commit to the branch.
5. Run `/wrap_up --run-spec <issue-ref>`, so the reviewers read the spec you implemented. It sorts review findings itself and writes its report to `report.md` in the run dir; copy its "needs your decision" and "out of scope" lists, its step lines, and its suite result from that file into your final report unchanged.
6. Gate on `report.md`. It is current when it is not empty, holds its `HEAD:` line, suite result, and decision section, and every commit in `git log <its recorded HEAD>..HEAD` resolves one of its decisions. When it is not current, run step 5 again once; a report still missing after that is an unmet gate, with wrap-up's stop reason. The exception is a wrap-up that stopped because the repo changed during a pi run: print its stderr and stop, since a rerun would review a HEAD nobody has inspected. If the "needs your decision" list is empty and wrap-up reports the tests passing, open the PR. An "out of scope" list alone still opens the PR. Otherwise stop and name every unmet gate, asking for choices only when the list has items. After the reply, open the PR once the decisions are resolved and the latest suite passes.
   - Run `git fetch origin`, then write the PR body with the `pr` skill, from the diff against `origin/main` and the issue, and save it to a temp file. GitHub diffs against `origin/main`, so a stale local `main` would misdescribe the PR.
   - Push the branch.
   - If `gh pr view` finds no PR, run `gh pr create --draft --title "<Conventional Commits title summarizing the branch>" --base main --body-file <file>`. If a PR exists, print the body and confirm before running `gh pr edit --body-file`, so manual edits survive.
   - Run `/pr_screenshots`. Any skip, such as `Skipped: no UI changes`, is a normal outcome, and a failure does not stop this step; put its outcome in the final report.

## Final report

End with this layout when the run finishes, stops early, or waits for an answer after step 1. Keep every label, in this order. Fill an empty section with `none`, and one the run never reached with `not checked`, unless the template names another value. Print it as plain Markdown; the code fence below only delimits the template.

- **Markers:** on each marked line, print the marker and result from its first matching row. Prefix wrap-up's headings in place and keep everything below them verbatim.

  | Line | When | Marker | Result |
  |---|---|---|---|
  | PR status | A push, `gh pr create`, or `gh pr edit` failed | ❌ | `code ready, <which> failed: <reason>` |
  | | An existing PR waits for the user to confirm its body | ✋ | `pushed, confirm the new body` |
  | | This run created the PR | ✅ | `draft opened` |
  | | This run pushed to an existing PR | ✅ | `pushed, body updated` or `pushed, body unchanged` |
  | | Step 6 did not start publishing | ❌ | `not opened: <every reason>` |
  | Needs your decision | Wrap-up did not report it | ➖ | `not checked` |
  | | It has items | ✋ | `<count> required` |
  | | It is empty | ✅ | `none` |
  | Out of scope | Wrap-up did not report it | ➖ | `not checked` |
  | | It has a Check first item, or a Worth a ticket item not already tracked | 👀 | wrap-up's counts |
  | | It has only dropped or already tracked items, or no items | ✅ | wrap-up's counts |

- **Issue:** `#<number>` for GitHub or the uppercase key (`ABC-123`) for Linear, however the issue was supplied.
- **Summary:** the three bullets, each one short paragraph without nested bullets. Compress the chronology and keep every material caveat, such as a check run without permission.
- **Wrap-up steps:** only wrap-up's per-step lines. Its suite result goes in `Verification`, and `PR status` stands in for its branch-finished statement.

```
<marker> PR status: <result>[ | <PR URL, when known>] | Issue: <issue>

- What changed: <the change, user-visible first>
- Why: <the problem it solves>
- Verification: <latest suite result; other checks, and what still needs a human>

<marker> Needs your decision: <result>
<wrap-up's decision list, if any>

<marker> Out of scope: <result>
<the rest of wrap-up's out of scope section, if any>

Wrap-up steps:
<wrap-up's per-step lines unchanged>

PR screenshots: <outcome, or "not run" and why>
Cleanup notes: <leftover branches, worktrees, or files, or none>
```

When the decision list is non-empty, close with `Reply with your choices, e.g. "1a 2a".` and what happens after the reply. An out of scope reply is optional and can go in the same message.
