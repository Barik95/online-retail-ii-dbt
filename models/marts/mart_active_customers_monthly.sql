{{ config(materialized="table") }}
-- One row per month end. A customer is active if they had at least two orders
-- in the 180 days up to and including that date. The last month stops at the
-- final invoice date in the data, so the partial month is not padded.
with last_date as (
    select max(cast(invoice_date as date)) as max_date from {{ ref('fct_invoices') }}
),
month_ends as (
    select distinct
        least(
            cast(date_trunc('month', invoice_date) + interval 1 month - interval 1 day as date),
            (select max_date from last_date)
        ) as as_of_date
    from {{ ref('fct_invoices') }}
),
window_invoices as (
    select
        m.as_of_date,
        i.customer_id,
        i.invoice_no,
        i.revenue
    from month_ends m
    join {{ ref('fct_invoices') }} i
        on cast(i.invoice_date as date) between m.as_of_date - interval 180 day and m.as_of_date
),
customer_window as (
    select
        as_of_date,
        customer_id,
        count(distinct invoice_no) as orders_180d,
        sum(revenue) as revenue_180d
    from window_invoices
    group by 1, 2
)
select
    as_of_date,
    count(*) filter (where orders_180d >= 2) as active_customers,
    sum(revenue_180d) filter (where orders_180d >= 2) as revenue_from_active_customers,
    sum(revenue_180d) as revenue_180d_all_customers
from customer_window
group by 1
order by 1
