CREATE TABLE IF NOT EXISTS audit.orders_rejected (
    tx_id         TEXT,
    order_ref     TEXT,
    customer_name TEXT,
    email_norm    TEXT,
    phone_raw     TEXT,
    phone_norm    TEXT,
    amount_num    NUMERIC(12, 2),
    status_norm   TEXT,
    channel_norm  TEXT,
    updated_at_ts TIMESTAMP,
    loaded_at     TIMESTAMPTZ,
    reject_reason TEXT,
    rejected_at   TIMESTAMPTZ DEFAULT NOW()
);

TRUNCATE TABLE audit.orders_rejected;

INSERT INTO audit.orders_rejected (
    tx_id,
    order_ref,
    customer_name,
    email_norm,
    phone_raw,
    phone_norm,
    amount_num,
    status_norm,
    channel_norm,
    updated_at_ts,
    loaded_at,
    reject_reason
)
SELECT
    tx_id,
    order_ref,
    customer_name,
    email_norm,
    phone_raw,
    phone_norm,
    amount_num,
    status_norm,
    channel_norm,
    updated_at_ts,
    loaded_at,
    CASE
        WHEN order_ref IS NULL THEN 'missing_order_ref'
        WHEN amount_num IS NULL OR amount_num <= 0 THEN 'invalid_amount'
        WHEN updated_at_ts IS NULL THEN 'invalid_timestamp'
        WHEN phone_norm IS NOT NULL AND LENGTH(phone_norm) <> 12 THEN 'invalid_phone_length'
        ELSE 'other'
    END AS reject_reason
FROM staging.orders_staged
WHERE order_ref IS NULL
   OR amount_num IS NULL OR amount_num <= 0
   OR updated_at_ts IS NULL
   OR (phone_norm IS NOT NULL AND LENGTH(phone_norm) <> 12);

DROP TABLE IF EXISTS core.orders_clean;

CREATE TABLE core.orders_clean AS
WITH valid_rows AS (
    SELECT *
    FROM staging.orders_staged
    WHERE order_ref IS NOT NULL
      AND amount_num IS NOT NULL AND amount_num > 0
      AND updated_at_ts IS NOT NULL
      AND (phone_norm IS NULL OR LENGTH(phone_norm) = 12)
),
ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY order_ref
            ORDER BY updated_at_ts DESC NULLS LAST, tx_id DESC
        ) AS rn
    FROM valid_rows
)
SELECT
    tx_id,
    order_ref,
    customer_name,
    email_norm,
    phone_raw,
    phone_norm,
    amount_num,
    status_norm,
    channel_norm,
    updated_at_ts,
    loaded_at
FROM ranked
WHERE rn = 1;