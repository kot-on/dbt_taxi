# Что читать и изучать, чтобы сделать такой проект самостоятельно

Этот файл — дорожная карта для следующего раза, когда вы будете делать
dbt-проект без ИИ. Он не заменяет документацию: сначала читаете и
пробуете руками, потом сверяетесь с этим проектом. Главная идея —
идти от данных к модели, а не от готового SQL к данным.

## 1. Минимальный набор тем

### 1.1 SQL (обязательно, без этого дальше нечего делать)

Нужно уверенно уметь:

- `SELECT`, `WHERE`, `GROUP BY`, `HAVING`, `ORDER BY`, `LIMIT`;
- `INNER JOIN`, `LEFT JOIN`, anti-join (`NOT IN` / `NOT EXISTS`),
  self-join;
- CTE (`WITH ... AS ...`) и подзапросы;
- `CASE`, `COALESCE`, `NULLIF`, `CAST`, работа с NULL;
- агрегаты: `COUNT`, `SUM`, `AVG`, `MIN`, `MAX`, `COUNT(*) FILTER (WHERE ...)`;
- даты и время: `date_diff`, `extract`, `date_trunc`, `generate_series`,
  `isodow`, `dayname`;
- окна: `ROW_NUMBER`, `SUM() OVER`, `AVG() OVER` — хотя бы на уровне идеи;
- `DISTINCT`, `UNNEST`, массивы и `LIST_FILTER` (это уже особенность DuckDB);
- понимание, почему `COUNT(*)` и `COUNT(column)` различаются и как NULL
  ведёт себя в сравнениях (`NULL = NULL` — это не true).

Практика именно под этот проект: длительность поездки в минутах, доля
чаевых, средний чек по зонам, пиковые часы, доля аномалий, anti-join по
ключу.

Ресурсы:

