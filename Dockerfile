# syntax=docker/dockerfile:1
#
# Sofi Beso API (Express + Postgres + Socket.io), on port 4000.
#
# Settings come from the environment (see .env.example): DB_*, PORT,
# ALLOWED_ORIGINS, FRONTEND_URL, BUSINESS_TZ, ADMIN_USER_ID, ENABLE_SYNC...
# Pending migrations run on every start (deploy/migrate.sh). The database
# must start as a restore of the live one (the migrations can't build one
# from nothing). MIGRATE_ON_START=false turns migrating off.
#
# Printing goes to a USB receipt printer on the machine itself, so it only
# works on the shop's own server: build with --build-arg WITH_PRINTER=true
# and give the container the printer (devices: /dev/bus/usb, user: root).

FROM node:24-bookworm-slim AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY tsconfig.json ./
COPY src ./src
RUN npm run build && npm prune --omit=dev

FROM node:24-bookworm-slim
ARG WITH_PRINTER=false
RUN apt-get update \
 && apt-get install -y --no-install-recommends postgresql-client \
 && if [ "$WITH_PRINTER" = true ]; then \
      apt-get install -y --no-install-recommends python3 python3-venv libusb-1.0-0; \
    fi \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /app
RUN if [ "$WITH_PRINTER" = true ]; then \
      python3 -m venv printer-env && printer-env/bin/pip install --no-cache-dir python-escpos; \
    fi
ENV NODE_ENV=production PORT=4000
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/dist ./dist
COPY package.json ./
COPY migrations ./migrations
COPY printer ./printer
COPY deploy/migrate.sh deploy/docker-entrypoint.sh ./deploy/
RUN chown -R node:node /app
USER node
EXPOSE 4000
HEALTHCHECK --interval=15s --timeout=5s --start-period=40s \
  CMD node -e "fetch('http://127.0.0.1:'+(process.env.PORT||4000)+'/').then(()=>process.exit(0)).catch(()=>process.exit(1))"
ENTRYPOINT ["./deploy/docker-entrypoint.sh"]
CMD ["node", "dist/server.js"]
