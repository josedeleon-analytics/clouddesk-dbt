-- Rule: in the SCD Type 2 snapshot, each subscription has exactly ONE current row
-- (dbt_valid_to IS NULL).
--
-- WHY: any "which plan is this subscription on today" query filters on
-- dbt_valid_to IS NULL, so there can only be one answer per subscription.
--
-- BREAKS: if the unique_key repeats (like two people identified only by the same
-- name), the snapshot leaves two current rows, so that subscription's MRR and seats
-- are counted twice in every current-state report built on the snapshot.
-- Returns failing rows; zero rows = pass.

select
    subscription_id,
    count(*) as current_versions
from {{ ref('snap_subscriptions') }}
where dbt_valid_to is null
group by subscription_id
having count(*) > 1
