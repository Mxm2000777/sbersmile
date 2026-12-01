# hti8

A new Flutter project.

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
