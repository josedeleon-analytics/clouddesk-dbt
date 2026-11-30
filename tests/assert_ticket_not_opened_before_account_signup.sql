{{ config(severity='warn') }}

-- Business rule: an account cannot raise a support ticket before it signed up.
--
-- WHY: opened_date and signup_date are two sources that must agree in order: you
-- cannot be a customer asking for help before you are a customer (same idea as the
-- stopwatch: it cannot stop before it starts).
--
-- BREAKS: a ticket dated before signup gives a negative customer age, so it lands
-- in the wrong onboarding bucket ("tickets in the first 90 days"). It also means the
-- ticket has the wrong account_id or the account has the wrong signup_date.
--
-- Severity = warn: profiling found 6 such tickets in this extract. They are real
-- source defects to report upstream, not something to hide, so the test flags them
-- on every run without blocking the build.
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
