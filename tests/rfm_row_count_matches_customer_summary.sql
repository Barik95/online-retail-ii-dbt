-- mart_rfm should have exactly one row per customer in mart_customer_summary.
select rfm.n as rfm_rows, cs.n as summary_rows
from (select count(*) as n from {{ ref('mart_rfm') }}) rfm
cross join (select count(*) as n from {{ ref('mart_customer_summary') }}) cs
where rfm.n <> cs.n
