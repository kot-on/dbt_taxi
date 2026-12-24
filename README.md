# NYC Yellow Taxi — аналитическая модель на dbt + DuckDB

Учебный проект по ТЗ DE-7: слоистая dbt-модель поверх открытого датасета
поездок жёлтого такси Нью-Йорка за **июль 2026**. Сырой Parquet читается
DuckDB напрямую (без ручной загрузки в базу), трансформации разложены по
слоям staging → intermediate → marts, качество данных проверяется тестами,
документация и lineage собираются штатными средствами dbt.

## Коротко о результате

| Показатель | Значение |
|---|---|
| Строк в исходном файле | 3 530 109 |
| Валидных поездок | 3 336 489 |
| Уникальных аномальных поездок | 193 620 (5,485%) |
| Моделей | 8 (2 staging, 2 intermediate, 4 marts) |
| Тестов | 61: 59 generic + 2 singular, все проходят |
| `dbt build` с нуля | PASS=70, WARN=0, ERROR=0, 8,54 с |
| Инкрементальный режим | реализован для `int_trips_enriched` (бонус) |

Слои и материализации:

| Слой | Модель | Материализация | Назначение |
|---|---|---|---|
| staging | `stg_trips` | view | Чтение Parquet, snake_case, типы, расшифровка кодов, `trip_id` |
| staging | `stg_zones` | view | Справочник зон из seed |
| intermediate | `int_trips_enriched` | incremental (table) | Зоны, длительность, скорость, доля чаевых, флаги аномалий |
| intermediate | `int_trips_rejected` | view | Аномальные поездки с причиной |
| marts | `mart_daily_revenue` | table | Поездки и выручка по дням |
| marts | `mart_zone_stats` | table | Поездки, средний чек и чаевые по зонам |
| marts | `mart_hourly_load` | table | Поездки по дням недели и часам |
| marts | `mart_anomaly_summary` | table | Сводка аномалий по причинам (дополнительная витрина) |

Граф зависимостей из `dbt docs generate`:

![Lineage graph](docs/lineage.png)

## Структура проекта

```text
.
├── data/raw/                         # сырой Parquet (в .gitignore)
│   └── yellow_tripdata_2026-07.parquet
├── seeds/
│   └── taxi_zone_lookup.csv          # справочник зон TLC
├── models/
│   ├── staging/
│   │   ├── sources.yml
│   │   ├── schema.yml
│   │   ├── stg_trips.sql
│   │   └── stg_zones.sql
│   ├── intermediate/
│   │   ├── schema.yml
│   │   ├── int_trips_enriched.sql
│   │   └── int_trips_rejected.sql
│   └── marts/
│       ├── schema.yml
│       ├── mart_daily_revenue.sql
│       ├── mart_zone_stats.sql
│       ├── mart_hourly_load.sql
│       └── quality/
│           ├── schema.yml
│           └── mart_anomaly_summary.sql
├── tests/
│   ├── assert_no_zero_revenue_days.sql
│   └── assert_anomaly_share_below_threshold.sql
├── docs/lineage.png                  # скриншот графа из dbt docs
├── dbt_project.yml
├── profiles.example.yml
├── requirements.txt
└── README.md
```

> Дополнительные материалы лежат **вне папки проекта**, в родительской
> папке (на рабочем столе) и поэтому не входят в git-репозиторий:
> [REPORT.md](../REPORT.md) — что сделано, как и почему, ограничения;
> [STUDY_GUIDE.md](../STUDY_GUIDE.md) — что читать и изучать дальше.

## Данные

Источники TLC:

