# postgres-search

The official `postgres:18-alpine` image with two extensions compiled in:
[pg_textsearch](https://github.com/timescale/pg_textsearch), which ranks full-text results with BM25,
and [pgvector](https://github.com/pgvector/pgvector), for vector search. `pg_trgm` and `unaccent`
already ship with the base image.

```bash
docker pull ghcr.io/itztas/postgres-search:latest
```

CI builds the image for amd64 and arm64. Renovate keeps Postgres, both extensions and the actions
up to date, and every merge to `main` publishes a new `latest`.

## Running it

The image starts Postgres with `shared_preload_libraries=pg_textsearch`, because pg_textsearch
keeps its in-memory index in shared memory and must be loaded at startup. If you pass your own
`command:`, keep that flag.

```yaml
services:
  postgres:
    image: ghcr.io/itztas/postgres-search:latest
    command:
      - postgres
      - -c
      - shared_preload_libraries=pg_textsearch
      - -c
      - pg_textsearch.memory_limit=64MB
    environment:
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
    volumes:
      - pgdata:/var/lib/postgresql
    restart: unless-stopped

volumes:
  pgdata:
```

Extensions are not created for you. As a superuser, in each database that needs them:

```sql
CREATE EXTENSION pg_trgm;
CREATE EXTENSION unaccent;
CREATE EXTENSION pg_textsearch;
CREATE EXTENSION vector;
```

When creating a BM25 index, write the text search configuration with its schema, as in
`text_config='public.my_config'`. A bare name fails with "does not exist" because index builds run
with a restricted `search_path`.
