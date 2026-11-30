{{ config(severity='warn') }}

-- Business rule: an account cannot raise a support ticket before it signed up.
--
-- Why it matters: "tickets in the first 90 days after signup" (onboarding
-- health) is calculated from fct_tickets.opened_date minus
-- dim_account.signup_date. A ticket dated before signup produces a negative
-- tenure and lands in the wrong onboarding bucket. It also signals a wrong
-- account_id on the ticket or a wrong signup_date on the account.
--
-- Severity = warn: profiling found 6 such tickets in this extract. They are
-- real source defects to report upstream, not something the pipeline should
-- hide, so the test flags them on every run without blocking the build.
-- Returns failing rows; zero rows = pass.

select
    t.ticket_id,
    t.account_id,
    t.opened_date,
    a.signup_date
from {{ ref('fct_tickets') }} t
inner join {{ ref('dim_account') }} a
    on t.account_id = a.account_id
where t.opened_date < a.signup_date
