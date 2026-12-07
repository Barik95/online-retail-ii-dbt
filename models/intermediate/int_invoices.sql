{{ config(materialized='view') }}
select 
    invoice_no,
    max(customer_id) as customer_id,
    max(country) as country,
    min(invoice_date) as invoice_date,
    count(*) as line_count,
    sum(quantity) as total_quantity,
    sum(quantity * price) as revenue
    from {{ ref('stg_order_lines')}}
    where quantity > 0 
    and is_product = true
    and price > 0
    and lower(left(invoice_no, 1)) != 'c' -- remove cancelled orders
    group by invoice_no
