FROM node:22.23.4-bookworm AS dependencies

WORKDIR /app

COPY package.json package-lock.json ./
RUN apt-get update \
    && apt-get install -y --no-install-recommends python3 make g++ \
    && rm -rf /var/lib/apt/lists/* \
    && npm_config_build_from_source=true npm ci

FROM dependencies AS test

COPY . ./

ENV NODE_ENV=test

RUN npm run test:coverage

FROM test AS runtime-dependencies

RUN npm prune --omit=dev

FROM node:22.23.4-bookworm-slim AS runtime-base

WORKDIR /app

ENV NODE_ENV=production

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/*

COPY package.json package-lock.json ./
COPY --from=runtime-dependencies /app/node_modules ./node_modules
COPY knexfile.js ./
COPY images/pans_labyrinth_poster.jpg ./images/pans_labyrinth_poster.jpg
COPY images/spirited_away_poster.jpg ./images/spirited_away_poster.jpg
COPY images/up_poster.jpg ./images/up_poster.jpg
COPY src ./src

USER node

EXPOSE 5001

CMD ["node", "src/server.js"]

# Exercise the production filesystem with only the test driver added.
# This image is for smoke validation and must not be published as production.
FROM runtime-base AS smoke
COPY --from=dependencies /app/node_modules/better-sqlite3 ./node_modules/better-sqlite3

# Keep the default build target production-only.
FROM runtime-base AS runtime