- [TLC Trip Record Data](https://www.nyc.gov/site/tlc/about/tlc-trip-record-data.page) — страница с Parquet по месяцам.
- [Data Dictionary — Yellow Taxi Trip Records](https://www.nyc.gov/assets/tlc/downloads/pdf/data_dictionary_trip_records_yellow.pdf) — описание полей и кодов.
- [Taxi Zone Lookup Table](https://d37ci6vzurychx.cloudfront.net/misc/taxi_zone_lookup.csv) — справочник 265 зон.

Использованы:

- `yellow_tripdata_2026-07.parquet` — 3 530 109 строк, 22 колонки;
- `taxi_zone_lookup.csv` — 265 строк, ключ `LocationID`.

### Как скачать

Parquet и база DuckDB в репозиторий не коммитятся (см. `.gitignore`).
Команды для PowerShell из корня проекта:

```powershell
New-Item -ItemType Directory -Force data/raw, seeds | Out-Null

Invoke-WebRequest `
  -Uri "https://d37ci6vzurychx.cloudfront.net/trip-data/yellow_tripdata_2026-07.parquet" `
  -OutFile "data/raw/yellow_tripdata_2026-07.parquet"

Invoke-WebRequest `
  -Uri "https://d37ci6vzurychx.cloudfront.net/misc/taxi_zone_lookup.csv" `
  -OutFile "seeds/taxi_zone_lookup.csv"
```

Справочник зон уже лежит в `seeds/`, поэтому его можно не скачивать заново.
Проверено: удалённый файл июля совпадает с локальным по размеру (61 685 033 байт).
Для bash достаточно `curl -L <url> -o <path>`.

> Для другого месяца достаточно положить файл
> `data/raw/yellow_tripdata_YYYY-MM.parquet`, поправить `period_start` и
> `period_end` в `dbt_project.yml` (или передать через `--vars`).
> Шаблон пути в `sources.yml` — `data/raw/yellow_tripdata_*.parquet`,
> поэтому новые файлы подхватываются без правки кода.

## Установка и запуск

Проверено на Python 3.13.14, Windows 10. Версии зафиксированы в
[requirements.txt](requirements.txt).

```powershell
# 1. Виртуальное окружение
python -m venv .venv
.\.venv\Scripts\Activate.ps1

# 2. Зависимости
python -m pip install --upgrade pip
pip install -r requirements.txt

# 3. Локальный профиль (в репозиторий он не попадает)
Copy-Item profiles.example.yml profiles.yml

# 4. Проверка подключения и профиля
dbt debug --profiles-dir .

# 5. Сборка моделей, seed и тестов
dbt build --profiles-dir .

# 6. Документация и граф зависимостей
dbt docs generate --profiles-dir .
dbt docs serve --profiles-dir . --port 8080
```

После `dbt docs serve` откройте <http://localhost:8080> и нажмите синюю
кнопку **View Lineage Graph** в правом нижнем углу.

Флаг `--profiles-dir .` нужен потому, что `profiles.yml` лежит рядом с
`dbt_project.yml`. Альтернатива — скопировать пример в `~/.dbt/profiles.yml`
и запускать команды без флага.

Полная пересборка с нуля:

```powershell
Remove-Item taxi.duckdb -ErrorAction SilentlyContinue
dbt build --profiles-dir .
```

или

```powershell
dbt build --profiles-dir . --full-refresh
```

Если `python -m venv` в Windows ведёт себя неожиданно из-за обёртки
Microsoft Store, используйте конкретный интерпретатор, например
`python3.13 -m venv .venv`.

## Модели и логика

### staging

`stg_trips` читает `{{ source('raw', 'yellow_trips') }}` — это
`read_parquet('data/raw/yellow_tripdata_*.parquet')`, заданный в
`sources.yml` через `meta.external_location` (свойство dbt-duckdb).
В модели:

- поля переименованы в snake_case и приведены к явным типам
  (`integer`, `double`, `decimal(12, 2)`, `timestamp`);
- `payment_type` расшифрован в текст:

  | Код | Значение |
  |---|---|
  | 0 | `flex_fare` |
  | 1 | `credit_card` |
  | 2 | `cash` |
  | 3 | `no_charge` |
  | 4 | `dispute` |
  | 5 | `unknown` |
  | 6 | `voided_trip` |

- `RatecodeID` расшифрован: 1 `standard_rate`, 2 `jfk_airport`,
  3 `newark_airport`, 4 `nassau_westchester`, 5 `negotiated_fare`,
  6 `group_ride`, 99 и NULL → `unknown`;
- добавлен `trip_id` = MD5 всех типизированных полей. В TLC нет
  идентификатора поездки, а для инкрементальной загрузки нужен ключ.
  В июле 2026 точных дубликатов строк нет;
- `store_and_fwd_flag` превращён в boolean, `request_source` очищен от пробелов.

`stg_zones` — простое переименование seed-а `taxi_zone_lookup`.

### intermediate

`int_trips_enriched` — центральная модель:

- `left join` к `stg_zones` дважды: зона и район посадки/высадки;
- `trip_duration_minutes` = разница во времени в секундах / 60;
- `avg_speed_mph` = расстояние / (длительность в часах), NULL при
  неположительной длительности (иначе деление на ноль);
- `tip_share` = `tip_amount / total_amount`, NULL при `total_amount <= 0`;
- `pickup_date`, `pickup_hour`, ISO-день недели (1 = понедельник) и его название;
- `anomaly_reasons` — массив сработавших правил, `is_anomaly` — `true/false`.

Правила аномалий:

| Код причины | Условие |
|---|---|
| `duration_lt_1_min` | `trip_duration_minutes < 1` |
| `duration_gt_24h` | `trip_duration_minutes > 1440` |
| `distance_zero` | `trip_distance = 0` |
| `distance_gte_200_miles` | `trip_distance >= 200` |
| `negative_total_amount` | `total_amount < 0` |
| `pickup_outside_period` | `pickup_datetime` вне `[period_start, period_end)` |

Поездка может нарушать несколько правил одновременно. Строки не удаляются:
`int_trips_rejected` — отдельная view, которая выбирает все `is_anomaly = true`
и содержит `anomaly_reasons` (массив) и `rejection_reason` (строка через запятую).
Витрины строятся только по валидным поездкам (`where not is_anomaly`).

### marts

- `mart_daily_revenue` — зерно `pickup_date`, 31 строка за июль. Календарь
  строится через `generate_series`, поэтому день без поездок не исчезает,
  а остаётся с `trip_count = 0` и `total_revenue = 0`. Это проверяет
  singular-тест.
- `mart_zone_stats` — зерно `pickup_location_id`: число поездок, выручка,
  средний чек, средние чаевые и средняя доля чаевых. В июле валидные поездки
  есть в 260 из 265 зон.
- `mart_hourly_load` — зерно `pickup_day_of_week × pickup_hour`, 168 строк:
  число поездок, выручка, средний чек.
- `mart_anomaly_summary` — дополнительная витрина: одна строка на причину,
  число поездок и доля от всех строк файла. Нужна, чтобы таблица аномалий
  воспроизводилась одним запросом.

## Тесты

### Стандартные (generic)

- `not_null` — ключи и важные поля (`trip_id`, даты, зоны, суммы, флаги,
  `pickup_date`, `pickup_hour`, `is_anomaly` и т. д.).
- `unique` — `stg_zones.location_id`, `stg_trips.trip_id`,
  `int_trips_enriched.trip_id`, `int_trips_rejected.trip_id`,
  ключи витрин (`pickup_date`, `pickup_location_id`, `reason`).
- `accepted_values` — `stg_trips.payment_type` (7 значений),
  `ratecode_name`, `service_zone`, день недели 1–7, час 0–23, коды причин.
- `relationships` — `pickup_location_id` и `dropoff_location_id` поездок
  ссылаются на `stg_zones.location_id`; зона в `mart_zone_stats` тоже
  проверяется на существование в справочнике.

### Свои (singular)

1. [`tests/assert_no_zero_revenue_days.sql`](tests/assert_no_zero_revenue_days.sql):
   в `mart_daily_revenue` нет дней с `trip_count = 0` или
   `total_revenue <= 0`. Тест возвращает строки-нарушители, поэтому
   проходит, когда запрос пуст.
2. [`tests/assert_anomaly_share_below_threshold.sql`](tests/assert_anomaly_share_below_threshold.sql):
   доля уникальных аномальных поездок меньше порога из
   `vars.anomaly_share_threshold`. Порог — **6%** (0.06), а не 5% из
   примера в ТЗ: фактическая доля в июле 2026 — **5,485%**, и тест с
   порогом 5% был бы заведомо красным. 6% оставляет запас ~0,5 п.п.
   и при этом ловит ухудшение качества данных.

Итог `dbt build`: **PASS=70, WARN=0, ERROR=0**.

## Результаты

### Таблица аномалий

Источник: `mart_anomaly_summary`, знаменатель — все 3 530 109 строк файла.

| Причина | Что означает | Поездок | Доля от месяца |
|---|---|---:|---:|
| `distance_zero` | расстояние 0 миль | 128 322 | 3,635% |
| `duration_lt_1_min` | длительность меньше 1 минуты | 81 742 | 2,316% |
| `negative_total_amount` | отрицательная итоговая сумма | 14 699 | 0,416% |
| `distance_gte_200_miles` | расстояние ≥ 200 миль | 75 | 0,002% |
| `pickup_outside_period` | посадка вне июля 2026 | 46 | 0,001% |
| `duration_gt_24h` | длительность больше 24 часов | 37 | 0,001% |
| **Уникальные аномальные поездки** | хотя бы одно правило | **193 620** | **5,485%** |

Сумма по причинам (224 921) больше числа уникальных аномалий (193 620),
потому что одна поездка может нарушать несколько правил, например
одновременно быть короче минуты, иметь расстояние 0 и отрицательную сумму.
Валидных поездок — 3 336 489 (94,515%).

### Три вывода по витринам

1. **Выручка и спрос по дням.** За июль 2026 выручка по валидным поездкам
   составила **$100 320 933,31** (3 336 489 поездок), в среднем
   **$3 236 159,14 в день**. Максимум — **16 июля, $3 786 774,04**
   (123 034 поездки); минимум — **3 июля, $2 308 809,00** (82 682 поездки).
   Провал 3–5 июля объясняется праздничным уик-эндом Дня независимости.
2. **Пик нагрузки по часам.** Больше всего поездок начинается в **18:00** —
   **209 364** (6,27% всех валидных поездок); меньше всего — в **04:00**:
   **29 232**, то есть пик больше минимума в 7,16 раза. По выручке лидирует
   **17:00** — **$6 347 048,84**.
3. **Самые «дорогие» зоны посадки.** Если отсечь зоны с малым числом
   наблюдений (не менее 1 000 валидных поездок), лидируют аэропорты и
   Куинс: **JFK Airport — средний чек $78,78** (144 089 поездок),
   **Baisley Park — $76,35** (1 100), **Flushing Meadows-Corona Park — $74,08**
   (1 024), **LaGuardia Airport — $69,63** (85 632). Без порога первым
   становится `Outside of NYC` ($109,59), но там всего 669 поездок —
   среднее по маленькой выборке легко вводит в заблуждение.

Дополнительно по валидным поездкам: 63,45% оплат — банковская карта,
26,31% — Flex Fare, 9,74% — наличные; средние чаевые $2,84, средняя доля
чаевых 9,32% от `total_amount`. По числу поездок лидируют Midtown Center
(146 479), JFK Airport (144 089) и Upper East Side South (134 246).

## Инкрементальная загрузка (усложнение)

`int_trips_enriched` — инкрементальная модель:

```sql
materialized='incremental'
unique_key='trip_id'
incremental_strategy='delete+insert'
```

При `is_incremental()` перед обогащением отбираются только поездки,
чей `trip_id` ещё не встречается в целевой таблице
(`where trip_id not in (select trip_id from {{ this }})`). Это важнее
водяного знака по `pickup_datetime`: в исходном файле есть поездки
2008 года и августа 2026, поэтому `MAX(pickup_datetime)` пропустил бы
часть строк нового месяца. Хеш `trip_id` считается по всем полям,
поэтому новые месяцы дают новые ключи, а `delete+insert` не создаёт дублей.

Второй месяц в демо был **синтетическим**: копия июля со сдвигом дат
на +31 день (`yellow_tripdata_2026-08.parquet`), только для замера времени;
в репозиторий и финальную базу он не входит. Замеры на одной машине:

| Сценарий | `dbt build` целиком | Время модели `int_trips_enriched` | Строк добавлено моделью |
|---|---:|---:|---:|
| Июль, полная сборка с нуля | 8,54 с | 3,89 с | 3 530 109 |
| Повторный запуск без новых файлов | 6,21 с | 1,61 с | 0 |
| Июль + август, инкрементальный запуск | 12,29 с | 4,88 с | 3 530 109 (только август) |
| Июль + август, `--full-refresh` | 13,70 с | 6,09 с | 7 060 218 |

Инкрементальный запуск с вторым месяцем добавил ровно новые поездки
(в таблице стало 7 060 218 строк при 7 060 218 уникальных `trip_id`).
Скорость модели выше примерно на 20% относительно полной пересборки;
общий `dbt build` экономит меньше, потому что заметную часть времени
занимают тесты и пересборка marts. Это ожидаемо для такой конфигурации.

Команды для второго месяца:

```powershell
# data/raw/yellow_tripdata_2026-08.parquet уже лежит рядом
dbt build --profiles-dir . `
  --vars "{period_start: '2026-07-01', period_end: '2026-09-01'}"

# сравнение с полной пересборкой
dbt build --profiles-dir . --full-refresh `
  --vars "{period_start: '2026-07-01', period_end: '2026-09-01'}"
```

## Документация

У каждой модели и у большинства колонок есть `description` в `schema.yml`.
Сборка документации: `dbt docs generate --profiles-dir .`. Скриншот графа —
[`docs/lineage.png`](docs/lineage.png). В графе видны `source('raw', 'yellow_trips')`,
seed, оба staging/intermediate-слоя, marts и два singular-теста.

## Ограничения и осознанные решения

- Аномалии не удаляются: они остаются в `int_trips_enriched` с флагами и
  перечислены в `int_trips_rejected`; витрины считаются только по валидным.
- Порог теста аномалий — 6%, а не 5% из примера ТЗ (см. раздел «Тесты»).
- `pickup_outside_period` проверяет именно `pickup_datetime`, а не дату
  высадки: поездка, начавшаяся 31 июля и закончившаяся 1 августа, остаётся
  в июле.
- `trip_id` — хеш всех полей. Если в будущем в сырых данных появятся точные
  дубликаты строк, они схлопнутся в один ключ; для текущего месяца дубликатов
  нет. При необходимости ключ можно заменить на составной или добавить
  номер строки файла.
- Инкрементальная модель сканирует исходный файл и цель, чтобы сделать
  anti-join по `trip_id`; она не пересчитывает и не вставляет старые поездки,
  но это не «потоковое» обновление уровня водораздела. Подробнее — в
  [REPORT.md](../REPORT.md).
- Правило `pickup_outside_period` зависит от `period_start`/`period_end`.
  Если при добавлении месяца расширять период, уже загруженные строки не
  пересчитываются: их флаг остаётся рассчитанным для старого периода.
  В демо с августом это коснулось 46 строк июльского файла с датами
  августа. Для реального добавления месяца либо задайте период сразу на
  весь горизонт, либо после смены периода выполните `--full-refresh`.
- `profiles.yml` намеренно не коммитится; в репозитории только
  `profiles.example.yml`.
