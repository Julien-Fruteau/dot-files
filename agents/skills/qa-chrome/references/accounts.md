# Test accounts from `pass`

The user keeps local and qualification test accounts in `pass`. You never read a
password: `scripts/fill-secret.mjs` reads the entry in its own process and types
it into the focused field of the QA Chrome. Your context only ever holds the
entry's path.

## Where the paths are recorded

A **project accounts file** lists the `pass` paths this QA may use — never a
password, a login is fine. It lives with the project's agent docs, not in this
skill: account names are the project's information. Look for it where the project
agent docs point (e.g. `qa-accounts.md` / `qa-comptes.md` next to them).

| Environment | Role / profile | `pass` path | Login page |
|---|---|---|---|
| local | admin | `<path>` | `<url>` |

**First time** (no file, or no row for the environment and role the plan needs):
list the candidate entries with `pass ls <relevant folder>` — paths only — and
ask the user which ones this QA may use, and for which role. Write the file with
their answer and link it from the project agent docs. An account the user has not
approved is never used.

## Logging in

1. Navigate to the login page; `take_snapshot` to find the fields.
2. `click` the login field, then
   `node <skill>/scripts/fill-secret.mjs <pass-path> --login --target <url-substring>`.
3. `click` the password field, then
   `node <skill>/scripts/fill-secret.mjs <pass-path> --target <url-substring>`.
4. Submit with `click` or `press_key Enter`, then check you are logged in.

`--target` picks the tab whose URL contains the substring; without it the script
takes the first page of the browser, which may not be the one you are driving.
The script prints only the number of characters typed. Never run `pass show`
yourself, never pass a password through `fill`, `type_text` or `evaluate_script`,
never write one to a file.

A second factor (SMS code, real SSO, production identity) is an
`external` step: the user does it, you wait.
