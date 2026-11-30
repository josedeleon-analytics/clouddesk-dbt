# Tests and annotations

Coverage is concentrated where this pipeline is fragile: the casing-inconsistent status/priority/role
columns, the `NA` region value, the join keys that feed the star schema, and the grain of each
aggregated model. The same annotations live in the `.yml` files next to each test.

## Required test types (one example of each)

| Type | Test | Why it matters here | What breaks downstream if it fails |
|---|---|---|---|
| unique | `dim_account.account_id` | Primary key that `fct_tickets` joins to | Join fans out; that account's tickets are double-counted in every dashboard |
| not_null | `stg_tickets.opened_at` | Start of `resolution_hours` and source of `opened_date` | Ticket gets NULL resolution time and no date, so it vanishes from every time-series chart via `dim_date` |
| accepted_values | `stg_subscriptions.subscription_status` in (active, churned) | Raw mixes `active`/`Active`; rollup only counts `= 'active'` | Active MRR and seats in `dim_account` drop; accounts mislabelled `churned` |
| relationships | `fct_tickets.account_id` -> `dim_account.account_id` | Main star-schema join | Orphan tickets lose industry/region; "tickets by industry" stops adding up to total tickets |
| custom SQL | `assert_ticket_closure_is_consistent` | Status and `closed_at` must agree; `closed_at >= opened_at` | `resolution_hours` (SLA metric) loses closed tickets, counts reopened ones as resolved, or gets negative durations that make support look faster |

## Full inventory

### Staging
| Column | Tests | Breaks if it fails |
|---|---|---|
| stg_accounts.account_id | unique, not_null | Duplicate account rows in `dim_account`; tickets double-counted or dropped from region/industry reports |
| stg_accounts.region | accepted_values (no `Unknown`) | If `NA` is read as NULL, all North American accounts (28%) disappear from "tickets by region" silently |
| stg_subscriptions.subscription_id | unique, not_null | Snapshot `unique_key` breaks: false versions, two current rows, or untracked history |
| stg_subscriptions.account_id | relationships -> stg_accounts | Orphan subscription dropped from rollup; MRR understated in `dim_account` |
| stg_subscriptions.subscription_status | accepted_values | Active MRR/seats understated; wrong `customer_status` |
| stg_users.user_id | unique | `user_count` / `admin_count` inflated |
| stg_users.user_role | accepted_values | ~74 `Admin` users missed; `admin_count` roughly halved |
| stg_tickets.ticket_id | unique, not_null | Ticket counted twice; SLA average double-weighted |
| stg_tickets.account_id | relationships -> stg_accounts | Orphan tickets missing from account/industry/region views |
| stg_tickets.opened_at | not_null | NULL resolution time; ticket missing from time-series |
| stg_tickets.priority | accepted_values | `High` and `high` split into two bars; unknown values get NULL `priority_rank` |
| stg_tickets.ticket_status | accepted_values | Uncleaned `Closed` treated as open; backlog inflated |

### Intermediate
| Column | Tests | Breaks if it fails |
|---|---|---|
| int_accounts_rollup.account_id | unique | Catches fan-out from the two one-to-many joins before it inflates every `dim_account` measure |

### Marts
| Column | Tests | Breaks if it fails |
|---|---|---|
| fct_tickets.ticket_id | unique, not_null | Grain violated; `ticket_count` and SLA wrong |
| fct_tickets.account_id | relationships -> dim_account | Segment totals stop reconciling to overall total |
| fct_tickets.opened_date | not_null, relationships -> dim_date | Tickets dropped from monthly/quarterly charts |
| dim_account.account_id | unique, not_null | Fan-out on the main join |
| dim_account.customer_status | not_null, accepted_values | Accounts fall outside every segment filter |
| dim_date.date_day | unique, not_null | Tickets doubled on duplicated dates |

### Custom SQL tests (`tests/`)
| Test | Severity | Current result | Breaks if it fails |
|---|---|---|---|
| assert_ticket_closure_is_consistent | error | 0 rows (pass) | SLA metric wrong (see above) |
| assert_ticket_not_opened_before_account_signup | warn | **6 rows (warn)** | Negative tenure; tickets land in the wrong onboarding bucket. Real source defect, kept visible |
| assert_one_current_version_per_subscription | error | 0 rows (pass) | Two "current" versions double that subscription's MRR in current-state reports from the snapshot |

### Deliberately NOT tested
- `fct_tickets.closed_at` not_null: would fail on all 170 open tickets and invite someone to "fix" valid data.
- `stg_subscriptions.mrr_amount` not_null: NULL is the intended representation of the 99999 placeholder.
