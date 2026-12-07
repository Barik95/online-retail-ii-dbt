{{ config (materialized="table") }}
select 
    invoice_no,
    customer_id,
    country,
    invoice_date,
    date_trunc('month', invoice_date) as invoice_month,
    min(date_trunc('month',invoice_date)) over (partition by customer_id ) as cohort_month, --to create cohorts
    row_number() over (partition by customer_id order by invoice_date) = 1 as is_first_invoice, --to check repeat_customer_orders
    date_diff('day',lag(invoice_date) over (partition by customer_id order by invoice_date), invoice_date) as days_since_last_order, --to check recency of orders
    line_count,
    total_quantity,
    revenue
from {{ ref('int_invoices')}}
where customer_id is not null