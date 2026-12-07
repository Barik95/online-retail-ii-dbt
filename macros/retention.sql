{% macro retention_columns(max_period) -%}
{%- set ns = namespace(first=true) -%}
{%- for p in range(0, max_period + 1) %}
    {%- if not ns.first %},{% endif %}
    {%- set ns.first = false %}
    count(distinct case when months_since_first_order = {{ p }} then customer_id end) as m{{ p }}
{%- endfor %}
{%- endmacro %}