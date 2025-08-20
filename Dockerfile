# Ref: https://zenn.dev/jrsyo/articles/e42de409e62f5d#%E9%81%B8%E6%8A%9E%E8%82%A2-3.-ubuntu-%2B-slim-%E3%82%A4%E3%83%A1%E3%83%BC%E3%82%B8-(%E3%83%90%E3%83%A9%E3%83%B3%E3%82%B9-%E2%97%8E)
# base
FROM node:24-slim AS dev
ENV NODE_ENV=development

EXPOSE 8080 8081

RUN mkdir /express && chown -R node:node /express
RUN mkdir /build && chown -R node:node /build

WORKDIR /express
USER node
COPY ./express /express
RUN yarn install && yarn build

CMD [ "yarn", "dev" ]

FROM node:24-slim AS node
FROM ubuntu:focal-20250404 AS base
ENV NODE_ENV=production

# Avoid running nodejs process as PID 1 (use tini)
# You may also need development tools to build native npm addons:
# apt-get install gcc g++ make
RUN apt-get update \
    && apt-get -qq install -y --no-install-recommends \
    tini \
    && rm -rf /var/lib/apt/lists/*

EXPOSE 8080 8081

COPY --from=node /usr/local/include/ /usr/local/include/
COPY --from=node /usr/local/lib/ /usr/local/lib/
COPY --from=node /usr/local/bin/ /usr/local/bin/

RUN groupadd --gid 1000 node \
    && useradd --uid 1000 --gid node --shell /bin/bash --create-home node \
    && mkdir /express \
    && chown -R node:node /express

WORKDIR /express

#### source ####
FROM base AS source
COPY --chown=node:node --from=dev /build /express
COPY --chown=node:node --from=dev /build /build

# #### prod ####
FROM source AS prod
ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["node", "index.js"]





# FROM ubuntu:focal-20250404 AS base
# # デフォルトはproduction
# ENV NODE_ENV=production

# # Avoid running nodejs process as PID 1 (use tini)
# # You may also need development tools to build native npm addons:
# # apt-get install gcc g++ make
# RUN apt-get update \
#     && apt-get -qq install -y --no-install-recommends \
#     tini \
#     && rm -rf /var/lib/apt/lists/*

# EXPOSE 8080 8081

# # new way to get node, let's copy in the specific version we want from a docker image
# # this avoids depdency package installs (python3) that the deb package requires
# COPY --from=node /usr/local/include/ /usr/local/include/
# COPY --from=node /usr/local/lib/ /usr/local/lib/
# COPY --from=node /usr/local/bin/ /usr/local/bin/

# # create node user and group, then create app dir
# RUN groupadd --gid 1000 node \
#     && useradd --uid 1000 --gid node --shell /bin/bash --create-home node \
#     && mkdir /express \
#     && chown -R node:node /express

# WORKDIR /express
# USER node
# COPY --chown=node:node express/package*.json express/yarn*.lock ./
# RUN npm ci --only=production && npm cache clean --force

# #### dev ####
# # no source to be added, and assumes bind mount
# FROM base AS dev
# ENV NODE_ENV=development
# ENV PATH=/express/node_modules/.bin:$PATH
# RUN npm install --only=development && npm cache clean --force
# CMD ["nodemon", "index.js"]

# #### source ####
# FROM base as source
# COPY --chown=node:node . .

# #### test (as needed) ####
# # FROM source as test
# # ENV NODE_ENV=development
# # ENV PATH=/app/node_modules/.bin:$PATH
# # COPY --from=dev /app/node_modules /app/node_modules
# # RUN npx eslint .
# # RUN npm test
# # CMD ["npm", "run", "test"]

# #### prod ####
# FROM source as prod
# ENTRYPOINT ["/usr/bin/tini", "--"]
# CMD ["node", "index.js"]