SELECT
    p.product_id,
    COALESCE(t.product_category_name_english, 'uncategorized') AS category_name_english,
    SAFE_CAST(p.product_weight_g AS NUMERIC) AS product_weight_g,
    SAFE_CAST(p.product_length_cm AS NUMERIC) AS product_length_cm,
    SAFE_CAST(p.product_height_cm AS NUMERIC) AS product_height_cm,
    SAFE_CAST(p.product_width_cm AS NUMERIC) AS product_width_cm
FROM {{ source('raw_olist', 'products') }} p
LEFT JOIN {{ source('raw_olist', 'product_category_name_translation') }} t
    ON p.product_category_name = t.product_category_name
