[![Latest Version](https://img.shields.io/github/v/tag/kernel528/welovemovies-backend)](https://github.com/kernel528/welovemovies-backend/releases/latest)

# Chegg Skills Back-end Web Development Capstone
This repository contains the source code for the We Love Movies Capstone to the Chegg Skills Back-end Web Development Certificate Program.

## Current Baseline

- Latest release: `3.0.9` (2026-12-27).
- Security status: Node.js `22.23.4`; December dependency remediation patches
  `qs` and removes the vulnerable `sqlite3`/`node-gyp`/`tar` dependency chain.
- Security status: Node.js `22.23.4`; `npm audit` reports zero vulnerabilities
  after the 2026-10-24 remediation.
- CI/CD status: Docker validation, development image publishing, tagged release
  publishing, and Render production smoke checks are operational.
- Back-end repo: https://github.com/kernel528/welovemovies-backend
- Front-end repo: https://github.com/kernel528/welovemovies-frontend
- Local project root: `~/Projects/WeLoveMovies/`
- Monthly operations runbook: `Monthly_Prod_Notes.md`.
- Version history and release notes: `VERSION.md`.
- `3.0.0` upgrades the API to Express 5 while preserving the JSON route and
  error-response contract used by the frontend.

### Front-end Setup
- The front-end app now lives in the sibling repository `~/Projects/WeLoveMovies/welovemovies-frontend`.
- Configure the front-end `VITE_API_BASE_URL` to point at this deployed or local back-end API.

## Quickstart
1. Install dependencies: `npm install`
2. Configure environment: set the appropriate `LOCAL_DATABASE_URL`,
   `DEVELOPMENT_DATABASE_URL`, or `PRODUCTION_DATABASE_URL` in `.env`.
3. Create schema and seed data: `npm run migrate` then `npm run seed`
4. Start the API: `npm run start:dev`
5. Verify: open `http://localhost:5001/movies`

## Automation

The repo now includes portable Node/npm helpers for monthly maintenance.

- `npm run refresh:prod` runs production migrations, seeds, and table-count validation.
- `npm run refresh:dev` runs the same workflow against
  `DEVELOPMENT_DATABASE_URL` (the non-SSL `jedi` development database).
- `npm run smoke:prod` checks the deployed API using `APP_URL` or `SMOKE_BASE_URL`.
- `npm run monthly:cleanup-images` removes old, unused Docker Hub image tags for
  both WeLoveMovies services, while retaining `latest`, `dev-latest`, and all
  in-use images.
- `npm run monthly:verify` runs the refresh flow, production smoke tests, and
  the local image cleanup step.
- `npm run release:bump -- --version x.y.z --summary "..."` updates release metadata and the API build banner.
- Set `SKIP_DOTENV=1` when you want to test the scripts without loading local `.env` values.

Use `.env.sample` as the template for local and production-related environment variables. For the full monthly release process, see `Monthly_Prod_Notes.md`.

`npm run refresh:dev` clears and reseeds the development data, including the
poster URLs in `src/db/seeds/01_movies.js`. Run it only when replacing the
current development dataset.

## Docker And CI

Build and test the application in Docker with `npm run docker:test`. This runs
the Jest/Supertest suite with the in-memory SQLite test database (`better-sqlite3`,
a development-only dependency) and requires no database credentials.
Build the PostgreSQL-only production image with `npm run docker:build`.
For credential-free local startup, first run `npm run docker:build-smoke`, then
`npm run docker:run`. The `smoke` Docker target extends the production filesystem
with only the SQLite test driver; CI never publishes this target.
`npm run docker:smoke` builds both targets and tests the smoke image on port 5002
(`SMOKE_PORT` overrides it). `SMOKE_IMAGE` and `SMOKE_CONTAINER` can isolate
concurrent local validations. Run `npm run test:coverage` to enforce the backend
coverage baseline.

Drone runs Docker-based validation for pull requests targeting `dev` and
`main`. A trusted push to `dev` publishes
`kernel528/welovemovies-backend:dev-<commit>-drone-build-<number>` and
`kernel528/welovemovies-backend:dev-latest`. A version tag on `main` publishes
the version tag, an immutable commit/build tag, and `latest`; it posts to the
optional Render deploy hook when configured and then verifies the production API.

Configure these repository secrets in `drone.kernelsanders.biz`:

- `docker_username`
- `docker_password`
- `slack_webhook_drone_alerts`
- `render_deploy_hook` (optional when Render deploys from Git)
- `production_api_url`

The Docker runner must be a trusted repository runner with access to
`/var/run/docker.sock`. Test and pull-request pipelines do not receive database
or Docker Hub credentials.

## Sandersnetwork Swarm Deployment

From `jedi`, deploy the dashboard and API development images with:

```bash
npm run swarm:dev-deploy
npm run swarm:dev-verify
```

The command loads `DEVELOPMENT_DATABASE_URL` from the ignored `.env`, deploys
`swarm.dev.yml` as the `welovemovies-dev` stack, and always resolves the image
tags from Docker Hub. The API is published at `http://192.168.1.5:5001`; the dashboard
is published at `http://192.168.1.5:3002`.

The dashboard image must have been published with
`VITE_API_BASE_URL=http://192.168.1.5:5001`, because Vite embeds that value at image
build time. By default the stack uses both `dev-latest` images. Override either
image for a pinned deployment with `SWARM_API_IMAGE` or
`SWARM_DASHBOARD_IMAGE` in the environment or local `.env`.

`swarm:dev-verify` requires both services to be at `1/1`, checks the API movie
response, and confirms the dashboard bundle targets `SWARM_API_URL`. Set
`SWARM_API_URL` or `SWARM_DASHBOARD_URL` when verifying a non-default LAN host.

Remove the Swarm deployment with:

```bash
npm run swarm:dev-destroy
```

This removes only the `welovemovies-dev` stack. It does not remove Docker images
or the shared development database.

## Project Structure
```plaintext
welovemovies-backend/
├── .env
├── .gitignore
├── knexfile.js
├── package.json
├── package-lock.json
├── README.md
├── VERSION.md
├── docs/
    ├── routes/
        ├── movies_list.md
        ├── movies_read.md
        ├── reviews_destroy.md
        ├── reviews_update.md
        ├── theaters_list.md
    ├── tables/
        ├── critics.md
        ├── movies.md
        ├── movies_theaters.md
        ├── reviews.md
        ├── theaters.md
├── images/
├── src/
    ├── app.js
    ├── server.js
    ├── db/
        ├── connection.js
        ├── migrations/
            |── <migration 1>
            |── <migration 2>
            |── <migration ...>
        ├── seeds/
            |── 00_drop_tables.js
            |── 01_movies.js
            |── 02_critics.js
            |── 03_reviews.js
            |── 04_theaters.js
            |── 05_movies_theaters.js
    ├── errors/
        ├── asyncErrorBoundary.js
        ├── methodNotAllowed.js
    ├── movies/
        ├── movies.controller.js
        ├── movies.router.js
        ├── movies.service.js
    ├── reviews/
        ├── reviews.controller.js
        ├── reviews.router.js
        ├── reviews.service.js
    ├── theaters/
        ├── theaters.controller.js
        ├── theaters.router.js
        ├── theaters.service.js
    ├── utils/
        ├── map-properties.js
        ├── reduce-properties.js
└── test/
```

## Database Versions
- Local Docker: Postgres 18.4 (example image `kernel528/postgres:18.4` or `kernel528/postgres:18.4-arm64`).
- Render (production): Postgres 18.6.
- Default local API port: `http://localhost:5001`.

## Change History (Condensed)

### 1.x to 2.0

- `1.0.0` initial capstone release.
- `1.1.0` theaters route enabled.
- `1.2.0` reviews `PUT/DELETE` enabled.
- `2.0.0` cloud deployment established.

### 2.0.x to 2.3.x

- Added local dev support and route/docs improvements.
- Formalized monthly Render DB maintenance process.
- Applied recurring security and dependency updates.
- Upgraded Node runtime in the `2.3.0` series.

### 2.4.x series

- `2.4.0`: docs cleanup and Postgres 18 refresh.
- `2.4.1`: monthly refresh and runbook updates.
- `2.4.2`: monthly refresh and production redeploy runbook update.
- `2.4.3`: monthly refresh and production redeploy.

### Recent merged PRs (post-2.4.2)

- `#67` security remediation release preparation: SQLite 6 and patched
  transitive dependencies.
- `#69` release metadata for `2.5.3`.
- `#71` CI handling for Render Git-based deployment when no hook is configured.
- `#49` release metadata bump and monthly refresh references for `2.4.3`.
- `#46` Dependabot bump: `picomatch` to `2.3.2`.
- `#47` Dependabot bump: `path-to-regexp` to `0.1.13`.
- `#48` Dependabot bump: `lodash` to `4.18.1`.
- `#44` Dependabot bump: `minimatch` to `3.1.5`.

## Automation Follow-up

Future automation and CI improvements are tracked in `ROADMAP.md`.

## Implementation & Deployment Logs
Detailed historical setup notes, route task logs, validation transcripts, and deployment steps are kept in `docs/Capstone_Project_Logs.md`.
