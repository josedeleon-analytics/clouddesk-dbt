-- Grain: one row per support ticket.
-- Cleaning only: normalise priority/status casing, cast timestamps.
-- closed_at stays NULL for open tickets on purpose (not a defect).

with source as (

    select * from {{ source('raw', 'tickets') }}

)

select
    cast(ticket_id  as {{ dbt.type_int() }})                                     as ticket_id,
    cast(account_id as {{ dbt.type_int() }})                                     as account_id,
    cast(opened_at  as {{ dbt.type_timestamp() }})                               as opened_at,
    cast(nullif(trim(cast(closed_at as {{ dbt.type_string() }})), '')
         as {{ dbt.type_timestamp() }})                                          as closed_at,
    lower(trim(cast(priority as {{ dbt.type_string() }})))                       as priority,
    trim(cast(category as {{ dbt.type_string() }}))                              as category,
    lower(trim(cast(status   as {{ dbt.type_string() }})))                       as ticket_status,
    cast(updated_at as {{ dbt.type_timestamp() }})                               as updated_at
from source
