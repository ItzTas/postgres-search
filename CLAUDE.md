# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

# postgres-search

The `postgres:18-alpine` image with `pg_textsearch` (BM25 ranking) and `pgvector` built in.
`pg_trgm` and `unaccent` ship with the base image. The repository holds only the `Dockerfile`; CI
builds it for amd64 and arm64 and publishes it to `ghcr.io/itztas/postgres-search`.

The image keeps the stock entrypoint and user handling, so an existing data volume works with it.
The default `CMD` adds `-c shared_preload_libraries=pg_textsearch`; anything that overrides the
command must keep that flag.

## Versions

- **The base image's tag is the Postgres version.** Both stages use the same tag, so the
  extensions are compiled against the headers of the server they run on. Move both together.
- `PG_TEXTSEARCH_VERSION` and `PGVECTOR_VERSION` are git tags of the two projects. Renovate follows
  them through the `# renovate:` comments above each `ARG`.
- A Postgres major update needs a dump and restore on the existing volume, so Renovate never
  merges it on its own.
- Renovate keeps these, and the actions' SHAs, current (`renovate.json`). It merges minor, patch
  and digest updates once the pull request's build passes, and leaves majors for review.

## Code

- **Comments are short and only where they explain something worth explaining.**
- **English everywhere**: comments, docs and commit messages.
- Image names are fully qualified (`docker.io/library/...`), so the build works under Podman too.
- `apk add` stays unpinned, with `# hadolint ignore=DL3018` above it: Alpine drops old package
  versions.
- The final stage copies only the built `.so` and extension files. Nothing from the build toolchain
  reaches it.
- pg_textsearch is compiled on musl (Alpine). It builds and loads, but upstream documents only
  glibc, so check the BM25 behavior again after a major bump.
- Actions are pinned by commit SHA with the version in a comment.

## Commands

```bash
make check                    # hadolint, trivy config, actionlint
make build                    # docker buildx build --platform linux/amd64,linux/arm64 .
git config core.hooksPath .githooks   # once per clone
```

The pre-commit hook runs `hadolint` and `trivy config`. The commit-msg hook enforces Conventional
Commits. `.trivyignore` waives DS-0002 (the entrypoint starts as root, then drops to `postgres`).

## Publishing

`.github/workflows/docker.yml` builds on every push and pull request and publishes on every run
that is not a pull request. Only the default branch moves `latest`; every published run also gets
a `sha-<short>` tag, which is the one to pin when rolling back.
