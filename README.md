# CloudDesk dbt project (Mini-Project 2)

Three-layer dbt project (staging -> intermediate -> marts) plus an SCD Type 2 snapshot,
built on the CloudDesk B2B SaaS extract (accounts, subscriptions, users, tickets).

## Lineage (DAG)

```
seeds (raw)                staging                 intermediate              marts
-----------                -------                 ------------              -----
raw.accounts      --> stg_accounts      --+--> int_accounts_rollup --> dim_account
raw.subscriptions --> stg_subscriptions --+                                   ^
raw.users         --> stg_users         --+                                   | (FK)
raw.tickets       --> stg_tickets       ----> int_tickets_enriched --+--> fct_tickets
                                                                     +--> dim_date
stg_subscriptions --> snap_subscriptions  (SCD Type 2 snapshot)
```

- `source()` is used ONLY in the four staging models.
- Everything below staging uses `ref()` only. No hardcoded table names anywhere.

## How to run (dbt Cloud)

1. Commit this folder to your project repo (the four CSVs are already in `seeds/`).
2. Run, in this order:
   ```
   dbt seed        # loads the 4 CSVs into <your_schema>_raw
   dbt run         # builds staging views, intermediate views, mart tables
   dbt snapshot    # builds snap_subscriptions (reads stg_subscriptions, so it runs AFTER dbt run)
   dbt test        # runs all tests (one test reads the snapshot, so it runs LAST)
   ```
   Or simply `dbt build`, which does all of the above in DAG order.
3. Take the two required screenshots: the `dbt run` result and the `dbt test` result.

Expected `dbt test` result: everything PASS, plus **1 WARN**
(`assert_ticket_not_opened_before_account_signup`, 6 rows). A warning is not an error,
so the command still completes cleanly. See "Known source defects" below for why.

If your raw tables were already uploaded elsewhere instead of seeded, change the single
`schema:` line in `models/staging/_sources.yml`.

## Design decisions

**Layer boundaries**
- Staging = cleaning only: trim, lower-case, rename, cast, NULL-out placeholders. One model per source table.
- Intermediate = the real reshaping: ticket metrics (is_closed, resolution_hours, priority_rank)
  and an account-grain rollup of subscriptions and users (aggregated BEFORE joining, so no fan-out).
- Marts = thin `select` from intermediate, materialized as tables for BI.

**Snapshot strategy: `check`, not `timestamp`**
- `unique_key = subscription_id`
- `check_cols = plan_name, seat_count, mrr_amount, subscription_status`
- Why: `updated_at` is unreliable in this source. 8 of 70 subscriptions have `updated_at`
  earlier than `started_at`, so "a newer updated_at means a change" cannot be trusted.
- The snapshot reads the cleaned `stg_subscriptions`, so cosmetic changes like `Active` -> `active`
  never create a fake new version.
- Current row = `dbt_valid_to IS NULL`.

**Demo the snapshot capturing a change (optional)**
1. Edit one row in `seeds/subscriptions.csv` (e.g. change subscription 1 from `Business` to `Enterprise`).
2. `dbt seed` -> `dbt snapshot`.
3. Query `snap_subscriptions` for subscription_id = 1: two rows, the old one now has a `dbt_valid_to`.

## Profiling findings that shaped the design

| Finding | Where handled |
|---|---|
| `subscriptions.mrr` = 99999 in 17 of 70 rows (placeholder, not revenue) | stg_subscriptions sets it to NULL + `is_mrr_placeholder` flag |
| `subscriptions.status` mixes `active` / `Active` | lower-cased in staging; accepted_values test |
| `users.role` mixes `admin` / `Admin` | lower-cased in staging; accepted_values test |
| `tickets.priority` mixes `High` / `high` / `URGENT` | lower-cased in staging; accepted_values test |
| `tickets.status` mixes `closed` / `Closed` | lower-cased in staging; accepted_values test |
| `accounts.region` = `NA` means North America, but loaders often read it as NULL | expanded to `North America`; accepted_values test without `Unknown` |
| `accounts.industry` empty for 4 accounts | labelled `Unknown` |
| `tickets.closed_at` NULL for 170 open tickets | valid; no not_null test; consistency checked by custom test |
| `subscriptions.updated_at` earlier than `started_at` (8 rows) | reason for `check` snapshot strategy |

## Known source defects (reported, not hidden)

- 6 tickets are opened before their account's `signup_date`. Flagged every run by a
  `severity: warn` test so they stay visible without blocking the pipeline.
- 4 users have `last_login` before `created_at` (not used in any metric).
