# Automated Job Postings Pipeline (v1) - dbt + DuckDB

![dbt pipeline diagram](img/dbt-pipeline.png)

A public dbt + DuckDB pipeline over ~692k real job postings, rebuilt and republished automatically on every push.

- Models the raw postings into tested, documented insight marts
- Publishes the docs site and the finished warehouse — open to anyone, no credentials
- Runs itself on GitHub Actions: every push and every Monday

> **v1 of this pipeline** — everything free and local-friendly: DuckDB as the warehouse, GitHub Actions as the scheduler. v2 rebuilds it production-grade on Databricks.

| What I Built | How I Implemented | Where to Look |
|---|---|---|
| dbt pipeline | sources → cleaned model → insight marts | [`analytics/models/`](analytics/models/) |
| Data tests | `unique` / `not_null` on every mart grain | [`schema.yml`](analytics/models/schema.yml) |
| Hosted dbt docs | lineage, descriptions, column tests | [Live docs site](https://koustubhprem.github.io/dbt-duckdb-pipeline/) |
| Public CI | build + test + publish on every push | [Actions workflow](.github/workflows/dbt-build.yml) |
| Environments | local dev vs CI prod targets | [`ci/profiles.yml`](ci/profiles.yml) |
| Published warehouse | one `ATTACH`, queryable by anyone | [Query it](#query-the-warehouse) |

## The DBT Pipeline

Raw postings flow through three dbt layers — declared sources → cleaned staging views → insight marts — with tests gating every build. The DAG below is the whole flow:

![DAG Pipeline](img/dag_pipeline.png)

## ⚙️ dbt Features Doing the Work

| dbt Feature | How I Used It |
|---|---|
| Declared sources (no hardcoded paths in SQL) | [`sources.yml`](analytics/models/sources.yml) + `source('raw', 'job_postings')` |
| Model dependencies | `ref()` everywhere downstream; dbt resolves build order and parallelism |
| Materializations | Project default `table`; staging overridden to `view` |
| Data tests | `unique` / `not_null` on mart grains in [`schema.yml`](analytics/models/schema.yml) |
| Environments | Local dev vs CI prod targets ([`ci/profiles.yml`](ci/profiles.yml)) |

`dbt build` compiles the SQL, materialises the models and fails the run if any test fails. The same command runs locally and in CI.

## 🚀 Production

GitHub Actions runs the whole pipeline, so no laptop is needed: [`.github/workflows/dbt_build.yml`](.github/workflows/dbt_build.yml)

| Trigger | What Happens |
|---|---|
| Push to `master` | Full rebuild |
| Weekly (Monday) | Scheduled rebuild keeps the data fresh |
| Manual (`workflow_dispatch`) | Run button in the Actions tab |

On each run, Actions:

1. Installs dependencies with `uv`
2. Downloads the raw parquet data
3. Runs `dbt build` with the committed CI profile (`prod` target)
4. Publishes `prod.duckdb` as a GitHub Release asset

The badge at the top of this README links to the latest runs.

## 🦆 Query the Warehouse

No clone needed. [Install DuckDB](https://duckdb.org/docs/installation/) (`winget install DuckDB.cli` on Windows), then in a `duckdb` session:

```sql
INSTALL httpfs;
LOAD httpfs;

ATTACH 'https://github.com/koustubhprem/dbt-duckdb-pipeline/releases/download/warehouse/prod.duckdb' AS jobs;
USE jobs;
SHOW TABLES;

SELECT * FROM jobs_per_month;
```

## 📖 Docs

Generated with `dbt docs generate` and published to GitHub Pages:

→ [koustubhprem.github.io/dbt-duckdb-pipeline](https://koustubhprem.github.io/dbt-duckdb-pipeline/)

The site shows:

- The full lineage graph (sources → models → marts)
- Model and column descriptions from the YAML
- Which columns are tested

## 💻 Run It Yourself

```bash
uv sync
uv run python scripts/download_data.py
cd analytics && uv run dbt build
```

To view the docs locally:

```bash
uv run dbt docs generate
uv run dbt docs serve
```

## 📁 Project Layout

```
.
├── .github/workflows/dbt_build.yml   # CI: build, test, publish
├── ci/profiles.yml                   # prod DuckDB target for Actions
├── data/                             # raw data + warehouses (gitignored; CI regenerates)
├── docs/                             # dbt docs site (GitHub Pages)
├── analytics/
│   ├── dbt_project.yml
│   └── models/                       # sources, staging, marts, schema.yml
└── scripts/download_data.py          # fetches raw parquet before build
```

Built as part of the [dbt for Data Analytics & Engineering course](https://www.lukebarousse.com/) (Project 1), using real job postings data scraped daily.