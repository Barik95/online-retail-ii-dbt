-- Revenue summed across months should equal revenue in fct_invoices.
with expected as (
    select coalesce(sum(revenue), 0) as revenue from {{ ref('fct_invoices') }}
),
actual as (
    select coalesce(sum(total_revenue), 0) as revenue from {{ ref('mart_monthly_metrics') }}
)
select expected.revenue as fct_revenue, actual.revenue as monthly_revenue
from expected
cross join actual
where abs(expected.revenue - actual.revenue) > 0.01
