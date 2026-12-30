@echo off
setlocal
set PGPASSWORD=imranebrati2010
set PSQL="C:\Program Files\PostgreSQL\19\bin\psql.exe"

%PSQL% -U postgres -d recon_demo -v ON_ERROR_STOP=1 -f sql\02_raw_tables.sql || goto :err
%PSQL% -U postgres -d recon_demo -v ON_ERROR_STOP=1 -c "\copy raw.orders_raw(tx_id,order_ref,customer_name,email,phone,amount,status,channel,updated_at) FROM 'inputs\complex_dedup_orders.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')" || goto :err
%PSQL% -U postgres -d recon_demo -v ON_ERROR_STOP=1 -f sql\03_staging_orders.sql || goto :err
%PSQL% -U postgres -d recon_demo -v ON_ERROR_STOP=1 -f sql\04_audit_and_core.sql || goto :err
%PSQL% -U postgres -d recon_demo -v ON_ERROR_STOP=1 -c "\copy (SELECT * FROM core.orders_clean) TO 'exports\orders_clean.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')" || goto :err

echo Pipeline OK!
pause
exit /b 0

:err
echo Pipeline FAILED!
pause
exit /b 1