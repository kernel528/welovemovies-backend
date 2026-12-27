# We Love Movies

## Monthly Render DB Refresh Runbook
Last updated: 2026-12-27 (UTC)

### Scope
This runbook covers the monthly production refresh when Render free-tier Postgres is recreated, then migrations/seeds are reapplied, and both services are redeployed.

## Monthly Development And Production Refresh Plan

1. **Preflight both environments.** Confirm the target database, current
   branch and commit, credential access, and expected table counts with
   read-only MCP or SQL inspection. Record the baseline without exposing
   connection strings or secrets.
2. **Refresh development first.** Obtain approval for the destructive refresh,
   run `npm run refresh:dev`, then validate migrations, seeds, expected table
   counts, and local tests before any production action.
3. **Approve each production mutation.** Use Render MCP only for read-only
   preflight. Before deleting or creating a database, updating credentials or
   environment variables, refreshing data, or triggering a deploy, state the
   target and obtain explicit approval for that individual action.
4. **Refresh and validate production.** After approval, recreate the database
   if required, run `npm run refresh:prod`, verify table counts and seeded
   poster URLs, then redeploy the backend followed by the dashboard and run
   `npm run smoke:prod`.
5. **Close out.** Inspect time-bounded logs and metrics, record final resource
   IDs, counts, release and deploy SHAs, and the rollback target in the
   encrypted credential record and refresh history.

