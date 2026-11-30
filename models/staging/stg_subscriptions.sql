-- Grain: one row per subscription.
-- Cleaning only: lowercase status/plan, cast types, and turn the 99999 MRR
-- placeholder into NULL so it can never be summed as real revenue.

with source as (

    select * from {{ source('raw', 'subscriptions') }}

)

select
    cast(subscription_id as {{ dbt.type_int() }})                 as subscription_id,
    cast(account_id      as {{ dbt.type_int() }})                 as account_id,
    lower(trim(cast(plan   as {{ dbt.type_string() }})))          as plan_name,
    cast(seats as {{ dbt.type_int() }})                           as seat_count,
    case
        when cast(mrr as {{ dbt.type_int() }}) = 99999 then null
        else cast(mrr as {{ dbt.type_int() }})
    end                                                           as mrr_amount,
    case
        when cast(mrr as {{ dbt.type_int() }}) = 99999 then true
        else false
    end                                                           as is_mrr_placeholder,
    lower(trim(cast(status as {{ dbt.type_string() }})))          as subscription_status,
    cast(started_at as date)                                      as started_date,
    cast(updated_at as {{ dbt.type_timestamp() }})                as updated_at
from source
