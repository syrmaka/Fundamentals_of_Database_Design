# Этап 5. Реализация — «Система записи в фитнес-клуб»

## 1. SQL-скрипт создания БД (DDL)

Скрипт создаёт все 7 таблиц в 3NF, реализует бизнес-правила Б1–Б12 через ограничения (PK, FK, UNIQUE, CHECK), частичные индексы и VIEW для отчётов. Выполнен в PostgreSQL 18: `Query returned successfully in 187 msec`.

```sql
-- =========================================================
-- Этап 5. DDL: схема БД «Фитнес-клуб» (7 таблиц, 3NF)
-- =========================================================

-- ---------- Справочники ----------

CREATE TABLE membership_type (
    id_type             SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name                VARCHAR(100) NOT NULL UNIQUE,
    price               NUMERIC(10,2) NOT NULL CHECK (price >= 0),
    duration_days       SMALLINT NOT NULL CHECK (duration_days > 0),
    visit_limit         SMALLINT CHECK (visit_limit IS NULL OR visit_limit > 0),
    included_services   TEXT
);

CREATE TABLE hall (
    id_hall             SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name                VARCHAR(100) NOT NULL UNIQUE,
    capacity            SMALLINT NOT NULL CHECK (capacity > 0)
);

CREATE TABLE trainer (
    id_trainer          SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    last_name           VARCHAR(50) NOT NULL,
    first_name          VARCHAR(50) NOT NULL,
    phone               VARCHAR(20) UNIQUE,
    specialization      VARCHAR(100)
);

CREATE TABLE client (
    id_client           BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    last_name           VARCHAR(50) NOT NULL,
    first_name          VARCHAR(50) NOT NULL,
    patronymic          VARCHAR(50),
    phone               VARCHAR(20) NOT NULL UNIQUE,
    email               VARCHAR(100) UNIQUE,
    birth_date          DATE CHECK (birth_date >= '1930-01-01')
);

-- ---------- Факты ----------

CREATE TABLE membership (
    id_membership       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_client           BIGINT NOT NULL REFERENCES client(id_client)
                            ON UPDATE CASCADE ON DELETE RESTRICT,
    id_type             SMALLINT NOT NULL REFERENCES membership_type(id_type)
                            ON UPDATE CASCADE ON DELETE RESTRICT,
    start_date          DATE NOT NULL,
    end_date            DATE NOT NULL,
    remaining_visits    SMALLINT CHECK (remaining_visits IS NULL OR remaining_visits >= 0),
    status              VARCHAR(20) NOT NULL
                            CHECK (status IN ('активен','истёк','заблокирован')),
    CONSTRAINT chk_membership_dates CHECK (end_date >= start_date)
);

CREATE TABLE lesson (
    id_lesson           BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    lesson_type         VARCHAR(20) NOT NULL
                            CHECK (lesson_type IN ('групповое','персональное')),
    id_trainer          SMALLINT NOT NULL REFERENCES trainer(id_trainer)
                            ON UPDATE CASCADE ON DELETE RESTRICT,
    id_hall             SMALLINT NOT NULL REFERENCES hall(id_hall)
                            ON UPDATE CASCADE ON DELETE RESTRICT,
    lesson_date         DATE NOT NULL,
    start_time          TIME NOT NULL,
    end_time            TIME NOT NULL,
    place_limit         SMALLINT CHECK (place_limit IS NULL OR place_limit > 0),
    CONSTRAINT chk_lesson_time CHECK (end_time > start_time),
    CONSTRAINT uq_hall_slot    UNIQUE (id_hall, lesson_date, start_time),
    CONSTRAINT uq_trainer_slot UNIQUE (id_trainer, lesson_date, start_time)
);

CREATE TABLE booking (
    id_booking          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    id_client           BIGINT NOT NULL REFERENCES client(id_client)
                            ON UPDATE CASCADE ON DELETE RESTRICT,
    id_lesson           BIGINT NOT NULL REFERENCES lesson(id_lesson)
                            ON UPDATE CASCADE ON DELETE RESTRICT,
    id_membership       BIGINT NOT NULL REFERENCES membership(id_membership)
                            ON UPDATE CASCADE ON DELETE RESTRICT,
    status              VARCHAR(20) NOT NULL
                            CHECK (status IN ('записан','посещено','отменено')),
    created_at          TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_client_lesson UNIQUE (id_client, id_lesson)
);

-- ---------- Индексы ----------

CREATE INDEX idx_client_name            ON client(lower(last_name));
CREATE INDEX idx_membership_client      ON membership(id_client);
CREATE INDEX idx_membership_type        ON membership(id_type);
CREATE INDEX idx_membership_active      ON membership(id_client, end_date)
    WHERE status = 'активен';
CREATE INDEX idx_lesson_date_time       ON lesson(lesson_date, start_time);
CREATE INDEX idx_booking_client         ON booking(id_client, status, created_at);
CREATE INDEX idx_booking_lesson_active  ON booking(id_lesson)
    WHERE status <> 'отменено';
CREATE INDEX idx_booking_membership     ON booking(id_membership);
CREATE INDEX idx_booking_created        ON booking(created_at);

ALTER TABLE booking    SET (fillfactor = 85);
ALTER TABLE membership SET (fillfactor = 85);

-- ---------- VIEW ----------

CREATE VIEW v_active_bookings AS
SELECT b.id_booking,
       c.last_name || ' ' || c.first_name AS client_name,
       l.lesson_date,
       l.start_time,
       t.last_name || ' ' || t.first_name AS trainer_name,
       h.name AS hall_name,
       b.status
FROM booking b
JOIN client  c ON c.id_client   = b.id_client
JOIN lesson  l ON l.id_lesson   = b.id_lesson
JOIN trainer t ON t.id_trainer  = l.id_trainer
JOIN hall    h ON h.id_hall     = l.id_hall
WHERE b.status <> 'отменено';

CREATE VIEW v_lesson_load AS
SELECT l.id_lesson,
       l.lesson_date,
       l.start_time,
       h.name AS hall_name,
       t.last_name AS trainer,
       COALESCE(l.place_limit, h.capacity) AS place_limit,
       COUNT(b.id_booking) FILTER (WHERE b.status <> 'отменено') AS booked,
       COALESCE(l.place_limit, h.capacity)
           - COUNT(b.id_booking) FILTER (WHERE b.status <> 'отменено') AS free_places
FROM lesson l
JOIN hall    h ON h.id_hall    = l.id_hall
JOIN trainer t ON t.id_trainer = l.id_trainer
LEFT JOIN booking b ON b.id_lesson = l.id_lesson
GROUP BY l.id_lesson, l.lesson_date, l.start_time, h.name, h.capacity,
         t.last_name, l.place_limit;
```

