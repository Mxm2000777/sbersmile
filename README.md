# hti8

A new Flutter project.

## Подключение Go API

[OpenAPI-контракт](openapi.yaml) описывает все операции, которые фронтенд
ожидает от Fiber. Это стартовый контракт для согласования с бэкендером.
Flutter общается с Go по HTTP и JSON, а доступ к PostgreSQL через GORM
остаётся на сервере.

Запуск с моками по умолчанию:

```powershell
flutter run
```

Запуск с API на Android-эмуляторе:

```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080/api/v1
```

На физическом Android в той же сети укажите LAN-адрес машины с сервером.
Для HTTP на Android нужна debug-сборка. Для стенда используйте HTTPS, например
`--dart-define=API_BASE_URL=https://staging.example.org/api/v1`.
`API_BASE_URL` включает весь префикс маршрутов. При смене адреса нужно
перезапустить `flutter run` с новым аргументом.
[Сетевые адреса Android Emulator](https://developer.android.com/studio/run/emulator-networking-address)

Для первого запуска достаточно реализовать `GET /profile`, `/streak`,
`/achievements`, `/challenges` и `/rewards` относительно `/api/v1`.
Главная загружает их параллельно. Когда данных ещё нет, возвращайте начальный
профиль, пустой стрик и массивы `[]`. В кабинете запрос `GET /account`
возвращает `404`, если профиль пользователя ещё не заполнен.

### Что согласовать с бэкендером

- **Сессия.** `HttpGameService` принимает `accessToken` — функцию, которая
  возвращает текущий токен для каждого запроса. Когда авторизация будет
  готова, передайте эту функцию при создании сервиса в `lib/main.dart`.
  Для первого локального прогона
  сервер может обслуживать отдельного демо-пользователя. На стенде API получает
  пользователя из авторизованной сессии. Для Flutter Web разрешите origin
  фронтенда, заголовок `Authorization` и методы API в CORS.
- **Ответы.** Используйте имена JSON-полей из OpenAPI, строковые ID, даты
  календаря `YYYY-MM-DD` и временные метки RFC 3339 с часовым поясом.
  Ошибку можно вернуть как `{"code":"REWARD_LOCKED","message":"..."}` с
  подходящим HTTP-статусом. Для недоступного пользователю ресурса используйте
  `403` или `404` по правилам сервера.
- **Начисления и повторные запросы.** Источник XP — подтверждённая оплата
  на сервере. Обе операции сбора XP должны учитывать каждую оплату один
  раз. После тайм-аута клиент может повторить запрос. Используйте транзакцию
  и уникальный ключ выдачи для оплаты или награды. Повторный запрос промокода
  возвращает уже выданный код. После успешного изменения следующий GET
  возвращает новое состояние.
- **Игровые поля.** Челлендж с `joined: true` и `progress: 0` уже активен.
  Для полученного достижения передайте `claimed_at` и `reward_id`, если
  к нему привязана награда. `reward_id` должен совпадать с ID в `GET /rewards/{id}`.
  Для рейтинга верните `current_user`, даже если пользователь за пределами
  первой страницы. Положительный `position_change` означает подъём.

## Карта магазинов с оплатой улыбкой

На главной нажмите «Где платить улыбкой». Страница `/stores-map` показывает
карту 2ГИС с центром в Якутске. Карта работает на Android и iOS, требует интернет.

Подтверждённые точки добавляйте в список `smileStores` в
[`lib/core/smile_stores.dart`](lib/core/smile_stores.dart). В файле есть
закомментированный пример: `id`, `name`, `address`, `latitude` (широта),
`longitude` (долгота). Для каждого адреса нужен уникальный `id`.
После изменения данных выполните Hot Restart. Метки и карточки адресов появятся
автоматически. Сейчас список пуст: неподтверждённых точек на карте нет.

Ключ 2ГИС настроен в `twoGisApiKey` в том же файле. Его можно переопределить:
`flutter run --dart-define=TWOGIS_API_KEY=ваш_ключ`.
У ключа должен быть доступ к **Map Tiles API / MapGL JS API**.
Если карта не загрузилась, проверьте интернет, доступ и ограничения ключа в
кабинете 2ГИС. Документация: https://docs.2gis.com/mapgl/start/first-steps.

После добавления WebView нужен полный перезапуск `flutter run` (Hot Reload
недостаточно). При ошибке Flutter о symlink на Windows включите Developer Mode
в параметрах Windows и повторите `flutter pub get`.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
