-- Business rule: a ticket's status and its closed_at timestamp must agree,
-- and a ticket cannot be closed before it was opened.
--   closed/resolved  -> closed_at must exist
--   open             -> closed_at must be NULL
--   closed_at        -> must be on or after opened_at
--
-- WHY: resolution_hours (closed_at - opened_at) is the support SLA metric, and it
-- only works if status and closed_at agree: closed tickets need an end time, open
-- tickets cannot have one, and the end cannot come before the start. Status and
-- closed_at are two sources of the same truth; if they disagree, one of them is wrong.
-- (Think of a stopwatch: stopped must show a time, running cannot show a final time,
-- and the final time cannot be before you pressed start.)
--
-- BREAKS: a closed ticket with no closed_at drops out of the average, so real work
-- disappears; an open ticket that kept an old closed_at (e.g. reopened) is counted as
-- resolved; a closed_at before opened_at creates a negative duration. All three push
-- the average resolution time in fct_tickets away from reality, usually making
-- support look faster than it is, which can lead a manager to under-staff the team.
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
