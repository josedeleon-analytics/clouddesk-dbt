-- Rule: in an SCD Type 2 snapshot, each subscription has exactly ONE current
-- row (dbt_valid_to IS NULL).
--
-- Why it matters: any query for "the plan this subscription is on today"
-- filters on dbt_valid_to IS NULL. Two current rows would double that
-- subscription's MRR and seats in every current-state report built on the
-- snapshot. This breaks if the unique_key is wrong or if the source ever
-- delivers the same subscription_id twice.
-- Returns failing rows; zero rows = pass.

select
    subscription_id,
    count(*) as current_versions
from {{ ref('snap_subscriptions') }}
where dbt_valid_to is null
group by subscription_id
having count(*) > 1
