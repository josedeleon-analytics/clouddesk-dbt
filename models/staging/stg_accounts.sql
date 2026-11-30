-- Grain: one row per account.
-- Cleaning only: trim text, label missing industry, expand region codes, cast dates.
-- NOTE: region 'NA' means North America, NOT a missing value (17 of 60 accounts).
-- Many CSV loaders and pandas read the text 'NA' as NULL, so it is made explicit here.

with source as (

    select * from {{ source('raw', 'accounts') }}

)

select
    cast(account_id as {{ dbt.type_int() }})                                   as account_id,
    trim(cast(company_name as {{ dbt.type_string() }}))                         as company_name,
    coalesce(nullif(trim(cast(industry as {{ dbt.type_string() }})), ''), 'Unknown') as industry,
    case upper(trim(cast(region as {{ dbt.type_string() }})))
        when 'NA'    then 'North America'
        when 'EMEA'  then 'EMEA'
        when 'LATAM' then 'LATAM'
        when 'APAC'  then 'APAC'
        else 'Unknown'
    end                                                                         as region,
    cast(signup_date as date)                                                   as signup_date,
    cast(updated_at  as {{ dbt.type_timestamp() }})                             as updated_at
from source
