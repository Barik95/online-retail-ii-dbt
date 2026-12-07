select 1
where (select count(*) from {{ref('fct_invoices')}}) = 0