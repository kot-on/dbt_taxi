-- Staging: приводим имена и типы сырых полей TLC к единому виду,
-- расшифровываем платёжный код и код тарифа. Бизнес-логики здесь нет.
with source as (
    select *
    from {{ source('raw', 'yellow_trips') }}
),

typed as (
    select
        cast(VendorID as integer) as vendor_id,
        cast(tpep_pickup_datetime as timestamp) as pickup_datetime,
        cast(tpep_dropoff_datetime as timestamp) as dropoff_datetime,
        cast(passenger_count as integer) as passenger_count,
        cast(trip_distance as double) as trip_distance,
        cast(RatecodeID as integer) as ratecode_id,
        case
            when upper(trim(cast(store_and_fwd_flag as varchar))) = 'Y' then true
            when upper(trim(cast(store_and_fwd_flag as varchar))) = 'N' then false
        end as store_and_fwd_flag,
        cast(PULocationID as integer) as pickup_location_id,
        cast(DOLocationID as integer) as dropoff_location_id,
        cast(payment_type as integer) as payment_type_id,
        cast(fare_amount as decimal(12, 2)) as fare_amount,
        cast(extra as decimal(12, 2)) as extra,
        cast(mta_tax as decimal(12, 2)) as mta_tax,
        cast(tip_amount as decimal(12, 2)) as tip_amount,
        cast(tolls_amount as decimal(12, 2)) as tolls_amount,
        cast(improvement_surcharge as decimal(12, 2)) as improvement_surcharge,
        cast(total_amount as decimal(12, 2)) as total_amount,
        cast(congestion_surcharge as decimal(12, 2)) as congestion_surcharge,
        cast(Airport_fee as decimal(12, 2)) as airport_fee,
        cast(cbd_congestion_fee as decimal(12, 2)) as cbd_congestion_fee,
        nullif(trim(cast(request_source as varchar)), '') as request_source
    from source
),

decoded as (
    select
        *,
        -- Data Dictionary TLC: 0 = Flex Fare trip, 1 = Credit card,
        -- 2 = Cash, 3 = No charge, 4 = Dispute, 5 = Unknown, 6 = Voided trip.
        case payment_type_id
            when 0 then 'flex_fare'
            when 1 then 'credit_card'
            when 2 then 'cash'
            when 3 then 'no_charge'
            when 4 then 'dispute'
            when 5 then 'unknown'
            when 6 then 'voided_trip'
            else 'unknown'
        end as payment_type,
        -- Data Dictionary TLC: 1 = Standard rate, 2 = JFK, 3 = Newark,
        -- 4 = Nassau or Westchester, 5 = Negotiated fare, 6 = Group ride,
        -- 99 = Null/unknown. NULL приходит и для Flex Fare.
        case ratecode_id
            when 1 then 'standard_rate'
            when 2 then 'jfk_airport'
            when 3 then 'newark_airport'
            when 4 then 'nassau_westchester'
            when 5 then 'negotiated_fare'
            when 6 then 'group_ride'
            when 99 then 'unknown'
            else 'unknown'
        end as ratecode_name
    from typed
),

identified as (
    select
        *,
        -- Суррогатный ключ для инкрементальной загрузки. В исходных данных
        -- TLC нет id поездки; хешируем все поля. В июле 2026 точных
        -- дубликатов строк нет, поэтому хеш однозначно идентифицирует поездку.
        md5(concat_ws(
            '|',
            coalesce(cast(vendor_id as varchar), '<null>'),
            coalesce(cast(pickup_datetime as varchar), '<null>'),
            coalesce(cast(dropoff_datetime as varchar), '<null>'),
            coalesce(cast(passenger_count as varchar), '<null>'),
            coalesce(cast(trip_distance as varchar), '<null>'),
            coalesce(cast(ratecode_id as varchar), '<null>'),
            coalesce(cast(store_and_fwd_flag as varchar), '<null>'),
            coalesce(cast(pickup_location_id as varchar), '<null>'),
            coalesce(cast(dropoff_location_id as varchar), '<null>'),
            coalesce(cast(payment_type_id as varchar), '<null>'),
            coalesce(cast(fare_amount as varchar), '<null>'),
            coalesce(cast(extra as varchar), '<null>'),
            coalesce(cast(mta_tax as varchar), '<null>'),
            coalesce(cast(tip_amount as varchar), '<null>'),
            coalesce(cast(tolls_amount as varchar), '<null>'),
            coalesce(cast(improvement_surcharge as varchar), '<null>'),
            coalesce(cast(total_amount as varchar), '<null>'),
            coalesce(cast(congestion_surcharge as varchar), '<null>'),
            coalesce(cast(airport_fee as varchar), '<null>'),
            coalesce(cast(cbd_congestion_fee as varchar), '<null>'),
            coalesce(cast(request_source as varchar), '<null>')
        )) as trip_id
    from decoded
)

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
from identified
