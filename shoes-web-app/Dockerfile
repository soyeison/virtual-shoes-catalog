FROM node:22-alpine AS build
WORKDIR /app

# Astro incrusta las variables PUBLIC_* en el bundle del navegador durante el build
ARG PUBLIC_API_URL
ENV PUBLIC_API_URL=$PUBLIC_API_URL

COPY package.json package-lock.json ./
RUN npm ci

COPY . .
RUN npm run build

FROM node:22-alpine AS runtime
WORKDIR /app

ENV NODE_ENV=production \
    HOST=0.0.0.0 \
    PORT=4321

COPY package.json package-lock.json ./
# En runtime solo hace falta node: se quita el npm de la imagen base, que trae dependencias
# propias (cross-spawn, brace-expansion...) con vulnerabilidades que Trivy reporta.
RUN npm ci --omit=dev \
    && npm cache clean --force \
    && rm -rf /usr/local/lib/node_modules/npm /usr/local/bin/npm /usr/local/bin/npx

COPY --from=build /app/dist ./dist

EXPOSE 4321

CMD ["node", "./dist/server/entry.mjs"]
