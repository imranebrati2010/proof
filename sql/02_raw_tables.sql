CREATE TABLE IF NOT EXISTS raw.orders_raw (
    tx_id         TEXT,
    order_ref     TEXT,
    customer_name TEXT,
    email         TEXT,
    phone         TEXT,
    amount        TEXT,
    status        TEXT,
    channel       TEXT,
    updated_at    TEXT,
    loaded_at     TIMESTAMPTZ DEFAULT NOW()
);

TRUNCATE TABLE raw.orders_raw;