{{ config(materialized="table") }}

with latest_product_info as (
    select 
        stock_code,
        description as product_description,
        price as latest_price
    from {{ ref('stg_order_lines') }}
    where is_product = true
    qualify row_number() over (
        partition by stock_code 
        order by invoice_date desc
    ) = 1
),

top_country_product as (
    select 
        stock_code,
        country as top_country,
        sum(quantity) as top_country_units_sold
    from {{ ref('stg_order_lines') }}
    where is_product = true
    group by stock_code, country
    qualify row_number() over (
        partition by stock_code 
        order by sum(quantity) desc
    ) = 1
),

product_sales_totals as (
    select 
        stock_code,
        count(*) as lifetime_order_lines,
        sum(quantity) as lifetime_units_sold
    from {{ ref('stg_order_lines') }}
    where is_product = true
    group by stock_code
)

select 
    p.stock_code as product_id,
    p.product_description,
    p.latest_price,
    t.top_country,
    t.top_country_units_sold,
    o.lifetime_order_lines,
    o.lifetime_units_sold
from latest_product_info p 
left join top_country_product t using (stock_code)
left join product_sales_totals o using (stock_code)