**Результат выполнения:**

![DDL выполнен](photos/stage05-ddl-result.png)

## 2. SQL-скрипт начальных данных (INSERT)

Данные покрывают все типовые сценарии: NULL-значения (отчество, email, лимит мест, остаток посещений), все значения перечислений (статусы абонемента и записи, типы занятий), граничные случаи (цена = 0, лимит посещений = 1, лимит мест = 1), разные статусы и даты. Результат по каждой таблице: `INSERT 0 10`.

```sql
-- =========================================================
-- Этап 5. DML: начальные данные БД «Фитнес-клуб»
-- =========================================================

-- Типы абонементов (4)
INSERT INTO membership_type (name, price, duration_days, visit_limit, included_services) VALUES
('Месяц безлимит',   5000.00,  30, NULL, 'Тренажёрный зал, бассейн, сауна'),
('Месяц 12 занятий', 3500.00,  30,   12, 'Тренажёрный зал, групповые занятия'),
('Год безлимит',    40000.00, 365, NULL, 'Все услуги клуба'),
('Пробное занятие',     0.00,   7,    1, 'Одно групповое занятие');

-- Залы (4)
INSERT INTO hall (name, capacity) VALUES
('Главный зал',            50),
('Зал групповых программ', 25),
('Тренажёрный зал',        40),
('Бассейн',                20);

-- Тренеры (4)
INSERT INTO trainer (last_name, first_name, phone, specialization) VALUES
('Иванов',   'Пётр',  '+7-900-111-22-33', 'Силовые тренировки'),
('Смирнова', 'Анна',  NULL,               'Йога и растяжка'),
('Кузнецов', 'Игорь', '+7-900-222-33-44', 'Плавание'),
('Петрова',  'Ольга', '+7-900-333-44-55', 'Групповые программы');

-- Клиенты (10)
INSERT INTO client (last_name, first_name, patronymic, phone, email, birth_date) VALUES
('Сидоров',  'Алексей',  'Иванович',   '+7-910-000-00-01', 'sidorov@mail.ru',  '1990-05-10'),
('Иванова',  'Мария',    'Петровна',   '+7-910-000-00-02', NULL,               '1985-08-22'),
('Козлов',   'Дмитрий',  NULL,         '+7-910-000-00-03', 'kozlov@mail.ru',   NULL),
('Новикова', 'Елена',    'Сергеевна',  '+7-910-000-00-04', 'elena@mail.ru',    '1998-01-15'),
('Морозов',  'Игорь',    'Андреевич',  '+7-910-000-00-05', 'morozov@mail.ru',  '1975-12-01'),
('Волкова',  'Ольга',    'Ивановна',   '+7-910-000-00-06', NULL,               '1992-03-30'),
('Соколов',  'Павел',    'Николаевич', '+7-910-000-00-07', 'sokolov@mail.ru',  '1988-11-11'),
('Лебедев',  'Андрей',   'Викторович', '+7-910-000-00-08', 'lebedev@mail.ru',  '2000-07-07'),
('Фёдорова', 'Татьяна',  'Михайловна', '+7-910-000-00-09', NULL,               '1970-02-02'),
('Белов',    'Кирилл',   'Алексеевич', '+7-910-000-00-10', 'belov@mail.ru',    '1995-09-09');

-- Абонементы (10)
INSERT INTO membership (id_client, id_type, start_date, end_date, remaining_visits, status) VALUES
( 1, 1, '2026-01-01', '2026-01-31', NULL, 'активен'),
( 2, 2, '2026-01-01', '2026-01-31',   10, 'активен'),
( 3, 4, '2025-12-01', '2025-12-08',    0, 'истёк'),
( 4, 3, '2026-01-01', '2027-01-01', NULL, 'активен'),
( 5, 1, '2025-11-01', '2025-11-30', NULL, 'истёк'),
( 6, 2, '2026-01-05', '2026-02-04',    5, 'заблокирован'),
( 7, 1, '2026-01-01', '2026-01-31', NULL, 'активен'),
( 8, 4, '2026-01-10', '2026-01-17',    1, 'активен'),
( 9, 3, '2025-06-01', '2026-06-01', NULL, 'активен'),
(10, 2, '2026-01-01', '2026-01-31',   12, 'активен');

-- Занятия (10)
INSERT INTO lesson (lesson_type, id_trainer, id_hall, lesson_date, start_time, end_time, place_limit) VALUES
('групповое',    1, 3, '2026-01-15', '18:00', '19:00', 15),
('групповое',    2, 2, '2026-01-15', '09:00', '10:00', 20),
('групповое',    4, 2, '2026-01-15', '18:00', '19:00', 20),
('персональное', 1, 3, '2026-01-16', '10:00', '11:00', NULL),
('персональное', 3, 4, '2026-01-16', '12:00', '13:00', 1),
('групповое',    2, 2, '2026-01-17', '09:00', '10:00', 15),
('групповое',    4, 2, '2026-01-18', '18:00', '19:00', 10),
('персональное', 3, 4, '2026-01-19', '10:00', '11:00', NULL),
('групповое',    1, 3, '2026-01-20', '18:00', '19:00', 15),
('групповое',    2, 2, '2026-01-21', '09:00', '10:00', 20);

-- Записи (10)
INSERT INTO booking (id_client, id_lesson, id_membership, status, created_at) VALUES
( 1,  1,  1, 'записан',   '2026-01-10 10:00'),
( 2,  2,  2, 'посещено',  '2026-01-10 11:00'),
( 4,  3,  4, 'записан',   '2026-01-11 09:00'),
( 7,  1,  7, 'отменено',  '2026-01-11 12:00'),
( 8,  4,  8, 'записан',   '2026-01-12 14:00'),
( 9,  5,  9, 'посещено',  '2026-01-12 15:00'),
(10,  6, 10, 'записан',   '2026-01-13 08:00'),
( 1,  7,  1, 'записан',   '2026-01-13 09:30'),
( 2,  8,  2, 'отменено',  '2026-01-13 10:00'),
( 4,  9,  4, 'посещено',  '2026-01-14 11:00');
```

