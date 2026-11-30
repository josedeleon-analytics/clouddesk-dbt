{{ config(materialized='table') }}

-- Grain: one row per account (current state, Type 1 attributes).
-- Subscription history lives in the snap_subscriptions snapshot.

select
    account_id,
    company_name,
    industry,
    region,
    signup_date,
    customer_status,
    total_subscriptions,
    active_subscriptions,
    active_seats,
    active_mrr,
    active_subs_missing_mrr,
    user_count,
    admin_count,
    last_user_login_date
from {{ ref('int_accounts_rollup') }}
