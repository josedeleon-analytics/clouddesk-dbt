-- Grain: one row per account.
-- Reshaping: subscriptions (many per account) and users (many per account)
-- are aggregated to account grain BEFORE joining, so the join cannot fan out.

with accounts as (

    select * from {{ ref('stg_accounts') }}

),

subscription_rollup as (

    select
        account_id,
        count(*)                                                                    as total_subscriptions,
        sum(case when subscription_status = 'active' then 1 else 0 end)             as active_subscriptions,
        sum(case when subscription_status = 'active' then seat_count else 0 end)    as active_seats,
        sum(case when subscription_status = 'active' then mrr_amount end)           as active_mrr,
        sum(case when subscription_status = 'active' and mrr_amount is null
                 then 1 else 0 end)                                                 as active_subs_missing_mrr
    from {{ ref('stg_subscriptions') }}
    group by account_id

),

user_rollup as (

    select
        account_id,
        count(*)                                                       as user_count,
        sum(case when user_role = 'admin' then 1 else 0 end)           as admin_count,
        max(last_login_date)                                           as last_user_login_date
    from {{ ref('stg_users') }}
    group by account_id

)

select
    a.account_id,
    a.company_name,
    a.industry,
    a.region,
    a.signup_date,
    coalesce(s.total_subscriptions, 0)        as total_subscriptions,
    coalesce(s.active_subscriptions, 0)       as active_subscriptions,
    coalesce(s.active_seats, 0)               as active_seats,
    s.active_mrr                              as active_mrr,
    coalesce(s.active_subs_missing_mrr, 0)    as active_subs_missing_mrr,
    case
        when coalesce(s.active_subscriptions, 0) > 0 then 'active'
        when coalesce(s.total_subscriptions, 0)  > 0 then 'churned'
        else 'no_subscription'
    end                                       as customer_status,
    coalesce(u.user_count, 0)                 as user_count,
    coalesce(u.admin_count, 0)                as admin_count,
    u.last_user_login_date
from accounts a
left join subscription_rollup s on a.account_id = s.account_id
left join user_rollup         u on a.account_id = u.account_id