**Результат выполнения:**

![INSERT выполнен](photos/stage05-insert-result.png)

## 3. Каталог запросов (решение задач из ТЗ)

### Задача 1: Свободные места на занятиях

```sql
SELECT l.id_lesson,
       l.lesson_date,
       l.start_time,
       h.name AS hall_name,
       t.last_name AS trainer,
       COALESCE(l.place_limit, h.capacity) AS place_limit,
       COUNT(b.id_booking) FILTER (WHERE b.status <> 'отменено') AS booked,
       COALESCE(l.place_limit, h.capacity)
           - COUNT(b.id_booking) FILTER (WHERE b.status <> 'отменено') AS free_places
FROM lesson l
JOIN hall    h ON h.id_hall    = l.id_hall
JOIN trainer t ON t.id_trainer = l.id_trainer
LEFT JOIN booking b ON b.id_lesson = l.id_lesson
GROUP BY l.id_lesson, l.lesson_date, l.start_time, h.name,
         t.last_name, l.place_limit, h.capacity
ORDER BY l.lesson_date, l.start_time;
```

Что решает: показывает занятость и свободные места по каждому занятию с учётом лимита мест или вместимости зала (если лимит не задан); отменённые записи не считаются.

Результат запроса:

![Запрос 1: свободные места](photos/stage05-query1.png)

