FROM node:26-alpine AS builder

WORKDIR /app

RUN npm install -g pnpm@12

COPY package.json pnpm-lock.yaml pnpm-workspace.yaml .npmrc ./
COPY prisma ./prisma
COPY prisma.config.ts ./

RUN pnpm install --frozen-lockfile
RUN pnpm run prisma:generate

COPY tsconfig.json tsconfig.build.json nest-cli.json ./
COPY src ./src

RUN pnpm run build

FROM node:26-alpine AS runner

WORKDIR /app

ENV NODE_ENV=production

# Keep node_modules from builder because @prisma/client and prisma CLI (for initContainer migrations)
# are declared in devDependencies in package.json.
COPY --chown=node:node --from=builder /app/package.json ./package.json
COPY --chown=node:node --from=builder /app/prisma ./prisma
COPY --chown=node:node --from=builder /app/prisma.config.ts ./prisma.config.ts
COPY --chown=node:node --from=builder /app/node_modules ./node_modules
COPY --chown=node:node --from=builder /app/dist ./dist

RUN mkdir -p /app/logs && chown node:node /app /app/logs

USER node

EXPOSE 3000

CMD ["node", "dist/src/main.js"]
