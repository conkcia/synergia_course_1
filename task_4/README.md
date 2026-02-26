# Кейс-задача №4 (WEB-архитектура: Delphi 10.2 + IIS + MS SQL Server)

В папке `task_4` размещено решение кейса:

- анализ рынка ПО/информационных систем, построенных по архитектуре WEB‑приложений;
- пример WEB‑приложения на Delphi 10.2 (WebBroker ISAPI DLL) под MS Internet Information Server (IIS);
- база данных для WEB‑приложения в MS SQL Server + SQL‑скрипт создания схемы.

## 1) Анализ рынка WEB‑систем

Документ с обзором и сравнением систем:

- `docs/market_review.md`

## 2) Демонстрационное WEB‑приложение

Тема: **мини‑сервис заметок** (Notes) для компании: хранение/просмотр/создание/редактирование/удаление заметок.

- **Архитектура**: WEB‑приложение (HTTP API + простая HTML‑страница)
- **Технологии**: Delphi 10.2 WebBroker (ISAPI DLL), FireDAC, MS SQL Server
- **Развёртывание**: IIS (ISAPI Extension)

Исходники:

- `delphi/WebNotesIIS/`

### Маршруты (эндпоинты)

- `GET /` — HTML‑страница (минимальный интерфейс)
- `GET /api/notes` — список заметок (JSON)
- `GET /api/notes/{id}` — одна заметка (JSON)
- `POST /api/notes` — создать заметку (JSON body)
- `PUT /api/notes/{id}` — обновить заметку (JSON body)
- `DELETE /api/notes/{id}` — удалить заметку

## 3) База данных (MS SQL Server)

Скрипты:

- `db/schema_mssql.sql` — создание БД и таблиц
- `db/sample_data_mssql.sql` — пример данных

## 4) Как запустить (кратко)

### Шаг A. Создать БД в MS SQL Server

1. Откройте `db/schema_mssql.sql` в SSMS и выполните.
2. (Опционально) выполните `db/sample_data_mssql.sql`.

### Шаг B. Собрать ISAPI DLL в Delphi 10.2

1. Откройте проект `delphi/WebNotesIIS/WebNotesIIS.dpr` в Delphi 10.2.
2. Соберите **Release / Win32** (или Win64 — по настройке IIS).
3. На выходе получите DLL (ISAPI) и рядом положите конфиг:
   - `config.ini` (можно взять `config.ini.example` и переименовать).

### Шаг C. Развернуть в IIS

Общий сценарий:

1. В IIS создайте сайт/приложение (виртуальный каталог) и укажите физический путь на папку с DLL.
2. Включите роль/компоненты IIS для ISAPI:
   - **ISAPI Extensions**
   - **ISAPI Filters**
3. Добавьте **Handler Mapping** для DLL (ISAPI-dll), либо разрешите выполнение ISAPI в настройках.
4. В Application Pool выставьте:
   - **Enable 32-bit Applications** = `True` (если DLL Win32)
5. Откройте в браузере:
   - `http://<host>/<app>/WebNotesIIS.dll/`

## 5) Примечание про SQL-экспорт

В кейсе упомянут экспорт схемы из MySQL Workbench. Для MS SQL Server принцип тот же: **схема БД предоставлена в виде SQL‑скрипта** (`db/schema_mssql.sql`), который содержит определения таблиц, индексов и связей.

## 6) Как отдать ответ ссылкой на GitHub

Если нужно сдать именно ссылку:

1. Создайте репозиторий на GitHub.
2. Загрузите папку `task_4` (и при необходимости весь проект) в репозиторий.
3. В ответе на задание приложите ссылку на репозиторий.

