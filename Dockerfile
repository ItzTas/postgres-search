# Postgres with the search extensions the diary needs: pg_textsearch (BM25 ranking) and pgvector.
# pg_trgm and unaccent already ship with the base image.

# The builder shares the final image's base, so the extensions are compiled against the exact
# server headers they will run on. Its tag sets the Postgres version.
FROM docker.io/library/postgres:18.6-alpine AS builder

# renovate: datasource=github-tags depName=timescale/pg_textsearch
ARG PG_TEXTSEARCH_VERSION=v1.6.1
# renovate: datasource=github-tags depName=pgvector/pgvector
ARG PGVECTOR_VERSION=v0.8.7

ENV PG_CONFIG=/usr/local/bin/pg_config

# hadolint ignore=DL3018
RUN apk add --no-cache build-base git

# LLVM bitcode is only for JIT inlining, so skipping it avoids pulling clang and llvm in.
RUN git clone --quiet --depth 1 --branch "${PG_TEXTSEARCH_VERSION}" \
      https://github.com/timescale/pg_textsearch.git /src/pg_textsearch \
    && make -C /src/pg_textsearch with_llvm=no -j"$(nproc)" \
    && make -C /src/pg_textsearch with_llvm=no install DESTDIR=/out

RUN git clone --quiet --depth 1 --branch "${PGVECTOR_VERSION}" \
      https://github.com/pgvector/pgvector.git /src/pgvector \
    && make -C /src/pgvector with_llvm=no OPTFLAGS="" -j"$(nproc)" \
    && make -C /src/pgvector with_llvm=no install DESTDIR=/out

FROM docker.io/library/postgres:18.6-alpine

COPY --from=builder /out/usr/local/lib/postgresql/ /usr/local/lib/postgresql/
COPY --from=builder /out/usr/local/share/postgresql/extension/ /usr/local/share/postgresql/extension/

HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 \
    CMD ["pg_isready", "--quiet"]

# pg_textsearch keeps its memtable in shared memory, so it has to be preloaded.
CMD ["postgres", "-c", "shared_preload_libraries=pg_textsearch"]
