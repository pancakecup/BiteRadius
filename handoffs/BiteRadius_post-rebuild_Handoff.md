# BiteRadius: Post-Rebuild Handoff

Date: November 30, 2026. Branch: `rebuild`.

## 1. Current state

- `rebuild` was created from `main` at `a3cf18d` and pushed to GitHub.
- Commit `e101bfe` holds all the fixes in section 3. This file was written after that commit.
- A whole-repo audit found 18 issues. **8 are fixed, 2 more (2 and 4) are written but not run on AWS, and 8 are open.**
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

1. **Set up DynamoDB on AWS (audit issue 2).** The code is written: SDK packages, `deploy/05-setup-dynamodb.sh`
   (table and task role), and the settings passed to the container. **Before merging**, run
   `deploy/02-setup-iam.sh` and `deploy/05-setup-dynamodb.sh`. After the first deploy, save a spot, deploy again and
   check it is still there. The deploy wait does not test saving. The adapter has only been tested with a stand-in
   client, and the shell scripts only for syntax.
2. **Run the pull request check.** Open a pull request from `rebuild` to `main` and get it green. This is the first
   real run of the container check and of the tests on Node 22.
3. **Test one full deploy on AWS**, including the new wait step and a rollback. Whether the AWS resources and GitHub
   secrets are already set up was not checked; see "Deploy to AWS" in `README.md`.
4. **Check the settings on AWS (audit issue 4).** Every deploy, rollback and `set-config.sh` now sends the image,
   all settings and the task role. Confirm with `deploy/status.sh` after a deploy. Two side effects: live
   `set-config.sh` changes last only until the next deploy, and images built before this change cannot be rolled back to.
5. ~~**Replace the test data.**~~ Done on December 1, 2026: the 6 fictional spots and the placeholder dish photos
   were removed. Real dish photos are still to add.
6. **Approve shared spots.** Written, not yet tried on AWS: a shared spot is visible only to its owner until a team
   member approves it (see "Approving shared spots" in `README.md`). At most 100 can wait. A flood can still fill the
   queue and block new sharing until someone deletes the junk. Fill in the names; both need AWS console access:
   - Moderator: _to be named_
   - Backup: _to be named_

### Strongly recommended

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
- The 500-spot cap in section 3 (issue 3) was replaced by a cap of 100 spots waiting for approval. Two saves at the
  same moment could pass it slightly on DynamoDB.
