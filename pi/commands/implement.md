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

## Steps

1. Read the issue, then check out its branch before changing any file. The branch checked out now, worktree or not, is a candidate to replace.
   - Name the branch: Linear's `gitBranchName` verbatim for a Linear issue; `<type>/<issue-number>-<short-slug>` for a GitHub issue, with `<type>` the Conventional Commits type the work fits.
   - Stop if `git status --short` shows a dirty tree. Run `git fetch origin`; `origin/main` is the base.
   - Act on the first case that matches:
     - **The named branch exists** locally or on `origin`: ask whether to continue on it or reset it to `origin/main`, then check it out.
     - **On `main`**: `git switch -c <name> origin/main --no-track`.
     - **No commits ahead of `origin/main`** (a fresh worktree branch): `git branch -m <name>` and `git reset --hard origin/main`, so the worktree keeps its checkout.
     - **Commits ahead of `origin/main`**: stop and ask; the branch holds unrelated work.
   - For a GitHub issue, link the branch with `gh issue develop <issue-number> --name <name> --base main`, unless `gh issue develop --list <issue-number>` already shows it. This creates the link only; the local branch is already checked out.
   - Done when `git branch --show-current` prints the named branch and its base is `origin/main`.
2. Pick the seams to test at from the issue. Use /tdd at those seams.
3. Typecheck and run the touched test file after each change. Implementation is complete when every acceptance criterion in the issue has a passing test and the full suite is green. A removal is the exception: the compiler enforces it, so test what the removal changed in surviving behavior instead, and keep an absence assertion only for a contract the product still requires.
4. Commit to the branch.
5. Run `/wrap_up <issue-ref> <additional instructions>`, so the reviewers judge the branch against the scope you implemented. It sorts review findings itself; carry its "needs your decision" and "out of scope" lists into your final report unchanged.
6. If the "needs your decision" list is empty and wrap-up reports the tests passing, open the PR. An "out of scope" list alone still opens the PR. Otherwise stop and present the "needs your decision" list.
   - Run `git fetch origin`, then write the PR body with the `pr` skill, from the diff against `origin/main` and the issue, and save it to a temp file. GitHub diffs against `origin/main`, so a stale local `main` would misdescribe the PR.
   - Push the branch.
   - If `gh pr view` finds no PR, run `gh pr create --draft --title "<Conventional Commits title summarizing the branch>" --base main --body-file <file>`. If a PR exists, print the body and confirm before running `gh pr edit --body-file`, so manual edits survive.
   - Run `/pr_screenshots`. Any skip, such as `Skipped: no UI changes`, is a normal outcome, and a failure does not stop this step; put its outcome in the final report.
   - Run `open <PR-URL>`.

## Final report

End with this layout, whether step 6 opened the PR or stopped. Keep every label, in this order, filling an empty section with `none`. Print it as plain Markdown; the code fence below only delimits the template.

- **Issue:** `#<number>` for GitHub or the uppercase key (`ABC-123`) for Linear, however the issue was supplied.
- **Summary:** the three bullets, each one short paragraph without nested bullets. Compress the chronology and keep every material caveat, such as a check run without permission.
- **Wrap-up steps:** only wrap-up's per-step lines. Its suite result goes in `Verification`, and `PR status` stands in for its branch-finished statement.

```
PR status: <issue> | <draft PR URL, or "not opened" and the reason>

- What changed: <the change, user-visible first>
- Why: <the problem it solves>
- Verification: <latest suite result; other checks, and what still needs a human>

Needs your decision: <none, or wrap-up's list unchanged on the lines below>

<wrap-up's complete out of scope section, unchanged even when every count is zero>

Wrap-up steps:
<wrap-up's per-step lines unchanged>

PR screenshots: <outcome, or "not run" and why>
Cleanup notes: <leftover branches, worktrees, or files, or none>
```

When the decision list is non-empty, close with `Reply with your choices, e.g. "1a 2a".` and what happens after the reply. Only these choices unblock the PR; an out of scope reply is optional and can go in the same message.
