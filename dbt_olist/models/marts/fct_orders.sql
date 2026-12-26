{{
    config(
        partition_by={
            "field": "purchased_at",
            "data_type": "timestamp",
            "granularity": "day"
        },
        cluster_by=["order_status", "customer_unique_id"]
    )
}}

SELECT
    o.order_id,
    c.customer_unique_id,
    o.order_status,
    o.purchased_at,
    o.delivered_at,
    o.estimated_delivery_at,
    COALESCE(i.total_items_count, 0) AS total_items_count,
    COALESCE(i.total_products_value, 0) AS total_products_value,
    COALESCE(i.total_freight_value, 0) AS total_freight_value,
    COALESCE(p.total_payment_value, 0) AS total_payment_value,
    p.credit_card_amount,
    p.boleto_amount,
    p.max_installments,
    TIMESTAMP_DIFF(o.delivered_at, o.purchased_at, DAY) AS delivery_days,
    CASE
        WHEN o.delivered_at > o.estimated_delivery_at THEN TRUE
        ELSE FALSE
    END AS is_late_delivery
FROM {{ ref('stg_orders') }} o
LEFT JOIN {{ ref('stg_customers') }} c
    ON o.customer_id = c.customer_id
LEFT JOIN {{ ref('int_order_items_enriched') }} i
    ON o.order_id = i.order_id
LEFT JOIN {{ ref('int_orders_payments_pivoted') }} p
    ON o.order_id = p.order_id
