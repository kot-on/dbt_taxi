-- Intermediate: «карантин» аномальных поездок. Строки не удаляются
-- из int_trips_enriched — здесь они явно перечислены с причиной,
-- чтобы качество данных можно было проверять и объяснять.
{{ config(materialized='view') }}

select
    trip_id,
    pickup_datetime,
    dropoff_datetime,
    pickup_date,
    pickup_location_id,
    pickup_borough,
    pickup_zone,
    dropoff_location_id,
    dropoff_borough,
    dropoff_zone,
    trip_distance,
    trip_duration_minutes,
    total_amount,
    payment_type,
    anomaly_reasons,
    array_to_string(anomaly_reasons, ', ') as rejection_reason
from {{ ref('int_trips_enriched') }}
where is_anomaly
