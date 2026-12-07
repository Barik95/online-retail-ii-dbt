-- No later month can have more active customers than the cohort started with.
select *
from {{ ref('mart_cohort_retention') }}
where m1 > cohort_size
   or m2 > cohort_size
   or m3 > cohort_size
   or m4 > cohort_size
   or m5 > cohort_size
   or m6 > cohort_size