### Задача 2: Записи клиента (личный кабинет, П3 ≤ 250 мс)

```sql
SELECT b.id_booking,
       l.lesson_date,
       l.start_time,
       l.end_time,
       h.name AS hall_name,
       t.last_name AS trainer,
       b.status
FROM booking b
JOIN lesson  l ON l.id_lesson  = b.id_lesson
JOIN hall    h ON h.id_hall    = l.id_hall
JOIN trainer t ON t.id_trainer = l.id_trainer
WHERE b.id_client = 1
ORDER BY l.lesson_date DESC, l.start_time DESC;
```

Что решает: список записей клиента №1 (личный кабинет). Использует индекс `idx_booking_client(id_client, status, created_at)`.

Результат запроса:

![Запрос 2: записи клиента](photos/stage05-query2.png)

### Задача 3: Загрузка залов по дням

```sql
SELECT h.name AS hall_name,
       l.lesson_date,
       COUNT(DISTINCT b.id_client) AS unique_clients,
       COUNT(b.id_booking) FILTER (WHERE b.status <> 'отменено') AS total_bookings
FROM lesson l
JOIN hall h ON h.id_hall = l.id_hall
LEFT JOIN booking b ON b.id_lesson = l.id_lesson
WHERE l.lesson_date BETWEEN '2026-01-15' AND '2026-01-21'
GROUP BY h.name, l.lesson_date
ORDER BY h.name, l.lesson_date;
```

Что решает: отчёт по загрузке залов: сколько уникальных клиентов и всего записей в каждый день по каждому залу.

Результат запроса:

![Запрос 3: загрузка залов](photos/stage05-query3.png)

### Задача 4: Статистика по тренерам

```sql
SELECT t.last_name || ' ' || t.first_name AS trainer_name,
       t.specialization,
       COUNT(l.id_lesson) AS total_lessons,
       COUNT(b.id_booking) FILTER (WHERE b.status = 'посещено') AS attended,
       COUNT(b.id_booking) FILTER (WHERE b.status = 'отменено') AS cancelled
FROM trainer t
LEFT JOIN lesson l ON l.id_trainer = t.id_trainer
LEFT JOIN booking b ON b.id_lesson = l.id_lesson
GROUP BY t.id_trainer, t.last_name, t.first_name, t.specialization
ORDER BY trainer_name;
```

