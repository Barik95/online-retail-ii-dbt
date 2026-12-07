{{config(materialized="view")}}
select 
 invoice_month, 
 sum(revenue) as total_revenue,
 count(distinct invoice_no) as total_orders,
 count(distinct customer_id) as total_customers,
 sum(total_quantity) as total_units_sold,
 {{safe_divide('sum(revenue)', 'count(distinct invoice_no)')}} as average_order_value
 from {{ ref('fct_invoices')}}
 group by invoice_month