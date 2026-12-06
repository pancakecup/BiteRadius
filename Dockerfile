# syntax=docker/dockerfile:1

# ---- Stage 1: install production dependencies ----
FROM node:22-alpine AS build
WORKDIR /app
COPY server/package*.json ./
RUN npm ci --omit=dev

# ---- Stage 2: small runtime image ----
FROM node:22-alpine
WORKDIR /app
ARG IMAGE_TAG=dev
ENV NODE_ENV=production PORT=8080 IMAGE_TAG=$IMAGE_TAG
COPY --from=build /app/node_modules ./node_modules
COPY server/package*.json ./
COPY server/server.js server/user-store.js server/same-place.js ./
COPY site ./site
ADD https://truststore.pki.rds.amazonaws.com/global/global-bundle.pem /app/certs/rds-ca.pem
USER node
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s \
  CMD wget -qO- http://localhost:8080/healthz || exit 1
CMD ["node", "server.js"]
