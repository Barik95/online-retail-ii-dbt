select
    cast(Invoice as varchar) as invoice_no,
    cast(StockCode as varchar) as stock_code,
    cast(Description as varchar) as description,
    cast(Quantity as int) as quantity,
    cast(InvoiceDate as timestamp) as invoice_date,
    cast(Price as decimal(10,2)) as price,
    cast("Customer ID" as bigint) as customer_id,
    cast(Country as varchar) as country,
    {{is_product('StockCode')}} as is_product
from {{ source('retail', 'online_retail') }}
where left(Invoice, 1) <> 'C'
  and Quantity > 0