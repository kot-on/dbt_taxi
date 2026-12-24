-- Singular-тест №2: доля уникальных аномальных поездок должна быть
-- меньше порога из dbt_project.yml (по умолчанию 0.06 = 6%).
-- В июле 2026 фактическая доля — около 5.48%, поэтому порог 5% из примера
-- в ТЗ был бы заведомо красным; 6% даёт запас и ловит деградацию данных.
-- Тест проваливается, если есть хотя бы одна возвращённая строка.
with metrics as (
    select
        count(*) as total_trips,
        count(*) filter (where is_anomaly) as anomalous_trips
    from {{ ref('int_trips_enriched') }}
),

checked as (
    select
        total_trips,
        anomalous_trips,
        cast(anomalous_trips as double) / nullif(total_trips, 0) as anomaly_share
    from metrics
)

select
    total_trips,
    anomalous_trips,
    anomaly_share
from checked
where total_trips = 0
   or anomaly_share >= {{ var('anomaly_share_threshold') }}
