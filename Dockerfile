# syntax=docker/dockerfile:1

# ---- Stage 1: install production dependencies and build the SQLite database ----
FROM node:22-alpine AS build
WORKDIR /app
COPY server/package*.json ./
RUN npm ci --omit=dev
COPY server/build-db.js ./
COPY server/data/biteradius.sql ./data/biteradius.sql
RUN node build-db.js

# ---- Stage 2: small runtime image ----
FROM node:22-alpine
WORKDIR /app
ARG IMAGE_TAG=dev
ENV NODE_ENV=production PORT=8080 IMAGE_TAG=$IMAGE_TAG
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/data/biteradius.db ./data/biteradius.db
COPY server/server.js server/build-db.js server/user-store.js server/same-place.js ./
# User-added spots live in their own writable database, separate from the read-only data/biteradius.db.
# Mount a volume here (docker-compose.yml does) or they are lost when the container is replaced.
RUN mkdir -p /app/userdata && chown node:node /app/userdata
ENV USER_DB_PATH=/app/userdata/user-locations.db
COPY site ./site
USER node
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s \
  CMD wget -qO- http://localhost:8080/healthz || exit 1
CMD ["node", "--disable-warning=ExperimentalWarning", "server.js"]
