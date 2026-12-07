{{config(materialized="table")}}
with ref_date as (
    select max(invoice_date) as ref_date from {{ ref('fct_invoices')}}
),
scored  as (
    select
    c.customer_id,
    c.first_invoice_date,
    c.last_invoice_date,
    c.invoice_count,
    c.total_revenue,
    date_diff('day',c.last_invoice_date, r.ref_date) as days_since_last_order,
    ntile(5) over (order by date_diff('day',c.last_invoice_date, r.ref_date) desc) as r_score,
    ntile(5) over (order by c.invoice_count) as f_score,
    ntile(5) over (order by c.total_revenue ) as m_score
    from {{ ref('mart_customer_summary')}} c 
    cross join ref_date r 
)
select 
*,
case when r_score>=4 and f_score>=4 and m_score>=4 then 'Big whales'
 when r_score>=4 and m_score>=4 then 'Recent big spenders'
 when r_score>=3 and m_score>=4 and f_score>=3 then 'Loyal customers'
 when r_score>=2 and f_score>=3 and m_score>=3 then 'Potential loyalists'
 when r_score>=4 then 'Recent'
 when r_score<=2 and f_score>=3 then 'At risk'
 when r_score <= 2 then 'Lost'
 else 'Others' end as customer_segment
from scored