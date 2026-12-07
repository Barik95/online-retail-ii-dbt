-- A pair can't appear on more invoices than either product alone,
-- so both shares must stay between 0 and 1.
select *
from {{ ref('mart_product_pairs') }}
where share_of_a_bought_with_b > 1
   or share_of_b_bought_with_a > 1
   or share_of_a_bought_with_b < 0
   or share_of_b_bought_with_a < 0
