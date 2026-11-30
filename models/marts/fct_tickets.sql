{{ config(materialized='table') }}

-- Grain: one row per support ticket.
-- Thin by design: all derivations live in int_tickets_enriched.

select
    ticket_id,
    account_id,          -- FK to dim_account
    opened_date,         -- FK to dim_date
    closed_date,         -- FK to dim_date (NULL while the ticket is open)
    opened_at,
    closed_at,
    priority,
    priority_rank,
    category,
    ticket_status,
    is_closed,
    resolution_hours,    -- additive only across closed tickets; average for SLA
    1 as ticket_count
from {{ ref('int_tickets_enriched') }}
