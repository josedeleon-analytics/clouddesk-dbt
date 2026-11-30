{{ config(materialized='table') }}

-- Grain: one row per calendar date on which a ticket was opened or closed.
-- Built from the data itself (no package needed).

with ticket_dates as (

    select opened_date as date_day from {{ ref('int_tickets_enriched') }}
    union all
    select closed_date as date_day from {{ ref('int_tickets_enriched') }}
    where closed_date is not null

),

distinct_dates as (

    select distinct date_day from ticket_dates

)

select
    date_day,
    extract(year    from date_day) as year_number,
    extract(quarter from date_day) as quarter_number,
    extract(month   from date_day) as month_number,
    extract(day     from date_day) as day_of_month
from distinct_dates
