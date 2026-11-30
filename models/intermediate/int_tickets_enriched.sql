-- Grain: one row per ticket (same as stg_tickets).
-- Reshaping: derive closure flag, resolution time, calendar dates and a
-- sortable priority rank, so the fact table only has to select columns.

with tickets as (

    select * from {{ ref('stg_tickets') }}

)

select
    ticket_id,
    account_id,
    opened_at,
    closed_at,
    cast(opened_at as date)                                     as opened_date,
    cast(closed_at as date)                                     as closed_date,
    priority,
    case priority
        when 'urgent' then 1
        when 'high'   then 2
        when 'medium' then 3
        when 'low'    then 4
    end                                                         as priority_rank,
    category,
    ticket_status,
    case
        when ticket_status in ('closed', 'resolved') then true
        else false
    end                                                         as is_closed,
    case
        when closed_at is not null
        then {{ dbt.datediff('opened_at', 'closed_at', 'hour') }}
    end                                                         as resolution_hours
from tickets
