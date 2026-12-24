-- Intermediate: обогащаем поездки зонами, длительностью, скоростью,
-- долей чаевых и правилами качества. Модель инкрементальная: при появлении
-- нового файла в data/raw в таблицу попадают только поездки с новым trip_id.
{{ config(
    materialized='incremental',
    unique_key='trip_id',
    incremental_strategy='delete+insert',
    on_schema_change='sync_all_columns'
) }}

with source_trips as (
    select
        trip_id,
        vendor_id,
        pickup_datetime,
        dropoff_datetime,
        passenger_count,
        trip_distance,
        ratecode_id,
        ratecode_name,
        store_and_fwd_flag,
        pickup_location_id,
        dropoff_location_id,
        payment_type_id,
        payment_type,
        fare_amount,
        extra,
        mta_tax,
        tip_amount,
        tolls_amount,
        improvement_surcharge,
        total_amount,
        congestion_surcharge,
        airport_fee,
        cbd_congestion_fee,
        request_source
    from {{ ref('stg_trips') }}
    {% if is_incremental() %}
    -- Anti-join вместо MAX(pickup_datetime): в сыром файле есть поездки
    -- вне месяца (2008 и август 2026), поэтому водяной знак по времени
    -- пропустил бы часть новых строк. Здесь отбираются только новые trip_id.
    where trip_id not in (select trip_id from {{ this }})
    {% endif %}
),

zones as (
    select
        location_id,
        borough,
        zone,
        service_zone
    from {{ ref('stg_zones') }}
),

period as (
    select
        cast('{{ var("period_start") }}' as timestamp) as period_start,
        cast('{{ var("period_end") }}' as timestamp) as period_end
),

joined as (
    select
        t.trip_id,
        t.vendor_id,
        t.pickup_datetime,
        t.dropoff_datetime,
        cast(t.pickup_datetime as date) as pickup_date,
        cast(extract(hour from t.pickup_datetime) as integer) as pickup_hour,
        cast(isodow(t.pickup_datetime) as integer) as pickup_day_of_week,
        dayname(t.pickup_datetime) as pickup_day_name,
        t.passenger_count,
        t.trip_distance,
        t.pickup_location_id,
        pu.borough as pickup_borough,
        pu.zone as pickup_zone,
        pu.service_zone as pickup_service_zone,
        t.dropoff_location_id,
        do_zone.borough as dropoff_borough,
        do_zone.zone as dropoff_zone,
        do_zone.service_zone as dropoff_service_zone,
        t.ratecode_id,
        t.ratecode_name,
        t.store_and_fwd_flag,
        t.payment_type_id,
        t.payment_type,
        t.fare_amount,
        t.extra,
        t.mta_tax,
        t.tip_amount,
        t.tolls_amount,
        t.improvement_surcharge,
        t.total_amount,
        t.congestion_surcharge,
        t.airport_fee,
        t.cbd_congestion_fee,
        t.request_source,
        date_diff('second', t.pickup_datetime, t.dropoff_datetime) / 60.0
            as trip_duration_minutes,
        p.period_start,
        p.period_end
    from source_trips as t
    left join zones as pu
        on t.pickup_location_id = pu.location_id
    left join zones as do_zone
        on t.dropoff_location_id = do_zone.location_id
    cross join period as p
),

calculated as (
    select
        *,
        case
            when trip_duration_minutes > 0
                then trip_distance / (trip_duration_minutes / 60.0)
        end as avg_speed_mph,
        case
            when total_amount > 0 then tip_amount / total_amount
        end as tip_share,
        case
            when trip_duration_minutes < 1 then 'duration_lt_1_min'
        end as reason_duration_short,
        case
            when trip_duration_minutes > 1440 then 'duration_gt_24h'
        end as reason_duration_long,
        case
            when trip_distance = 0 then 'distance_zero'
        end as reason_distance_zero,
        case
            when trip_distance >= 200 then 'distance_gte_200_miles'
        end as reason_distance_long,
        case
            when total_amount < 0 then 'negative_total_amount'
        end as reason_negative_total,
        case
            when pickup_datetime < period_start or pickup_datetime >= period_end
                then 'pickup_outside_period'
        end as reason_outside_period
    from joined
),

with_reasons as (
    select
        *,
        list_filter(
            [
                reason_duration_short,
                reason_duration_long,
                reason_distance_zero,
                reason_distance_long,
                reason_negative_total,
                reason_outside_period
            ],
            lambda reason: reason is not null
        ) as anomaly_reasons
    from calculated
)

select
    trip_id,
    vendor_id,
    pickup_datetime,
    dropoff_datetime,
    pickup_date,
    pickup_hour,
    pickup_day_of_week,
    pickup_day_name,
    passenger_count,
    trip_distance,
    pickup_location_id,
    pickup_borough,
    pickup_zone,
    pickup_service_zone,
    dropoff_location_id,
    dropoff_borough,
    dropoff_zone,
    dropoff_service_zone,
    ratecode_id,
    ratecode_name,
    store_and_fwd_flag,
    payment_type_id,
    payment_type,
    fare_amount,
    extra,
    mta_tax,
    tip_amount,
    tolls_amount,
    improvement_surcharge,
    total_amount,
    congestion_surcharge,
    airport_fee,
    cbd_congestion_fee,
    request_source,
    trip_duration_minutes,
    avg_speed_mph,
    tip_share,
    anomaly_reasons,
    len(anomaly_reasons) > 0 as is_anomaly
from with_reasons
