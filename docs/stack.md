# Технологический стек Сберсмайла

[Вернуться к README и инструкциям запуска](../README.md)

| Часть проекта | Технологии | Назначение |
|---|---|---|
| Мобильное приложение | Flutter, Dart, Material UI, go_router | Экраны Android-приложения, навигация и геймификация. |
| Веб-админка | Flutter Web, Dart | Управление демооплатами и челленджами, просмотр метрик. |
| Лендинг | HTML, CSS, TypeScript, Node.js | Публичная страница проекта. TypeScript компилируется в JavaScript при сборке. |
| API | Go 1.26, Fiber v3 | HTTP API, проверка прав, игровой прогресс и раздача веб-сборки. |
| Хранение | PostgreSQL, GORM, pgx | Профили, события оплат и активности, достижения, награды и расчёт метрик. |
| Авторизация | JWT, Argon2id | Серверные сессии и хеширование паролей. |
| Карта | OpenStreetMap, PMTiles, Protomaps, Leaflet, WebView | Офлайн-карта Якутска и метки магазинов в мобильном приложении. |
| Лояльность | UDS API | Привязка карты партнёра, баланс и демоподарки. |
| Уведомления | flutter_local_notifications, timezone | Планирование локальных напоминаний о серии оплат. |
| Развёртывание | Docker, Amvera Cloud | Единый контейнер для API, лендинга и админки. |

Приложение и админка используют Go и PostgreSQL. Отладочную сборку приложения можно запустить с локальными моками.

Карта Якутска входит в приложение как архив PMTiles из [Protomaps Basemaps](https://docs.protomaps.com/basemaps/downloads). Данные [OpenStreetMap распространяются по ODbL](https://opendatacommons.org/licenses/odbl/1-0/).

## Где находится код

| Путь | Содержимое |
|---|---|
| [lib/main.dart](../lib/main.dart) | Точка входа мобильного приложения. |
| [lib/admin_main.dart](../lib/admin_main.dart) | Точка входа веб-админки. |
| [backend/go](../backend/go) | Go API, модели GORM и SQL-запросы. |
| [web/landing](../web/landing) | Исходники и статические файлы лендинга. |
| [backend/go](../backend/go) | API на Go и миграции PostgreSQL. |
| [Dockerfile](../Dockerfile) и [amvera.yml](../amvera.yml) | Сборка контейнера и настройки Amvera. |
