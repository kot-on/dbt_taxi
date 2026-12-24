-- Singular-тест №1: в витрине не должно быть дней с нулевой выручкой
-- (и дней без валидных поездок). Тест проваливается, если запрос вернул
-- хотя бы одну строку.
with bad_days as (
    select
        pickup_date,
        trip_count,
        total_revenue
    from {{ ref('mart_daily_revenue') }}
    where trip_count = 0
       or total_revenue <= 0
)

select *
from bad_days
