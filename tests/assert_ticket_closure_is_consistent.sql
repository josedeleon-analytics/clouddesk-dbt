-- Business rule: a ticket's status and its closed_at timestamp must agree,
-- and a ticket cannot be closed before it was opened.
--   closed/resolved  -> closed_at must exist
--   open             -> closed_at must be NULL
--   closed_at        -> must be on or after opened_at
--
-- Why it matters: fct_tickets.resolution_hours is the support SLA metric.
-- A "closed" ticket with no closed_at silently drops out of the average;
-- an "open" ticket with a closed_at (e.g. reopened tickets that kept their
-- old timestamp) is counted as resolved; a negative duration drags the
-- average resolution time down and makes the team look faster than it is.
-- Returns failing rows; zero rows = pass.

select
    ticket_id,
    ticket_status,
    is_closed,
    opened_at,
    closed_at
from {{ ref('fct_tickets') }}
where (is_closed and closed_at is null)
   or (not is_closed and closed_at is not null)
   or closed_at < opened_at
