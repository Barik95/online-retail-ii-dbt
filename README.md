# Retail growth analytics (Online Retail II)

A dbt project on the UCI Online Retail II dataset (UK online gift retailer, Dec 2009 to Dec 2011). It turns raw order lines into customer, product and monthly marts, and answers a set of business questions about customers, churn, segments, products and data quality.

## Data

- Source: UCI Machine Learning Repository, Online Retail II (https://archive.ics.uci.edu/dataset/502/online+retail+ii)
- Loaded into DuckDB (`dev.duckdb`) as `raw.online_retail`, declared in `models/staging/sources.yml`.

## Project layout

| Layer | Models | Purpose |
|---|---|---|
| Staging | `stg_order_lines` | Casts columns, removes cancellations (invoices starting with C) and non-positive quantities, flags non-product stock codes with `is_product` |
| Intermediate | `int_invoices` | Invoice-level grouping of product lines only, used by `fct_invoices` |
| Marts | `fct_invoices` | Invoice fact table, one row per invoice |
| Marts | `mart_customer_summary` | One row per customer: orders, revenue, average order value, customer type, size tier |
| Marts | `mart_rfm` | Recency, frequency and monetary scores (1 to 5) and segment labels per customer |
| Marts | `mart_monthly_metrics` | Revenue, orders and average order value per month |
| Marts | `mart_cohort_retention` | Customers retained in each month after their first order (months 0 to 6) |
| Marts | `mart_product_pairs` | Products bought together, with counts, shares and lift |
| Marts | `dim_products` | Product dimension, built from product stock codes only |

Lineage: `stg_order_lines` feeds `int_invoices`, which feeds `fct_invoices`. `mart_customer_summary` is built from `fct_invoices`, and `mart_rfm` from `mart_customer_summary` and `fct_invoices`.

## Lineage (dbt DAG)

Arrows point from the model each box depends on to the model that uses it. Raw data enters from the `online_retail` source on the left and flows to the marts on the right. The semantic layer reads from `fct_invoices` and `mart_active_customers_monthly`.

![dbt lineage DAG](images/lineage.png)

To view the interactive DAG in your browser, run `dbt docs generate` and then `dbt docs serve`.

## Key definitions

- **Non-product codes**: `POST`, `D`, `M`, `BANK CHARGES`, `DOT`, `PADS`, `C2`, `AMAZONFEE`, `B`, `S`, `ADJUST`, `ADJUST2`. They are flagged in staging with `is_product = false`. Every model from `int_invoices` onward uses product lines only, so revenue means product sales. The list lives in one place: `macros/product_rules.sql`.
- **Customer type**: Wholesaler or Retail customer, assigned once on the all-years view of each customer. This keeps the label simple to explain.
- **Size tier**: quartile of average order value (Small, Medium, Large, Extra Large).
- **RFM**: recency is the number of days since the last order, scored so that the most recent customers get 5. Frequency is the number of invoices. Monetary is lifetime revenue, not average order value.
- **Churn**: a customer with no order for 180 days, counted only if their first order was at least 180 days before the last date in the data.
- **Lift**: how much more often two products are bought together than chance. A lift of 1 means no link. Pairs need at least 20 shared invoices, and each product must appear on at least 50 invoices.

## Macros

- `product_rules(column)`: returns the `CASE` expression that flags products, or the list of non-product codes when called with no argument.
- `safe_divide(numerator, denominator)`: division that returns `NULL` instead of an error when the denominator is zero.
- `retention_columns(n)`: generates the month 0 to month n retention columns for the cohort mart.

## Tests

- **Generic tests** in `schema.yml`: `not_null`, `unique`, `accepted_values`, `relationships`, and the custom `non_negative`. The `dbt_utils.unique_combination_of_columns` test is used for product pairs.
- **Singular tests** in `tests/`: reconciliation of revenue between layers, cohort logic, RFM score ordering, row counts, product pair share bounds, and a check that non-product codes are excluded from `dim_products`.
- **Unit tests** in `models/marts/unit_tests.yml`: seven tests with mocked inputs, covering staging filters, first-order flags, customer aggregates, RFM ranking, cohort counts and monthly averages.

## Running the project

```bash
python scripts/load_retail.py path/to/online_retail_II.xlsx  # load raw data into dev.duckdb
dbt deps                      # install dbt_utils
dbt build                     # build models and run their tests
dbt test                      # run tests only
dbt build --select mart_rfm+  # build one model and everything downstream
```

Requirements: dbt-core 1.11 with dbt-duckdb 1.11.

## Business questions

The business questions and their answers are written up in the analysis notebook and the deck outline. Each question uses the marts above, and the notebook shows the query and the result for each one.

## Assumptions

### Data and cleaning
- The data is the UCI Online Retail II dataset, a UK-based gift retailer from 1 December 2009 to 9 December 2011. Results are a historical case study, not current performance.
- Invoices starting with `C` are cancellations and are removed. Lines with quantity of zero or less, or price of zero or less, are removed.
- Revenue is quantity multiplied by price, for product lines only. Postage, bank charges, adjustments and other fee lines are flagged in staging with `is_product = false` and excluded from revenue, average order value and all customer-level metrics. `fct_invoices` reconciles to product revenue in the raw data (`tests/reconcile_fct_invoices.sql`).
- Guest orders (no customer ID) are excluded from `fct_invoices`, so every revenue figure covers known customers only.
- Stock codes such as `DCGS...` are treated as real products, even though some have no description.
- December 2009 and December 2011 are part-months in the data.

### Customers
- Customer type (Wholesaler or Retail customer) uses one all-years label per customer, so each customer has one type. This is a deliberate simplification to make results easy to explain. A customer's type can differ from year to year.
- Size tier is a quartile (ntile 4) of average order value. It is a proxy for basket size and customer type, not a label.
- Average order value is total revenue divided by number of invoices.
- Units per invoice is total quantity divided by number of invoices.

### Retention and churn
- A repeat is a second invoice from the same customer.
- The 90-day repeat share counts only customers whose first order was at least 90 days before the last date in the data. Newer customers have not had time to return, so they are excluded.
- Churn means no order for 180 days. The churn rate counts only customers whose first order was at least 180 days before the last date in the data.
- Cohort retention groups customers by the month of their first order. Months 0 to 6 are shown, and cohorts too recent to have six months of data are excluded.
- The retention versus acquisition budget decision cannot be answered, because the data has no acquisition cost, retention cost or margin.

### RFM segments
- Recency is days since the last order. It is scored with the most recent customers receiving the highest score (5).
- Frequency is the number of invoices. Monetary is lifetime revenue, not average order value.
- Each score is an `ntile(5)` quintile over all customers. Segment rules are applied in the order listed in `mart_rfm`, so the first rule that matches wins.

### Products and basket analysis
- Product models use only rows where `is_product = true`.
- A product pair needs at least 20 shared invoices, and each product must appear on at least 50 invoices.
- Pairs are counted once, with the lower stock code first.
- Product descriptions are the most common description for each stock code.
- Lift is the observed number of shared invoices divided by the number expected by chance. A lift of 1 means no link between the two products.

### Scope
- The business questions and decisions come from the deck outline. The analysis covers only what the dataset contains: no channel, margin or cost data.

## Known limits

- The data covers December 2009 to December 2011 only. Churn results depend on the 180-day rule and the end date of the data.
- Guest orders (no customer ID) are excluded from `fct_invoices`, so revenue covers known customers only.
- Some stock codes have no description, so product names can be missing in `dim_products`.
