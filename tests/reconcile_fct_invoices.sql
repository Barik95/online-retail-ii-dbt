-- fct_invoices should equal product revenue from the raw data:
-- cancellations, non-positive quantities and prices, guest orders and
-- non-product codes (postage, fees, adjustments) are excluded.
with expected as (
    select
        count(distinct "Invoice") as invoices,
        sum(cast("Quantity" as integer) * cast("Price" as decimal(10,2))) as revenue
    from {{ source('retail', 'online_retail') }}
    where lower(left(cast("Invoice" as varchar), 1)) <> 'c'
      and cast("Quantity" as integer) > 0
      and cast("Price" as decimal(10,2)) > 0
      and "Customer ID" is not null
      and cast("StockCode" as varchar) not in {{ non_product_codes() }}
),
actual as (
    select
        count(distinct invoice_no) as invoices,
        coalesce(sum(revenue), 0) as revenue
    from {{ ref('fct_invoices') }}
)
select *
from expected
cross join actual
where expected.invoices <> actual.invoices
   or abs(expected.revenue - actual.revenue) > 0.01
