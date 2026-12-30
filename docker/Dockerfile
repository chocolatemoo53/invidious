ARG OPENSSL_VERSION='4.1.1'
ARG OPENSSL_SHA256='cb6a1080edd2f71fd0cf785d57df479fe67998aa166151f407cb50e50db8fc62'

FROM --platform=linux/amd64 84codes/crystal:1.22.3-alpine AS dependabot-crystal

FROM dependabot-crystal AS openssl-builder
RUN apk add --no-cache curl perl linux-headers
ARG OPENSSL_VERSION
ARG OPENSSL_SHA256
RUN curl -fsSL --retry 5 "https://github.com/openssl/openssl/releases/download/openssl-${OPENSSL_VERSION}/openssl-${OPENSSL_VERSION}.tar.gz" -o /openssl.tar.gz && \
    echo "${OPENSSL_SHA256}  /openssl.tar.gz" | sha256sum -c && \
    mkdir /openssl && \
    tar -xzf /openssl.tar.gz -C /openssl --strip-components=1
RUN cd /openssl && ./Configure --openssldir=/etc/ssl no-apps no-shared no-tests && make -j$(nproc)

FROM dependabot-crystal AS builder

RUN apk add --no-cache sqlite-static yaml-static
RUN apk del openssl-dev openssl-libs-static
COPY --from=openssl-builder /openssl /openssl
ENV PKG_CONFIG_PATH=/openssl

ARG release
ARG gcry

WORKDIR /invidious

COPY ./shard.yml ./shard.yml
COPY ./shard.lock ./shard.lock

RUN shards install --production

COPY ./src/ ./src/
# TODO: .git folder is required for building – this is destructive.
# See definition of CURRENT_BRANCH, CURRENT_COMMIT and CURRENT_VERSION.
COPY ./.git/ ./.git/

# Required for fetching player dependencies
COPY ./scripts/ ./scripts/
COPY ./assets/ ./assets/
COPY ./videojs-dependencies.yml ./videojs-dependencies.yml
# Pinned versions of the SABR npm bundles, checked at build time
COPY ./package.json ./package.json

RUN crystal spec -v --warnings all \
    --link-flags "-lxml2 -llzma"

RUN --mount=type=cache,target=/root/.cache/crystal \
    if [[ "${gcry}" == 1 ]]; then GCRY_FLAG="-Dgc_none"; else GCRY_FLAG=""; fi && \
    if [[ "${release}" == 1 ]] ; then \
        crystal build ./src/invidious.cr \
        --release -s -p -t --mcpu=x86-64-v2 \
        --static --warnings all -Dminified_player_dependencies \
        --link-flags "-lxml2 -llzma" ${GCRY_FLAG}; \
    else \
        crystal build ./src/invidious.cr \
        --static --warnings all -Dminified_player_dependencies \
        --link-flags "-lxml2 -llzma" ${GCRY_FLAG}; \
    fi

FROM mirror.gcr.io/alpine:3.24
RUN apk add --no-cache rsvg-convert ttf-opensans tini tzdata
WORKDIR /invidious
RUN addgroup -g 1000 -S invidious && \
    adduser -u 1000 -S invidious -G invidious
COPY --chown=invidious ./config/config.* ./config/
RUN mv -n config/config.example.yml config/config.yml
RUN sed -i 's/host: \(127.0.0.1\|localhost\)/host: invidious-db/' config/config.yml
COPY ./config/sql/ ./config/sql/
COPY ./locales/ ./locales/
COPY --from=builder /invidious/assets ./assets/
COPY --from=builder /invidious/invidious .
RUN chmod o+rX -R ./assets ./config ./locales

EXPOSE 3000
USER invidious
ENTRYPOINT ["/sbin/tini", "--"]
CMD [ "/invidious/invidious" ]
