{{config(materialized="table")}}
with base as (
select 
    customer_id,
    max(country) as country,
    min(invoice_date) as first_invoice_date,
    max(invoice_date) as last_invoice_date,
    sum(line_count) as total_lines , -- to calculate the different products brought by the customer
    count(*) as invoice_count, -- to calculate frequency
    sum(revenue) as total_revenue,
    sum(total_quantity) as total_quantity,
    --date_diff('day', min(invoice_date), max(invoice_date))/nullif(count(*) -1,0) as average_days_between_orders
    date_diff('day', min(invoice_date), max(invoice_date)) as span_days
    from {{ ref('fct_invoices') }}
    group by customer_id),
    averages as (
        select 
        *,
        {{safe_divide('total_revenue', 'invoice_count')}} as average_order_value,
        {{safe_divide('total_quantity', 'total_lines')}} as average_units_per_line,
        {{safe_divide('span_days', 'invoice_count - 1')}} as average_days_between_orders
        from base
    ),
    thresholds as (
    select
        approx_quantile(average_order_value, 0.80) as aov_p80,
        approx_quantile(average_units_per_line, 0.75) as units_p75,
        approx_quantile(average_units_per_line, 0.90) as units_p90
    from averages
)
    select a.*,
    case 
    when ntile(4) over(order by average_order_value) = 1 then 'Small'
    when ntile(4) over(order by average_order_value) = 2 then 'Medium'
    when ntile(4) over(order by average_order_value) = 3 then 'Large'
    else 'Extra Large' end as size_tier,
    case 
    when average_units_per_line > t.units_p90 then 'Wholesaler'
    when average_units_per_line> t.units_p75 and average_order_value>t.aov_p80 then 'Wholesaler'
    else 'Retail customer' end as customer_type
    from averages a 
    cross join thresholds t