ARG NODE_VERSION=22
FROM docker.io/library/node:${NODE_VERSION}-bookworm-slim
WORKDIR /app
COPY package*.json ./
RUN npm ci --ignore-scripts --no-audit --no-fund
# Fetch only the pinned test fixtures. Do not run legacy code during the build.
RUN node --input-type=module -e 'import {createHash} from "node:crypto"; import {writeFileSync} from "node:fs"; \
  for (const [version, digest] of Object.entries({ \
    "3.59.2": "vzSyuGr3eEoAtT/A6bmajosJZIUWySzY2CzB3w2pgPvnkUjGqlDnsNnA0PMO+mMAhuyMul6C2uuZzY6ELSkzyA==", \
    "4.2.20": "eeEgGc2DtiUil5ANdtd8vPwt9AgaMdnuUFnPft9F5oMvU/FHu5IHFic+p1dR/UOB7XU2mX2yHW+NcTch4DCh5Q==" \
  })) { \
    const response = await fetch("https://registry.npmjs.org/svelte/-/svelte-"+version+".tgz"); \
    const bytes = Buffer.from(await response.arrayBuffer()); \
    if (createHash("sha512").update(bytes).digest("base64") !== digest) throw Error(version); \
    writeFileSync("/tmp/svelte"+version[0]+".tgz", bytes); \
  }'
COPY . .
RUN mkdir -p node_modules/svelte3 node_modules/svelte4 node_modules/.vite node_modules/.vite-temp node_modules/.vitest-cache && \
    chown node node_modules/svelte? node_modules/.vite node_modules/.vite-temp node_modules/.vitest-cache
USER node
ENV PATH="/app/node_modules/.bin:${PATH}"
CMD tar -xzf /tmp/svelte3.tgz --strip-components=1 -C node_modules/svelte3 && \
    tar -xzf /tmp/svelte4.tgz --strip-components=1 -C node_modules/svelte4 package/types package/package.json && \
    tsc --noEmit -p tsconfig.svelte3.json && tsc --noEmit -p tsconfig.svelte4.json && \
    LEGACY_SVELTE=1 vitest run