### Services
- Front-end: [kernel528-welovemovies-frontend](https://kernel528-welovemovies-dashboard.onrender.com/)
- Back-end: [kernel528-WeLoveMovies-back-end](https://dashboard.render.com/web/srv-cu60jl56l47c73btmg3g)
- Database: [kernel528-welovemovies-pg18](https://dashboard.render.com/d/dpg-dcoa6h5ckfvc7382omqg-a)

## Quick Monthly Refresh Checklist

- [ ] Confirm current branch/commit for deployment.
- [ ] Confirm working app URL for smoke tests.
- [ ] Confirm access to encrypted credential notes.
- [ ] Confirm local repo has current dependencies and `knex` scripts available.
- [ ] Pause front-end and back-end services in Render before DB deletion.
- [ ] Recreate the Render Postgres database and capture the new connection details.
- [ ] Update the encrypted credential store with the new DB entry.
- [ ] Update local `.env` with the new `PRODUCTION_DATABASE_URL`.
- [ ] Update the Render backend environment: `PRODUCTION_DATABASE_URL` to the
  new External URL, `NODE_ENV=production`, and `PGSSLMODE=no-verify`.
- [ ] Run `npm run refresh:prod`.
- [ ] Validate production data in DBeaver and/or `psql`.
- [ ] Verify Pan's Labyrinth, Spirited Away, and Up use their API-hosted poster
  URLs after the refresh. Do not rely on numeric movie IDs, which can change
  when the seed data is recreated.
- [ ] Verify the backend environment variables are present without displaying
  their values.
- [ ] Resume and redeploy the back-end; do not rely on resume alone after a
  database credential change.
- [ ] Resume and redeploy the front-end after the backend is healthy.
- [ ] Run `npm run smoke:prod`.
- [ ] Watch Render logs.

### Optional Render MCP Read-Only Verification

- [ ] Select the intended Render workspace and confirm the API, dashboard, and
  Postgres resources.
- [ ] Review the most recent backend and frontend deploys.
- [ ] Query only time-bounded logs and metrics when investigating an issue.
- [ ] Use only read-only SQL for database inspection.
- [ ] Obtain explicit approval before triggering a deploy or changing an
  environment variable through Render MCP.

See `docs/render-mcp-operations.md` for the complete workflow and OpenCode
activation instructions.

## Procedure
1. Pause services in Render:
   - Suspend front-end and back-end first so no writes happen during DB recreation.
2. Recreate Render Postgres:
   - Delete old DB instance.
   - Create a new DB instance.
   - Capture `DB Name`, `DB Username`, `DB Password`, `Hostname`, `PSQL Command`, `External URL`, `Internal URL`.
3. Update encrypted credential store:
   - Linux decrypt:
     ```bash
     gpg --output credentials.md --decrypt credentials.md.gpg
     ```
   - macOS decrypt:
     ```bash
     gpg -d credentials.md.gpg >> credentials.md
     ```
   - Add a new dated entry:
     ```text
     ### Postgres - Render Hosted - We Love Movies - YYYY-MM-DD
     DB Name:
     DB Username:
     DB Password:
     Hostname:
     PSQL Command:
     External URL:
     Internal URL:
     ```
   - Re-encrypt and delete plaintext:
     ```bash
     gpg -c credentials.md
     rm credentials.md
     ```
4. Configure local environment for production DB operations:
   - Set `PRODUCTION_DATABASE_URL` in local `.env` to the new Render `External URL`.
   - Keep `NODE_ENV=development` in `.env`; use command-level `NODE_ENV=production` for prod DB commands.
5. Rebuild schema on the new production DB:
   ```bash
   NODE_ENV=production npx knex migrate:list
   NODE_ENV=production npx knex migrate:latest
   ```
   Expected: `Batch 1 run: 5 migrations`.
6. Seed production DB:
   ```bash
   NODE_ENV=production npx knex seed:run
   ```
   Expected: `Ran 6 seed files`.
7. Validate production DB data:
   - Use DBeaver and/or `psql` with the new `External URL`.
    - Validate key table counts:
      - `movies`
      - `theaters`
      - `reviews`
     - For the poster patch series, locate Pan's Labyrinth, Spirited Away, and
       Up by title, then verify their seeded `image_url` values.
8. Update Render back-end environment variable:
   - In the back-end service environment, set `PRODUCTION_DATABASE_URL` to the
     new DB `External URL`, `NODE_ENV=production`, and
     `PGSSLMODE=no-verify`.
   - Confirm the variables exist without displaying their values. The backend
     is in Oregon and the database is in Ohio, so it uses the external URL and
     requires TLS.
9. Redeploy in order:
   - Resume the back-end service, then redeploy it. Saving environment
     variables can trigger the deploy automatically; otherwise run `Clear
     build cache & deploy`. Do not treat a service resume as sufficient.
   - After the back-end is healthy, resume and redeploy the front-end.

## Post-Deploy Validation
1. Smoke test API endpoints:
   - `GET /movies`
   - `GET /theaters`
    - `GET /movies/:movieId/reviews` for a current movie with reviews
   - `GET /not-a-route` (confirm 404 handler behavior)
  2. Watch Render logs for 10-15 minutes:
    - DB connection errors
    - Migration/seed related startup errors
    - Elevated 5xx responses
3. After the poster patch series is deployed, locate Pan's Labyrinth, Spirited
   Away, and Up from the movie list and confirm each detail page resolves its
   poster. Do not rely on numeric movie IDs after a reseed.

## Rollback Plan
1. Pause front-end and back-end.
2. Re-point `PRODUCTION_DATABASE_URL` to last known good DB (if available) or recreate DB and rerun migrations/seeds.
3. Redeploy back-end, then front-end.
4. Re-run smoke tests and log checks.

## Render.com DB Refresh History
- June 2025: v16.9
- July 2025: v16.10
- October 2025: v17.6
- November 2025: v17.7
- December 2025: v17.7
- January 2026: v18.1
- February 2026: v18.2 (monthly refresh + reseed)
- March 2026: v18.3 (monthly refresh + reseed + runbook update)
- June 2026: v18.4 (monthly refresh + automation + release 2.5.0)
- July 2026: v18.4 (monthly refresh + validated release 2.5.1)
- August 2026: v18.4 (postgres refresh + reseed + smoke validated; deployment target release 2.5.2)
- September 2026: PostgreSQL 18 replacement `dpg-das8d2h7lnhs738243o0-a`
  (development and production reseeded; backend external-TLS configuration,
  redeploy, dashboard resume, and smoke validation completed)
- October 2026: PostgreSQL 18.6 replacement `dpg-dbed893rjlhs73faub1g-a`;
  production refresh completed with 5 migrations and 6 seed files. Validated
  counts: 16 movies, 3 theaters, 112 reviews, 7 critics, and 48 movie-theater
  links. Pan's Labyrinth, Spirited Away, and Up poster URLs validated. Release
  `3.0.6`; backend commit `4dc70e70348e8bed06604f28958ba2edb8fc0d25`, deploy
  `dep-dbegokjncjis73e6tg2g`; dashboard commit
  `ef525f0bc4dfcc49642add0b6bb6aa2ec979cab0`, deploy
  `dep-dbegnh0ae00c73d3l010`. Both services live and public smoke checks passed.

- November 2026: PostgreSQL 18 replacement `dpg-dc5i964ipgvc73cfloe0-a`
  created in Ohio on the free plan; expires `2026-12-28T18:59:36Z`.
  Development reseeded and backend tests passed (19/19). Production initialized
  with 5 migrations and 6 seed files. Counts verified: 16 movies, 3 theaters,
  112 reviews, 7 critics, and 48 movie-theater links.
  Local and Render production connection settings updated; encrypted credentials
  saved locally. Backend remains release `3.0.6`.
  Backend commit `083c9584c9b11a4fc2a3802826728e87c6575627`, deployment
  `dep-dc5jdguc6qcc7399tg40`, live at `2026-11-28T20:17:36Z`.
  Frontend commit `c7df567d29c8326f9ac558d8391e579f3ea3d0d6`, deployment
  `dep-dc5jmud6e07s73b1f2i0`, live at `2026-11-28T20:37:29Z`.
  Static site `srv-d9safc1t0dsc73bc7gsg` renamed to
  `kernel528-welovemovies-frontend`; public URL remains
  `https://kernel528-welovemovies-dashboard.onrender.com`.
  User confirmed deletion of the legacy frontend web service.
  API smoke tests, title-based poster URL checks, frontend root and `/movies`
  checks, and browser validation passed. Reviewed log excerpt showed no database
  errors or 5xx responses; expected smoke-test and favicon 404s were non-blocking.
  Recovery baseline: retain the above application commits and replacement DB.
  The deleted October DB cannot be used for rollback; database recovery requires
  recreating and reseeding if the replacement is unavailable.

- December 2026 (2026-12-27 UTC): PostgreSQL 18.7 replacement
  `dpg-dcoa6h5ckfvc7382omqg-a` created in Ohio on the free plan in the
  WeLoveMovies project; expires `2027-01-26T05:33:56Z`.
  Exact server build verified by SQL: `18.7-1.pgdg12+5` (Debian).
  Jedi development PostgreSQL 18.7 was reseeded first: 5 completed migrations,
  0 pending, 6 seed files; backend tests passed 19/19.
  Both production services were suspended before deleting November database
  `dpg-dc5i964ipgvc73cfloe0-a`, with explicit approval to use migrations and
  seeds for recovery rather than retain a database backup.
  Production initialized with 5 migrations and 6 seed files. Counts verified:
  16 movies, 3 theaters, 112 reviews, 7 critics, and 48 movie-theater links.
  Pan's Labyrinth, Spirited Away, and Up seeded poster URLs validated.
  Local `.env` and Render backend `PRODUCTION_DATABASE_URL` updated and verified
  without exposing credentials. User confirmed saving encrypted credentials.
  Both applications remain version `3.0.7`.
  Backend commit `f61de700da5d41bbf4833b52266ecc4e75425fd4`, deployment
  `dep-dcoac46k1f9s73b44440`, live at `2026-12-27T05:46:20Z` after resume
  and an explicit cache-cleared deploy.
  Frontend commit `7376525b8532a1dcdca6aef05be871d1ac275d42`, deployment
  `dep-dcoaclt9fdbs73855do0`, live at `2026-12-27T05:47:18Z`; resume
  automatically triggered this deployment.
  Production API and poster smoke checks passed. Frontend root and `/movies`
  returned HTTP 200 with the app entry point. User confirmed movies, theaters,
  reviews, and posters load in the browser. The reviewed post-deploy backend
  log window contained no database errors or 5xx responses.
  Recovery baseline: the above application commits and replacement database.
  The deleted November database is unavailable for rollback; if the replacement
  is lost, recreate and reseed using the established recovery procedure.