Что решает: сколько занятий ведёт каждый тренер, сколько посещений и отмен по его занятиям.

Результат запроса:

![Запрос 4: статистика тренеров](photos/stage05-query4.png)

### Задача 5: Топ-5 популярных занятий

```sql
SELECT l.id_lesson,
       l.lesson_date,
       l.start_time,
       h.name AS hall_name,
       t.last_name AS trainer,
       COUNT(b.id_booking) AS total_bookings
FROM lesson l
JOIN hall    h ON h.id_hall    = l.id_hall
JOIN trainer t ON t.id_trainer = l.id_trainer
LEFT JOIN booking b ON b.id_lesson = l.id_lesson
WHERE b.status <> 'отменено'
GROUP BY l.id_lesson, l.lesson_date, l.start_time, h.name, t.last_name
ORDER BY total_bookings DESC
LIMIT 5;
```

Что решает: выявление самых востребованных занятий по числу записей (кроме отменённых).

Результат запроса:

![Запрос 5: топ-5 занятий](photos/stage05-query5.png)

## 4. Описание проверок ограничений

| Ограничение | Проверочный запрос | Ожидаемый результат |
|---|---|---|
| PK / UNIQUE (дубликат типа абонемента) | `INSERT INTO membership_type (name, price, duration_days) VALUES ('Месяц безлимит', 5000.00, 30);` | Ошибка: duplicate key value violates unique constraint `membership_type_name_key` |
| FK (несуществующий клиент) | `INSERT INTO membership (id_client, id_type, start_date, end_date, status) VALUES (99999, 1, '2026-01-01', '2026-01-31', 'активен');` | Ошибка: violates foreign key constraint `membership_id_client_fkey` |
| UNIQUE (дубликат телефона клиента) | `INSERT INTO client (last_name, first_name, phone) VALUES ('Тестов', 'Тест', '+7-910-000-00-01');` | Ошибка: duplicate key value violates unique constraint `client_phone_key` |
| CHECK (цена < 0 — Б3) | `INSERT INTO membership_type (name, price, duration_days) VALUES ('Отрицательный', -100.00, 30);` | Ошибка: violates check constraint `membership_type_price_check` |
| CHECK (дата окончания < начала — Б4) | `INSERT INTO membership (id_client, id_type, start_date, end_date, status) VALUES (1, 1, '2026-02-01', '2026-01-01', 'активен');` | Ошибка: violates check constraint `chk_membership_dates` |
| CHECK (время окончания < начала — Б5) | `INSERT INTO lesson (lesson_type, id_trainer, id_hall, lesson_date, start_time, end_time, place_limit) VALUES ('групповое', 1, 1, '2026-02-01', '18:00', '17:00', 10);` | Ошибка: violates check constraint `chk_lesson_time` |
| UNIQUE (двойная запись на занятие — Б11) | `INSERT INTO booking (id_client, id_lesson, id_membership, status) VALUES (1, 1, 1, 'записан');` | Ошибка: duplicate key value violates unique constraint `uq_client_lesson` |
| UNIQUE (зал занят — Б8 частично) | `INSERT INTO lesson (lesson_type, id_trainer, id_hall, lesson_date, start_time, end_time, place_limit) VALUES ('групповое', 2, 3, '2026-01-15', '18:00', '19:00', 10);` | Ошибка: duplicate key value violates unique constraint `uq_hall_slot` |
| UNIQUE (тренер занят — Б9 частично) | `INSERT INTO lesson (lesson_type, id_trainer, id_hall, lesson_date, start_time, end_time, place_limit) VALUES ('групповое', 1, 1, '2026-01-15', '18:00', '19:00', 10);` | Ошибка: duplicate key value violates unique constraint `uq_trainer_slot` |

### Примеры ошибок при нарушении ограничений

1. Нарушение PK/UNIQUE (дубликат типа абонемента):

![Ошибка 1: дубликат типа абонемента](photos/stage05-error1.png)

2. Нарушение FK (несуществующий клиент):

![Ошибка 2: нарушение FK](photos/stage05-error2.png)