- [Mode SQL Tutorial](https://mode.com/sql-tutorial/) — хороший интерактивный курс для старта.
- [SQLBolt](https://sqlbolt.com/) — короткие упражнения на SELECT/JOIN/агрегаты.
- [DuckDB SQL Introduction](https://duckdb.org/docs/stable/sql/introduction) — синтаксис именно того движка, который используется в проекте.
- [PostgreSQL SQL docs](https://www.postgresql.org/docs/current/sql-select.html) — справочник по SELECT; DuckDB во многом на него похож.

### 1.2 Моделирование данных

Понятия, которые нужно уметь объяснить своими словами:

- **grain (зерно)** — что означает одна строка таблицы. Например, в
  `mart_daily_revenue` одна строка = один день, в `mart_hourly_load` —
  один день недели × один час;
- **слои** staging → intermediate → marts и зачем они нужны;
- **факт** и **измерение**, хотя бы в объёме звёздной схемы;
- почему в marts не должно быть всех сырых колонок и `SELECT *`;
- зачем вообще нужны витрины, если можно «просто посчитать SQL-ом».

Ресурсы:

- Ralph Kimball, Margy Ross. **The Data Warehouse Toolkit: The Definitive
  Guide to Dimensional Modeling**, 3-е изд. Главы 1–4 (grain, факты,
  измерения, звёздная схема).
- [dbt docs: How we structure our dbt projects](https://docs.getdbt.com/best-practices/how-we-structure/1-guide-overview) — практические рекомендации по слоям.

### 1.3 dbt

Это ядро проекта. Минимум, который надо знать до начала:

- модель, `ref()`, `source()`, seed, `dbt build`;
- конфигурация модели (`materialized = 'view' | 'table' | 'incremental'`);
- `schema.yml`: `description`, `data_tests`, `columns`;
- generic-тесты: `not_null`, `unique`, `accepted_values`,
  `relationships`; singular-тесты в папке `tests/`;
- `dbt docs generate` / `dbt docs serve`, что такое lineage;
- `vars` и Jinja `{{ var('...') }}`;
- `is_incremental()`, `{{ this }}`, `unique_key`,
  `incremental_strategy = 'delete+insert'`;
- разница между `dbt run`, `dbt test`, `dbt build`,
  `dbt build --full-refresh`.

Ресурсы:

- [dbt Learn](https://learn.getdbt.com/) — начните с бесплатного курса
  **dbt Fundamentals**, затем **Incremental Models** и курс по тестам.
- [dbt docs: Models](https://docs.getdbt.com/docs/build/models)
- [dbt docs: Sources](https://docs.getdbt.com/docs/build/sources)
- [dbt docs: Seeds](https://docs.getdbt.com/docs/build/seeds)
- [dbt docs: Data tests](https://docs.getdbt.com/docs/build/data-tests)
- [dbt docs: Documentation](https://docs.getdbt.com/docs/build/documentation)
- [dbt docs: Incremental models](https://docs.getdbt.com/docs/build/incremental-models)
- [dbt docs: Project variables](https://docs.getdbt.com/docs/build/project-variables)
- [dbt docs: Materializations](https://docs.getdbt.com/docs/build/materializations)
- [dbt-duckdb на GitHub](https://github.com/duckdb/dbt-duckdb) — README
  с настройкой профиля и `external_location`.

### 1.4 DuckDB

Проект использует DuckDB как базу и dbt-duckdb как адаптер. Полезно
прочитать:

- [DuckDB docs](https://duckdb.org/docs/) — общее устройство;
- [DuckDB: Parquet](https://duckdb.org/docs/stable/data/parquet/overview) —
  `read_parquet`, glob-шаблоны, `filename = true`;
- [DuckDB: Date functions](https://duckdb.org/docs/stable/sql/functions/date) —
  `date_diff`, `isodow`, `dayname`, `generate_series`;
- [DuckDB: List functions](https://duckdb.org/docs/stable/sql/functions/list) —
  `list_filter`, `unnest`;
- [DuckDB: Lambda functions](https://duckdb.org/docs/stable/sql/functions/lambda) —
  в DuckDB 2.0 синтаксис `lambda x: ...`, старый `x -> ...` устарел.

Практика: откройте файл `.parquet` через DuckDB Python API и напишите
запросы `DESCRIBE`, `SELECT COUNT(*)`, `GROUP BY payment_type`,
`MIN/MAX` по датам — до создания dbt-проекта. Так вы поймёте данные.

### 1.5 Данные TLC и предметная область

- [TLC Trip Record Data](https://www.nyc.gov/site/tlc/about/tlc-trip-record-data.page) — откуда берутся файлы.
- [Data Dictionary Yellow Taxi](https://www.nyc.gov/assets/tlc/downloads/pdf/data_dictionary_trip_records_yellow.pdf) — читать **до** написания SQL. Особенно коды `payment_type` и `RatecodeID`.
- [Taxi Zone Lookup Table](https://d37ci6vzurychx.cloudfront.net/misc/taxi_zone_lookup.csv) — справочник зон.

Что важно увидеть в данных самостоятельно:

- `payment_type = 0` — это Flex Fare, а не «ошибка»;
- `RatecodeID = 99` и NULL — это unknown;
- в файле месяца бывают даты вне месяца;
- расстояния бывают нулевыми, суммы — отрицательными, длительности —
  меньше минуты и больше суток;
- `tip_amount` в наличных поездках часто 0, поэтому средние чаевые
  по всем поездкам надо интерпретировать осторожно.

### 1.6 Python, окружение, Git

- [Python venv](https://docs.python.org/3/library/venv.html) — как создать
  изолированное окружение;
- [pip requirements](https://pip.pypa.io/en/stable/reference/requirements-file-format/) —
  как фиксировать версии;
- [Pro Git](https://git-scm.com/book/en/v2), главы 1–3 — init, add,
  commit, status, `.gitignore`;
- [Apache Parquet](https://parquet.apache.org/docs/) — что это за формат
  и почему колоночные данные удобны для аналитики.

### 1.7 YAML

Не читайте отдельную книгу, но запомните:

- отступы — это структура;
- `:` внутри обычной строки может сломать парсер; берите описание в
  кавычки или используйте `>` / `|`;
- `data_tests` в dbt 1.10+; старый ключ `tests` ещё работает, но может
  давать предупреждения;
- аргументы generic-тестов в dbt 1.12 пишутся под `arguments:`.

## 2. План на 5–7 дней без ИИ

План близок к плану из ТЗ, но добавлены проверки, чтобы не «сделать
модель и не понять её».

### День 1. Данные и окружение

1. Прочитать Data Dictionary и выписать коды `payment_type`/`RatecodeID`.
2. Скачать Parquet и справочник зон.
3. Профилировать данные через DuckDB: количество строк, диапазоны дат,
   распределение кодов, NULL, дубли, выбросы.
4. Создать venv, установить зафиксированные версии, настроить профиль,
   запустить `dbt debug`.
5. Положить seed и описать источник в `sources.yml`.

Проверка: можете руками назвать 3 аномалии в данных и их примерное
количество.

### День 2. Staging

1. Написать `stg_trips` и `stg_zones` самостоятельно, без копирования
   готового SQL.
2. Добавить `schema.yml` и первые тесты: `not_null`, `unique`,
   `accepted_values`, `relationships`.
3. Запустить `dbt build` и добиться зелёного результата.
4. Задать себе вопрос: почему `payment_type` хранится и кодом, и
   текстом? Почему `trip_id` — хеш?

### День 3. Intermediate

1. Присоединить зоны, посчитать длительность, скорость, долю чаевых.
2. Реализовать правила аномалий в виде флагов, не удаляя строки.
3. Сделать `int_trips_rejected` с причиной.
4. Проверить, что сумма причин больше числа уникальных аномалий,
   и объяснить почему.

### День 4. Marts, тесты, документация

1. Построить три витрины с явными колонками и понятным зерном.
2. Добавить два singular-теста.
3. Написать описания и сгенерировать документацию.
4. Сделать скриншот lineage.
5. Написать README с командами и выводами.

### День 5. Инкремент и защита

1. Сделать `int_trips_enriched` инкрементальным.
2. Добавить второй файл (лучше реальный, а не синтетический), замерить
   полный и инкрементальный запуск.
3. Пересобрать всё с нуля и убедиться, что `dbt build` проходит.
4. Подготовить ответы на вопросы: что такое зерно, зачем тесты, почему
   anti-join, какие ограничения.

### День 6–7. Резерв

Повторная сборка с нуля, исправление ошибок, чтение документации по тем
местам, где пришлось подсматривать. Если всё уже готово — попробуйте
объяснить проект вслух другому человеку или записать 5-минутное видео
без подсказок.

## 3. Что сделать руками, чтобы проверить понимание

1. Удалить `target/` и `taxi.duckdb`, собрать проект с нуля.
2. Сломать данные намеренно: поставить `payment_type = 99` (не в
   `accepted_values`) или удалить зону из seed — убедиться, что тест
   краснеет и вы понимаете сообщение.
3. Поменять порог аномалий на 5% и увидеть падение теста — это повод
   объяснить, почему порог выбран осознанно.
4. Добавить ещё одну витрину, например по способу оплаты, и не забыть
   описание и тест.
5. Написать свой generic-тест (например, `unique_combination_of_columns`)
   через `tests/generic/`.
6. Сделать `dbt docs generate` и найти в документации путь от источника
   до `mart_zone_stats`.

## 4. Вопросы, которые надо уметь задать себе

- Что означает одна строка в каждой витрине?
- Почему staging — view, а marts — table?
- Почему `int_trips_enriched` не удаляет аномалии?
- Чем `source()` отличается от `ref()`?
- Что произойдёт, если в `payment_type` появится новое значение?
- Почему нельзя просто взять `MAX(pickup_datetime)` для инкремента?
- Что будет при повторном запуске инкрементальной модели?
- Чем `not_null` отличается от singular-теста?
- Почему средний чек по зоне с 10 поездками нельзя сравнивать с зоной,
  где 100 000 поездок?
- Какие цифры в выводах можно пересчитать прямо из витрин?

## 5. Типичные грабли этого проекта

- **Порог 5% из примера ТЗ** не проходит на реальных данных: доля
  аномалий 5,485%. Порог надо выбирать по данным и фиксировать причину.
- **День недели** в `mart_hourly_load` — это сумма за месяц; в июле
  пять сред/четвергов/пятниц и по четыре остальных дня. Сравнивать
  дни недели по абсолютным суммам некорректно.
- **Деление в SQL**: в DuckDB `date_diff(...) / 60` может дать
  целочисленный результат, если оба операнда целые; используйте
  `60.0` или `CAST(... AS DOUBLE)`.
- **NULL в сравнениях**: `trip_distance = 0` не сработает для NULL;
  `not_null`-тесты должны остановить сборку раньше, но помните об этом.
- **YAML-двоеточия**: `description: по ISO: 1 = ...` ломает парсер.
- **dbt 1.12**: аргументы generic-тестов — под `arguments:`.
- **DuckDB 2.0**: лямбды `lambda x: ...`, а не `x -> ...`.
- **`profiles.yml`**: dbt по умолчанию ищет его в `~/.dbt`, а не в корне
  проекта; либо копируйте туда, либо используйте `--profiles-dir .`.
- **`SELECT *` в marts** — плохая практика: колонки должны быть явными.
- **Инкремент по `MAX(pickup_datetime)`** ломается на данных, где есть
  строки вне периода; anti-join по ключу корректен, но дороже.
- **Смена периода при инкременте** не обновляет уже загруженные строки:
  если поменять `period_start`/`period_end`, старые флаги «вне периода»
  останутся прежними. Либо задавайте период сразу на весь горизонт, либо
  делайте `--full-refresh`.
- **Средние по малым выборкам** дают красивые, но бессмысленные
  лидеры; ставьте порог по числу наблюдений и объясняйте его.
- **Синтетические данные для замера** нельзя выдавать за реальные;
  после демо удаляйте их и пересобирайте базу.

## 6. Словарь терминов для защиты

| Термин | Как объяснить |
|---|---|
| CTE | Именованный подзапрос через `WITH`, который делает SQL читаемым |
| Grain | Смысл одной строки таблицы |
| Staging | Слой очистки и приведения типов, без бизнес-логики |
| Intermediate | Слой повторно используемых обогащений и расчётов |
| Mart | Готовая витрина под конкретный вопрос |
| `ref()` | Ссылка dbt на другую модель; строит зависимость и lineage |
| `source()` | Ссылка на внешний источник данных |
| Seed | Небольшой CSV, загружаемый dbt в базу как таблица |
| Generic-тест | Переиспользуемый тест (`not_null`, `unique`, …) |
| Singular-тест | Отдельный SQL-файл, который возвращает строки-нарушители |
| Lineage | Граф зависимостей моделей |
| Incremental | Модель, которая при повторном запуске добавляет только новые данные |
| Anti-join | Оставить строки, которых нет в другой таблице (например, по `trip_id`) |
| Surrogate key | Искусственный ключ, которого нет в источнике (здесь — `trip_id`) |
| Idempotency | Повторный запуск даёт тот же результат, без дублей |
| Materialization | Способ физического хранения модели: view, table, incremental |

## 7. Что можно читать дальше, когда проект уже сдан

- Joe Reis, Matt Housley. **Fundamentals of Data Engineering** — общая
  картина слоёв, хранения и оркестрации.
- Martin Kleppmann. **Designing Data-Intensive Applications** — для
  понимания, что происходит «под капотом» баз и распределённых систем.
- [dbt docs: Best practices](https://docs.getdbt.com/best-practices) —
  как организуют проекты в командах.
- Официальный блог dbt Labs и документация DuckDB — по мере появления
  вопросов про производительность, партиционирование и инкременты.

Главное правило: **сначала данные, потом SQL, потом слои и тесты**.
Если вы можете объяснить, зачем каждая модель существует и что означает
её строка, вы готовы к защите без ИИ.
