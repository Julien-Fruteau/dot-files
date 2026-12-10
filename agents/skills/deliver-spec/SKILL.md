---
name: deliver-spec
description: Take a validated spec all the way to an open PR, chaining Herdr sessions — implement with integrated review here, then /qa-chrome in a new session with the plan auto-approved, a clean-context /code-review high in another session when QA needed more than 2 fixes, triage and fixes back here, and /open-pr. Runs after /to-spec.
disable-model-invocation: true
argument-hint: "<spec path or ticket key>"
---

You are **session 1**: you implement, you orchestrate the other sessions, and you
make the calls a reviewer or the QA cannot make on their own. The other sessions
run in new Herdr tabs; you watch them through `herdr`, never by guessing.

The chain: **implement → QA → (review if QA fixed more than 2 things) → PR**.
Everything runs unattended; it stops only where a human is genuinely needed —
and Herdr already flags those panes to the user.

## Ground rules, for every session

- **Auto mode.** Sessions are started with `--permission-mode auto`.
- **Decide before asking.** Faced with a choice, spend up to ~5 minutes finding
  the most correct option given the project's agent docs, conventions and the
  effort it takes; decide, and record the reason where the PR will see it
  (`qa-log.md`). Ask the user only for what is theirs to decide: a need
  misunderstood, a spec gap, a product trade-off.
- **Waiting on the user is fine; stalling is not.** A login, an SMS code, a
  permission prompt: wait, with no time limit. A visual check: 10 minutes, then
  carry on (see below).
- **Nothing undone goes unexplained.** Every gap, finding or visual point left as
  is gets a reason in `qa-log.md`: `/open-pr` turns those into the "not fixed"
  justifications of the PR.

Paste the ground rules into every prompt you send to another session — it does
not see this skill.

## Setup

1. **Check Herdr**: `test "${HERDR_ENV:-}" = 1`, otherwise say so and stop — the
   chain needs it.
2. **Find the spec** (argument, or where the project agent docs say specs live)
   and its folder: `qa-log.md`, `code-review.md` and `deliver-log.md` live there.
3. **Resume** if `deliver-log.md` exists: re-read it, check the agents it lists
   with `herdr agent list`, carry on from the recorded step.
4. **Create the status folder** `S=${XDG_RUNTIME_DIR:-/tmp}/deliver-spec/<ticket>`
   (`mkdir -p`): each driven session writes its one-line status there. It stays
   outside every repository.
5. **Start `deliver-log.md`** (template at the end) and update it at each step.

Scripts (in this skill's `scripts/`):

- `spawn-session.sh <name> <tab-label> "$PWD" "<prompt>"`: new tab, Claude in
  auto mode, first prompt sent; prints the pane id. Names: `qa-<ticket>`,
  `review-<ticket>`, lowercase, at most 32 characters.
- `watch.sh turn <name> <status-file>`: returns when the session stops working,
  with its Herdr state and its status line. A turn can last an hour, longer than
  a foreground command is allowed: run it in the background (Bash
  `run_in_background`) and let its exit wake you up. Same for `watch.sh user`.
- `watch.sh user <name> <ms>`: after the session asked the user something,
  `answered` as soon as someone types in its pane, `timeout` otherwise.

## 1. Implement — here

`/implement` cannot be invoked as a skill: read
`~/.claude/plugins/cache/claude-plugins-official/mattpocock-skills/*/skills/engineering/implement/SKILL.md`
(the latest version) and follow it on the spec, with these additions:

- each touched repository is on the ticket's branch, created the way the project
  agent docs say, never on `main`;
- the code review it runs ends with its findings **fixed**, or left with a
  reason in the spec folder — not just listed;
- the test suites are re-run after the fixes, real counts read (scenarios,
  failures), not just the build status.

Then go on to QA **unless** the user spoke up during the implementation to stop
or redirect, or the implementation hit a question only the user can answer: then
report and wait.

## 2. QA — new session

Launch:

```
spawn-session.sh qa-<ticket> "QA <ticket>" "$PWD" "/qa-chrome <spec> — driven mode, status file: $S/qa.status. <ground rules>"
```

`qa-chrome`'s driven mode approves its own plan, starts the QA Chrome if needed,
skips its own review phase, and writes one status line per pause. Watch it with
`watch.sh turn qa-<ticket> $S/qa.status` and act on what it reports:

| Status | What you do |
|---|---|
| Herdr `blocked` | A permission or question UI: the user handles it. `watch.sh user … 0`, then watch again. |
| `waiting-login`, `waiting-user` | Login, SMS code, choice of accounts: `watch.sh user … 0`, then watch again. |
| `waiting-visual` | `watch.sh user qa-<ticket> 600000`. On `timeout`, prompt the session: "No answer from the user in 10 minutes: mark these visual points *not validated — no answer*, with what you measured, and carry on." |
| `waiting-backend-restart` | The user restarts the back end: `watch.sh user … 0`. |
| `spec-question` | A spec gap: bring it to the user here, relay the answer to the session. |
| `done fixes=<N>` | QA finished. Read `qa-log.md` to confirm, go to step 3. |
| idle, no status | Read its last output (`herdr agent read qa-<ticket> --source recent-unwrapped --lines 80`), then decide: answer it yourself if the ground rules allow, otherwise ask it to write its status. |

## 3. Review — new session, if QA made more than 2 fixes

Count the fixes from `qa-log.md` (findings log rows with a commit), not from the
status line alone. **2 or fewer: skip to step 4.** Above that, the QA changed
enough code to warrant a fresh look:

1. **Launch** `review-<ticket>` with: the repositories, each one's base, and the
   instruction to run `/code-review high <base>` in each, then write every
   finding — file, line, severity, failure scenario — to `<spec folder>/code-review.md`,
   then `done` in `$S/review.status`. Nothing about the QA's conclusions: a
   clean context is the point. Watch it as above.
2. **Triage here.** For each finding: fix, or won't fix / defer with a reason
   that holds against this project's context and the cost. Record each decision
   in the "Review decisions" table of `qa-log.md` — the review session and
   `/open-pr` both read it. Fix, one commit per fix or coherent group; re-run the
   tests and the QA screens the fixes touch (ask the QA session if it is still
   alive, otherwise check them yourself through the Chrome MCP).
3. **Have the fixes validated** by the review session: prompt it with the commit
   range of the fixes and a pointer to the decisions table; it signs off or
   raises what does not hold, appended to `code-review.md`. Two rounds at most;
   after that, decide the remaining points yourself and record why.

## 4. PR — here

Read `~/.claude/skills/open-pr/SKILL.md` and follow it on the spec: it publishes
without asking. Then close the tabs you opened (`herdr tab close`), record the
PR URLs in `deliver-log.md`, and report in a few lines: PR links, number of
fixes, what was left and why.

## deliver-log.md

```markdown
# Delivery — <ticket>

Spec: <path>   Status folder: <$S>

| Step | State | Session (agent / pane) | Note |
|---|---|---|---|
| 1 implement | ⬜ / 🔄 / ✅ | session 1 | <commits, tests> |
| 2 QA | | qa-<ticket> / <pane> | <fixes=N> |
| 3 review | skipped / … | review-<ticket> / <pane> | <findings, rounds> |
| 4 PR | | session 1 | <URLs> |
```