3. Нарушение UNIQUE (дубликат телефона):

![Ошибка 3: дубликат телефона](photos/stage05-error3.png)

4. Нарушение CHECK (цена < 0):

![Ошибка 4: CHECK цена](photos/stage05-error4.png)

5. Нарушение CHECK (дата окончания раньше начала):

![Ошибка 5: CHECK даты](photos/stage05-error5.png)

6. Нарушение CHECK (время окончания раньше начала):

![Ошибка 6: CHECK время](photos/stage05-error6.png)

7. Нарушение частичного UNIQUE (двойная запись — Б11):

![Ошибка 7: двойная запись](photos/stage05-error7.png)

8. Нарушение UNIQUE (зал занят — Б8):

![Ошибка 8: зал занят](photos/stage05-error8.png)

9. Нарушение UNIQUE (тренер занят — Б9):

![Ошибка 9: тренер занят](photos/stage05-error9.png)

## 5. Соответствие требованиям и бизнес-правилам

| Бизнес-правило / требование | Как проверено |
|---|---|
| Б1: у абонемента один клиент | FK `id_client` в `membership` → `client` |
| Б2: у клиента много абонементов | Связь 1:M, FK на стороне `membership` |
| Б3: цена абонемента ≥ 0 | `CHECK (price >= 0)` на `membership_type` |
| Б4: дата окончания ≥ даты начала | `CHECK (end_date >= start_date)` на `membership` |
| Б5: время окончания > начала | `CHECK (end_time > start_time)` на `lesson` |
| Б6: телефон клиента уникален | `UNIQUE (phone)` на `client` |
| Б7: название зала уникально | `UNIQUE (name)` на `hall` |
| Б8: зал не занят двумя занятиями одновременно | `UNIQUE (id_hall, lesson_date, start_time)` — частично; точное применение (пересечение интервалов) — триггер (этапы 4–5) |
| Б9: тренер не ведёт два занятия одновременно | `UNIQUE (id_trainer, lesson_date, start_time)` — частично; точное — триггер |
| Б10: запись только при активном абонементе | Логика приложения / триггер (CHECK не может читать другую таблицу) |
| Б11: нельзя записать клиента на одно занятие дважды | `UNIQUE (id_client, id_lesson)` на `booking` |
| Б12: число записей ≤ лимита мест | Логика приложения / триггер (CHECK не считает строки подзапросом) |
| Производительность П3 (записи клиента ≤ 250 мс) | Индекс `idx_booking_client(id_client, status, created_at)` |
| Производительность: поиск клиента по фамилии | Индекс `idx_client_name` на `client(lower(last_name))` |
| Производительность: свободные места на занятии | Частичный индекс `idx_booking_lesson_active(id_lesson) WHERE status <> 'отменено'` |
| Производительность: активный абонемент клиента | Частичный индекс `idx_membership_active(id_client, end_date) WHERE status = 'активен'` |

## Итог по этапу 5

- **7 таблиц** созданы в PostgreSQL 18, все в 3NF; типы соответствуют физической схеме этапа 4 (BIGINT IDENTITY для фактов, SMALLINT IDENTITY для справочников, NUMERIC(10,2) для цен, DATE/TIME для дат и времени, VARCHAR + CHECK для перечислений).
- **9 индексов** сверх PK/UNIQUE, у каждого — целевой запрос; 2 частичных индекса (активные абонементы, активные записи на занятие); 2 VIEW (`v_active_bookings`, `v_lesson_load`) для отчётов.
- **Б1–Б12 отражены:** 9 — декларативными ограничениями (PK, FK, UNIQUE, CHECK), 3 (Б8/Б9 точно, Б10, Б12) — триггерами / логикой приложения (CHECK не поддерживает подзапросы и обращения к другим таблицам).
- **БД наполнена** начальными данными (10 клиентов, 10 абонементов, 10 занятий, 10 записей, 4 типа абонемента, 4 тренера, 4 зала).
- **5 запросов** выполнены, результаты подтверждены скриншотами из Data Output.
- **9 проверок ограничений** выполнены, ошибки СУБД подтверждены скриншотами из Messages.