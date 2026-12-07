-- A higher f_score must never cover fewer orders than a lower one.
-- Fails if any score bucket's smallest invoice_count is below the
-- previous bucket's largest invoice_count.
with buckets as (
    select
        f_score,
        min(invoice_count) as min_value,
        max(invoice_count) as max_value
    from {{ ref('mart_rfm') }}
    group by f_score
),
ordered as (
    select
        f_score,
        min_value,
        lag(max_value) over (order by f_score) as prev_max_value
    from buckets
)
select *
from ordered
where min_value < prev_max_value
