-- Every customer in a cohort orders in month zero by definition.
select cohort_month, cohort_size, m0
from {{ ref('mart_cohort_retention') }}
where m0 <> cohort_size
