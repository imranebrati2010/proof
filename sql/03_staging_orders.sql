CREATE OR REPLACE VIEW staging.orders_staged AS
WITH base AS (
    SELECT
        tx_id,
        NULLIF(TRIM(order_ref), '') AS order_ref,
        NULLIF(TRIM(customer_name), '') AS customer_name,
        NULLIF(LOWER(TRIM(email)), '') AS email_norm,
        phone AS phone_raw,
        REGEXP_REPLACE(COALESCE(phone, ''), '[^0-9]', '', 'g') AS digits,
        TRIM(amount) AS amount_raw,
        REGEXP_REPLACE(TRIM(COALESCE(amount, '')), '[^0-9,.-]', '', 'g') AS amount_cleaned,
        LOWER(TRIM(status)) AS status_norm,
        UPPER(TRIM(channel)) AS channel_norm,
        NULLIF(TRIM(updated_at), '') AS updated_at_raw,
        loaded_at
    FROM raw.orders_raw
),
parsed AS (
    SELECT
        tx_id,
        order_ref,
        customer_name,
        email_norm,
        phone_raw,
        CASE
            WHEN digits = '' THEN NULL
            WHEN digits LIKE '00212%' THEN '212' || SUBSTRING(digits FROM 6)
            WHEN digits LIKE '212%' THEN digits
            WHEN digits LIKE '0%' AND LENGTH(digits) = 10 THEN '212' || SUBSTRING(digits FROM 2)
            ELSE digits
        END AS phone_norm,
        CASE
            WHEN amount_cleaned ~ '^-?[0-9]+(\.[0-9]+)?$'
                THEN amount_cleaned::NUMERIC(12, 2)
            WHEN amount_cleaned ~ '^-?[0-9]+(,[0-9]+)?$'
                THEN REPLACE(amount_cleaned, ',', '.')::NUMERIC(12, 2)
            WHEN amount_cleaned ~ '^-?[0-9]{1,3}(,[0-9]{3})+(\.[0-9]+)?$'
                THEN REPLACE(amount_cleaned, ',', '')::NUMERIC(12, 2)
            ELSE NULL
        END AS amount_num,
        status_norm,
        channel_norm,
        CASE
            WHEN updated_at_raw ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}'
                THEN SUBSTRING(updated_at_raw FROM 1 FOR 19)::TIMESTAMP
            ELSE NULL
        END AS updated_at_ts,
        loaded_at
    FROM base
)
SELECT *
FROM parsed;