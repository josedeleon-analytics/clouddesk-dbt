-- Grain: one row per user.
-- Cleaning only: normalise email and role casing, cast dates.

with source as (

    select * from {{ source('raw', 'users') }}

)

select
    cast(user_id    as {{ dbt.type_int() }})                                    as user_id,
    cast(account_id as {{ dbt.type_int() }})                                    as account_id,
    lower(trim(cast(email as {{ dbt.type_string() }})))                          as email,
    lower(trim(cast(role  as {{ dbt.type_string() }})))                          as user_role,
    cast(created_at as date)                                                     as created_date,
    cast(nullif(trim(cast(last_login as {{ dbt.type_string() }})), '') as date)  as last_login_date,
    cast(updated_at as {{ dbt.type_timestamp() }})                               as updated_at
from source
