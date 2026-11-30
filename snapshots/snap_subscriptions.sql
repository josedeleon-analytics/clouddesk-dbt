{% snapshot snap_subscriptions %}

{#
    SCD Type 2 history of each subscription's commercial terms.

    Strategy = check (not timestamp), because profiling showed updated_at is
    NOT reliable here: 8 of 70 subscriptions have updated_at earlier than
    started_at, so "latest updated_at" cannot be trusted to signal a change.
    Comparing the actual business columns is the safe choice.

    Reads the CLEANED staging model (not the raw source), so cosmetic noise
    such as 'Active' vs 'active' is normalised first and never creates a
    fake new version.
#}

{{
    config(
        target_schema=target.schema,
        unique_key='subscription_id',
        strategy='check',
        check_cols=['plan_name', 'seat_count', 'mrr_amount', 'subscription_status']
    )
}}

select
    subscription_id,
    account_id,
    plan_name,
    seat_count,
    mrr_amount,
    subscription_status,
    started_date
from {{ ref('stg_subscriptions') }}

{% endsnapshot %}
