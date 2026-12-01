# BiteRadius: Post-Rebuild Handoff

Date: November 30, 2026. Branch: `rebuild`.

## 1. Current state

- `rebuild` was created from `main` at `a3cf18d` and pushed to GitHub.
- Commit `e101bfe` holds all the fixes in section 3. This file was written after that commit.
- A whole-repo audit found 18 issues. **8 are fixed and 10 are open.**
- Nothing from this branch has been merged or deployed.

> **Warning:** merging into `main` starts a deploy to AWS (`.github/workflows/deploy.yml`).
> Do not merge until the blockers in section 5 are settled.

Where this file disagrees with the older handoffs in this folder, check the code. They predate this work: for example,
they refer to `site/js/app.js` (now split) and three Overpass servers (now two). For how the code is laid out,
read `CLAUDE.md`.

## 2. How the audit was done

The audit followed `.claude/skills/ponytail-audit/SKILL.md` and assumed a class project with up to a few hundred
visitors on one or two AWS tasks. Issue numbers below are the audit's numbers.

Not audited: `styles.css`, `package-lock.json` (no vulnerability scan), images, `handoffs/`, `docs/`, the AI skill
files and GitHub issues. Docker and AWS were not run.

## 3. Fixed

| # | Issue | Fix |
|---|---|---|
| 1 | A location row that broke a rule was silently skipped by the database build | `INSERT` replaces `INSERT OR IGNORE` for locations, in `biteradius.sql` and in the "Copy SQL" output. The build now fails on bad or duplicate rows |
| 3 | The 50-spot limit per user could be bypassed by dropping the cookie | At most 500 shared spots in total (`MAX_PUBLIC_SPOTS` in `server.js`). Private saves still work. Limits the damage only, see section 5 |
| 5 | No automated tests | `server/test/api.test.js`, run with `npm test` in `server/` |
| 6 | The pull request check never started the app | `ci.yml` runs the tests, starts the container and requests `/healthz` |
| 7 | A deploy showed success before the rollout finished | `deploy.yml` waits until `/api/config` reports the new version on 24 checks in a row, 10 seconds apart |
| 10 | Pin positions could be sent to a mail.ru Overpass server | Server removed |
| 11 | `CLAUDE.md` said the AWS files were not in the repo | Corrected, with the tests and new scripts described |
| 12 | One 1,651-line browser script | `app.js` split into `util.js`, `map.js`, `lookup.js`, `my-spots.js`, `results.js`, `team-spots.js` and `main.js`. `main.js` must load last |

Notes for anyone adding data: SQL copied before this change still says `INSERT OR IGNORE`; remove `OR IGNORE` when
pasting it.

## 4. What has been verified

| Check | Result |
|---|---|
| `npm test` (5 tests, Node 26) | Pass |
| Database build with a bad cuisine, point or price, or a duplicate row | Fails as intended |
| Headless Chrome: load, drop pin, save and remove a spot, favourites, "Surprise me", shared link | Worked, no page errors. Map tiles, address lookup and Overpass were blocked |
| Deploy wait script with stand-ins for `aws` and `curl` | Passes on success; fails on rollback or missing URL |
| `ci.yml` and `deploy.yml` on GitHub | **Not run** |
| Tests on Node 22 (the version CI uses) | **Not run** |
| `docker build`, container start, anything on AWS | **Not run** |

## 5. To do before a full release to users

### Blockers

1. **Saved spots are lost on AWS (audit issue 2).** The default store is a SQLite file inside the container
   (`USER_DB_PATH` in the `Dockerfile`), and the deploy never sets `USER_STORE`. Every deploy erases saved spots, and
   two running tasks show different ones. Choose one:
   - Turn saving off on AWS. This needs new code; there is no setting for it yet.
   - Finish DynamoDB: add the AWS SDK packages to `server/package.json`, create the table, add a task role and pass
     the settings to the container. The adapter in `user-store.js` is untested. The draft plan is in section 6 of
     `BiteRadius_UserLocations_Handoff.md`.
2. **Run the pull request check.** Open a pull request from `rebuild` to `main` and get it green. This is the first
   real run of the container check and of the tests on Node 22.
3. **Test one full deploy on AWS**, including the new wait step and a rollback. Whether the AWS resources and GitHub
   secrets are already set up was not checked; see "Deploy to AWS" in `README.md`.
4. **Check the settings survive a deploy (audit issue 4).** The deploy sends only the new image. The README warns that
   settings may then be lost. If `TRUST_PROXY` is lost, all visitors share one rate limit. If so, send the full
   settings with every update (`deploy.yml`, `deploy.sh`, `rollback.sh`).
5. **Replace the test data.** All 6 spots in `biteradius.sql` are fictional, and the dish photos are placeholders.

### Strongly recommended

6. **Decide how shared spots are moderated.** Someone can still fill all 500 places and block new shared spots until
   the junk is hidden by hand (`hidden` column). Options: approve spots before they appear, or make private the default.
7. **Label manual deploys correctly (audit issue 8).** `deploy/push-image.sh` tags uncommitted code with the last
   commit ID. Stop the script if `git status --porcelain` shows changes.
8. **Handle Overpass timeouts (audit issue 9).** In `queryOverpass` (`lookup.js`), a reply with a `remark` field and no
   results is treated and cached as "no business here". Try the next server instead. Not reproduced live.
9. **Test in real browsers and on a phone** with the live map tiles, address lookup, Overpass and "Use my location".
10. **Check public map service limits and privacy wording.** Pin positions go to Nominatim and Overpass, both public
    services. Nominatim allows about 1 request per second, which more users could exceed. These points come from
    the earlier handoffs and were not part of the audit.

Also set `ALERT_EMAIL` in `deploy/config.env` (still a placeholder) before running `deploy/04-setup-budget.sh`.

## 6. Open, can wait until after release

| # | Issue | Suggested fix |
|---|---|---|
| 13 | Editing `biteradius.sql` has no effect locally until the `.db` file is rebuilt | Also rebuild at start-up when the SQL file is newer |
| 14 | Spot details are built four ways (`userSpotCard`, `resultCard`, `spotPopup`, `spotCard`) | Share small functions for the dish and visit lines |
| 15 | `migrateLegacyMarks` (`my-spots.js`) only serves data from an older version | Delete once confirmed nobody has such data |
| 16 | `start-docker.sh` and `start-docker.bat` mainly wrap one command | Delete them and their README mention |
| 17 | Three database indexes in `biteradius.sql` are unused | Delete them |
| 18 | `distanceM` is written twice (`server.js`, `util.js`) | Move it into `boundary.js`, which both use |

## 7. Known limits of the new work

- The deploy wait adds several minutes to each deploy. Redeploying the version that is already live passes without
  proving anything new.
- The 500-spot cap counts only spots that are not hidden. Two saves at the same moment could pass it slightly on
  DynamoDB.
