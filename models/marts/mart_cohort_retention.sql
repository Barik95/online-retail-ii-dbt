{{config(materialized="table")}}
with activity as (select
    customer_id,
    cohort_month,
    invoice_month,
    date_diff('month', cohort_month, invoice_month) as months_since_first_order
    from {{ ref('fct_invoices') }}
),
cohort_size as (
    select 
    cohort_month, 
    count(distinct customer_id) as cohort_size
    from activity
    where months_since_first_order = 0
    group by cohort_month
)
select 
    a.cohort_month,
    c.cohort_size,
    {{ retention_columns(6) }}
from activity a
left join cohort_size c on a.cohort_month = c.cohort_month
where a.cohort_month <= (select max(invoice_month) - interval '6 months' from {{ ref('fct_invoices') }})
group by a.cohort_month, c.cohort_size
order by a.cohort_month