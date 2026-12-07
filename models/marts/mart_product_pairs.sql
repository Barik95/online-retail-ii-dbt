with lines as (
    -- Cancellations, non-positive quantities and the non-product codes
    -- are all handled in stg_order_lines.
    select distinct
        invoice_no,
        stock_code
    from {{ ref('stg_order_lines') }}
    where is_product
),

product_counts as (
    select stock_code
    from lines
    group by stock_code
    having count(*) >= 50
),

kept as (
    select l.*
    from lines l
    join product_counts p using (stock_code)
),

total as (
    select count(distinct invoice_no) as n from kept
),

singles as (
    select stock_code, count(*) as invoices
    from kept
    group by stock_code
),

pairs as (
    select
        a.stock_code as product_a,
        b.stock_code as product_b,
        count(*) as together
    from kept a
    join kept b
        on a.invoice_no = b.invoice_no
       and a.stock_code < b.stock_code
    group by 1, 2
    having count(*) >= 20
),

descriptions as (
    select
        StockCode as stock_code,
        mode(Description) as description
    from {{ source('retail', 'online_retail') }}
    group by StockCode
)

select
    p.product_a,
    da.description as product_a_desc,
    p.product_b,
    db.description as product_b_desc,
    p.together,
    sa.invoices as product_a_invoices,
    sb.invoices as product_b_invoices,
    round({{ safe_divide('p.together * 1.0 * t.n', 'sa.invoices * sb.invoices') }}, 2) as lift,
    round(p.together * 1.0 / sa.invoices, 4) as share_of_a_bought_with_b,
    round(p.together * 1.0 / sb.invoices, 4) as share_of_b_bought_with_a
from pairs p
cross join total t
join singles sa on sa.stock_code = p.product_a
join singles sb on sb.stock_code = p.product_b
join descriptions da on da.stock_code = p.product_a
join descriptions db on db.stock_code = p.product_b