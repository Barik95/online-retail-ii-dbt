-- A higher m_score must never cover less revenue than a lower one.
with buckets as (
    select
        m_score,
        min(total_revenue) as min_value,
        max(total_revenue) as max_value
    from {{ ref('mart_rfm') }}
    group by m_score
),
ordered as (
    select
        m_score,
        min_value,
        lag(max_value) over (order by m_score) as prev_max_value
    from buckets
)
select *
from ordered
where min_value < prev_max_value
