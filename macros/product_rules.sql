{% macro non_product_codes() %}
    {{ return(('POST', 'D', 'M', 'BANK CHARGES', 'DOT', 'PADS', 'C2', 'AMAZONFEE', 'B', 'S', 'ADJUST', 'ADJUST2')) }}
{% endmacro %}

{% macro is_product(column) %}
    case when {{ column }} in {{ non_product_codes() }} then false else true end
{% endmacro %}