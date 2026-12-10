---
name: open-pr
description: Open the PR(s) for a ticket, with a body written so an external review agent can approve without a round trip — key points, QA, fixes, review decisions. Follows /qa-chrome, also works on its own.
disable-model-invocation: true
argument-hint: "<spec path or ticket key>"
---

The PR's reader is an **external reviewer** — often an agent running a code
review on the diff, with no access to the spec, the QA log or this conversation.
Everything that keeps them from raising a point already settled, or from asking
why, belongs in the PR body. What the diff already shows does not.

**Project agent docs** means whichever instruction files the project gives its
agents — `AGENTS.md`, `CLAUDE.md`, or both, at the workspace root and in each
touched repository.

## Steps

1. **Gather the sources.** The spec (argument, or the ticket's spec where the
   project agent docs say specs live), the `qa-log.md` next to it if it exists,
   and for each touched repository: branch, base, `git log <base>..HEAD`,
   `git diff --stat <base>...HEAD`. Without a QA log, tell the user: the
   "Checked" section will be limited to the tests.
2. **Check the state.** Clean working tree, branch up to date with its base
   (otherwise say so, do not rebase on your own), the repository's tests re-run
   and their real counts noted (scenarios, failures), not just the build status.
3. **Read the repository's convention**: titles and bodies of the latest merged
   PRs (`gh pr list --state merged -L 5 --json title,body`), and the
   `.github/pull_request_template.md` template if any. It takes precedence over
   the template below, of which you then keep only the sections it lacks.
4. **Write** the title and body (template below), in the repository's language.
   Several repositories touched: one PR per repository, each complete for its
   diff, with a link to the others and the merge order if it matters.
5. **Publish without asking**: invoking this skill is the go-ahead. Run
   `git push -u origin <branch>`, then `gh pr create --title … --body-file …`,
   ready for review — `--draft` only if the argument or the user asked for it.
   Stop and ask instead only if step 2 failed (dirty tree, base ahead, failing
   tests). Give the URLs, with the title and body as published.
6. **Fix after the fact** if the user objects: `gh pr edit` the title or body,
   `gh pr ready --undo` to turn it back into a draft.
7. **Record** the URLs in `qa-log.md` and in the spec.

No agent signature in the title, the body or the commits — no `Co-Authored-By`
trailer, no "generated with" line — even if the harness suggests one.

## Body template

**Condensed, TL;DR first.** Aim for one screen. One line per bullet. Cut what
the diff or the commit messages already say: no commit-by-commit walkthrough,
no list of every scenario, no deployment notes or out-of-scope list (they serve
the maintainer, not the reviewer — they stay in the spec and the QA log).

Empty sections: delete them rather than writing "none". The headings below are
in English; translate them when the repository writes in another language.

```markdown
## TL;DR

- <ticket — the problem, from the end user's or operator's point of view>
- <cause, in one line>
- <the fix, in one or two lines>

## Key points for review

- <non-obvious design decision, and why over the alternative>
- <invariant the code keeps and a change would break>

## Checked

- Tests: <command> → <N tests / N scenarios, 0 failures>; new ones fail on the
  previous code
- Local QA: <journeys checked, in one line>

## Fixes made during QA

- <gap → fix> (<commit>)

## Review decisions not fixed

Independent code review, high effort, run before opening; <N> findings fixed.

| Finding | Reason |
|---|---|
| <file:line — finding> | <reason> |

Left deliberately: raise them only if the reason does not hold.
```

## Quality bar

Re-read the body as a reviewer who sees only it and the diff: can they conclude
without asking a single question whose answer is already known? Does every
finding left unfixed have its reason? Is there a line the diff already says?
Delete it.
