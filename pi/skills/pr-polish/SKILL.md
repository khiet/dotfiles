---
name: pr-polish
description: Tighten a live PR description sentence by sentence for a reviewer who hasn't seen the code, then patch only the approved sentences.
disable-model-invocation: true
---

Edit a PR's live description so every sentence reads clearly to a reviewer who hasn't seen the code. The argument is a PR URL or number; without one, use the current branch's PR. A URL reaches any repo from any directory; a bare number resolves only inside the PR's repo. Resolve the PR's URL once and use it for every later `gh` call.

Plain ASCII punctuation throughout. Every value you write is synthetic: a rewrite never carries PHI (a patient name, date of birth, member ID), and PHI already in the body is itself a change to propose, replacing it with a synthetic value.

## 1. Read the body

```sh
gh pr view <pr> --json url,title,body,files
```

Read the body in full. Check a claim against the diff (`gh pr diff <pr>`) when a rewrite leans on it or the claim looks wrong.

Done when you can say what each sentence claims.

## 2. Propose changes

Go sentence by sentence through the rules below. Check each line of a pseudocode block against them too, but propose any fix to the block as one change whose `old` is the whole block, so repeated lines still patch; a block quoting real code, output, or evidence stays verbatim under rule 12. Every rule applies to every sentence; a sentence that already passes them all stays out of the proposal.

1. **So what.** A fact with no consequence gets the link that makes it matter: "copies keep the claim id" becomes "copies keep the claim id, and the account groups by claim id, so their lines were counted as separate services".
2. **Back-references.** Replace "as before", "the same way", "as above" with the rule they point to.
3. **One term per thing.** Use the codebase's term (line vs row, encounter vs visit) and the same one throughout the body, prose and pseudocode alike. One verb per action too: "move" and "move back" for the same step read as two steps.
4. **Jargon defined at first use**: segment codes (REF*6R), field names, code constants (POSTED_IN_EHR), internal notation like `|1`. Drop the notation when plain words do the job.
5. **Say what the system records.** Replace a metaphor for bookkeeping ("goes back to the insurers", "clears it") with the change to the data: "records the difference as insurer payments", "lowers the patient's balance".
6. **Old behavior names what it couldn't do.** A "Before this" sentence states the old rule's conditions and the case it left stuck: "only when the EHR named a secondary, so a visit with no secondary kept its whole patient balance".
7. **Edge cases end on the consequence.** Every edge case and risk ends with what goes wrong for the user or the money (merges into one service, under-charges), after the condition that triggers it.
8. **Keep every limit.** A rewrite carries over each cap and leftover of the old sentence ("at most", "up to", "anything left stays on the patient"); dropping one overstates the change.
9. **Show amount changes as a worked example.** When the change moves amounts between buckets and the body has no example, propose a small table of synthetic values: one row for the source of truth, one for before, one for after with the deltas. Pick the case the PR exists to fix, not a partial one. Propose it as a change to the sentence it follows: `old` is that sentence, `new` is the sentence plus the table.
10. **Cut what a reviewer gets elsewhere**: where code lives (the file list shows it), future tickets that will reuse it, restatements of the diff.
11. **Keep answers to likely reviewer questions**: whether it holds for every organization or EHR, what is in scope beyond the ticket.
12. **Evidence, test output, and numbers stay verbatim** unless you can show they are wrong, from the diff, a rerun, or another source you name.

Show each change as:

```text
<n>. old: <exact sentence from the body>
   new: <rewrite>
   why: <what a reviewer would misread or miss in the old sentence>
   [inferred: <the fact you added that the body didn't state>]
```

The `inferred` line appears whenever the rewrite states something the body didn't, such as a consequence you traced through the diff, so the user can check it.

Done when every sentence has passed all twelve rules or appears in the list. With no changes, report that and stop. Otherwise stop until the user names the approved changes, as given or edited.

## 3. Patch the approved sentences

Re-fetch the body right before patching into two files: `before.md`, which stays untouched, and `expected.md`, which you edit. Use `--template`, since `--jq` appends a newline the body doesn't have:

```sh
gh pr view <url> --json body --template '{{.body}}' > <scratch>/before.md
cp <scratch>/before.md <scratch>/expected.md
```

If `before.md` differs from the body you reviewed, show what changed, redo step 2 for every proposal the change touches, and wait for approval again.

Locate every approved `old` sentence in `before.md` before editing anything. Each must occur exactly once and no two may overlap; otherwise stop and show which ones fail. Then replace them in `expected.md` from the last position to the first, so earlier offsets stay valid. Keep the line endings as fetched (bodies edited on github.com often use CRLF).

```sh
gh pr edit <url> --body-file <scratch>/expected.md
```

## 4. Read it back

```sh
gh pr view <url> --json body --template '{{.body}}' > <scratch>/after.md
cmp <scratch>/expected.md <scratch>/after.md
```

Done when `cmp` reports no difference. Report the PR URL and the number of sentences changed.
