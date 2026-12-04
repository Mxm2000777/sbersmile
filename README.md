# Сберсмайл

Ссылка на сайт: [sbersmile-panpun.msk1.amvera.tech](https://sbersmile-panpun.msk1.amvera.tech/)
Ссылка на сайт-админку: https://sbersmile-panpun.msk1.amvera.tech/admin/

Хакатонный прототип программы лояльности для оплаты улыбкой. В репозитории есть мобильное приложение, лендинг и веб-админка, которая имитирует кассу и показывает метрики.

[Лендинг](https://sbersmile-panpun.msk1.amvera.tech/) · [Скачать APK](https://sbersmile-panpun.msk1.amvera.tech/sbersmile.apk) · [Админка](https://sbersmile-panpun.msk1.amvera.tech/admin/) · [Технологический стек](docs/stack.md)

## Реализованные функции

| Где | Что работает |
|---|---|
| Мобильное приложение | Регистрация, вход, выход и редактирование профиля. XP, уровни, серии оплат, достижения, челленджи, рейтинг, награды и промокоды. |
| Карта и уведомления | Офлайн-карта Якутска с демонстрационными точками, список адресов и локальные напоминания о серии оплат. |
| UDS | Привязка карты по коду UDS и проверка баланса. При включённом режиме подарков администратор может начислить участнику 50 баллов UDS за демооплату. |
| Админка | Тестовые оплаты улыбкой и обычным способом, выбор участника, публикация челленджей с выбором иконки. |
| Аналитика | MAU за 30 дней, Retention D7 и D30, доля пользователей с завершённым достижением и доля оплат улыбкой по сумме записанных оплат. Долю оплат можно посмотреть по всем участникам или по одному клиенту. |
| Лендинг | Страница проекта с логотипом, маскотом и скачиванием Android APK. |

Демо сценарий проходит через админку. Запись тестового платежа обновляет игровой прогресс без банковского списания. Для подарков UDS нужны рабочие учётные данные партнёра.

## Установка и запуск

Для разработки нужны Git, Flutter 3.50.1, Android Studio с Android SDK и эмулятором либо Android-устройство. Для локального API нужны Go 1.26 и PostgreSQL. Для сборки лендинга понадобится Node.js 24.

```powershell
git clone --branch frontend-backend https://github.com/Mxm2000777/sbersmile.git
cd sbersmile
flutter doctor
flutter pub get
```

### Мобильное приложение

Запусти эмулятор в Android Studio или подключи телефон с включённой отладкой по USB. В Android debug-сборке приложение по умолчанию использует Go API на Amvera.

```powershell
flutter devices
flutter run -d emulator-5554
```

Подставь идентификатор своего устройства из `flutter devices`. Для Android-эмулятора и API на том же компьютере запусти локальный сервер по инструкции ниже и передай его адрес явно.

```powershell
flutter run -d emulator-5554 --dart-define=GO_API_BASE_URL=http://10.0.2.2:3000/api/v1/game
```

Для локального демо с моками можно запустить отладочную сборку с пустым адресом Go API.

```powershell
flutter run -d emulator-5554 --dart-define=GO_API_BASE_URL=
```

Чтобы установить готовую сборку на телефон, скачай APK с лендинга и открой файл на устройстве. Для сборки своего демонстрационного APK укажи HTTPS-адрес API явно. Результат появится в `build/app/outputs/flutter-apk/app-release.apk`. В проекте для этой сборки используется отладочная подпись Android.

```powershell
flutter build apk --release --dart-define=GO_API_BASE_URL=https://sbersmile-panpun.msk1.amvera.tech/api/v1/game
```

### Локальные Go API и PostgreSQL

1. Запусти PostgreSQL. В pgAdmin создай роль с правом входа `sbersmile`, задай ей пароль и создай базу `sbersmile` с этой ролью в качестве владельца.
2. В PowerShell из корня репозитория создай локальный файл окружения.

   ```powershell
   cd backend/go
   Copy-Item .env.example .env
   notepad .env
   ```

3. Укажи `DB_PASSWORD` для созданной роли и задай `ADMIN_LOGIN` для входа в админку, например `admin@example.test`. Если параметры PostgreSQL отличаются от шаблона, обнови `DB_HOST`, `DB_PORT`, `DB_USER` и `DB_NAME`. Каждая строка файла имеет вид `ИМЯ=значение` без кавычек.
4. В том же терминале загрузи настройки, сгенерируй JWT-секрет и хеш пароля администратора, затем запусти сервер. Пароль администратора выбираешь при запуске. Для постоянного стенда сохраняй секрет и хеш в защищённом окружении.

   ```powershell
   Get-Content .env | Where-Object { $_ -match '^[A-Z_]+=' } | ForEach-Object {
     $name, $value = $_ -split '=', 2
     [Environment]::SetEnvironmentVariable($name, $value, 'Process')
   }
   $jwtBytes = New-Object byte[] 32
   $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
   $rng.GetBytes($jwtBytes)
   $rng.Dispose()
   $env:JWT_SECRET = [Convert]::ToBase64String($jwtBytes)
   $password = Read-Host 'Пароль администратора' -AsSecureString
   $login = [pscredential]::new($env:ADMIN_LOGIN, $password)
   $env:ADMIN_PASSWORD_HASH = ($login.GetNetworkCredential().Password | go run ./cmd/hash-password).Trim()
   go run .
   ```

По умолчанию API слушает `http://127.0.0.1:3000/api/v1/game` и создаёт таблицы при первом запуске. Для UDS добавь `UDS_COMPANY_ID` и `UDS_API_KEY` в окружение сервера. Для подарков вдобавок задай `UDS_DEMO_GIFTS=true`. Храни `.env` и ключи только локально или в секретах хостинга.

### Локальная админка

Оставь процесс Go запущенным. Во втором терминале из корня проекта выполни:

```powershell
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 5175 -t lib/admin_main.dart --dart-define=GO_API_BASE_URL=http://127.0.0.1:3000/api/v1/game
```

Открой [локальную админку](http://127.0.0.1:5175/) и войди с логином и паролем из предыдущего шага. Чтобы провести тестовую оплату, сначала зарегистрируй участника в мобильном приложении на том же API.

### Локальный лендинг

Из корня проекта собери лендинг в `build/preview/landing`. Затем в терминале с настроенными переменными Go останови сервер, укажи абсолютный путь к `build/preview` в `WEB_ROOT` и снова выполни `go run .` из `backend/go`.

```powershell
New-Item -ItemType Directory -Force build/preview/landing | Out-Null
Copy-Item web/landing/public/* build/preview/landing/ -Recurse -Force
npx --yes --package typescript@5.9.3 tsc web/landing/main.ts --strict --target ES2022 --module ES2022 --outDir build/preview/landing
```

Лендинг откроется по адресу [http://127.0.0.1:3000/](http://127.0.0.1:3000/). Админка в режиме разработки по-прежнему доступна на порту 5175.

### Проверки

Из корня проекта:

```powershell
flutter analyze
flutter test
cd backend/go
go test ./...
```

## Развёртывание на Amvera

Один контейнер собирает Go API, Flutter-админку и лендинг. Go раздаёт их на одном домене по `/api/v1/game`, `/admin/` и `/`. Порт `8080` указан в [amvera.yml](amvera.yml), этапы сборки описаны в [Dockerfile](Dockerfile).

В настройках проекта Amvera задай `DB_HOST`, `DB_PORT`, `DB_USER`, `DB_NAME`, `DB_PASSWORD`, `JWT_SECRET`, `ADMIN_LOGIN` и `ADMIN_PASSWORD_HASH`. Для управляемой PostgreSQL в том же регионе используй внутреннее имя `cnpg-<проект>-rw` и `DB_SSLMODE=disable`. Для внешней базы применяется `verify-full`. Если схема уже мигрирована и роль базы ограничена, укажи `DB_AUTO_MIGRATE=false`.

При подключённом GitHub выбери ветку `frontend-backend`. При использовании Git-репозитория Amvera отправь коммит из этой ветки в `master` проекта. Для публикации нового APK положи его в `web/landing/public/sbersmile.apk` перед сборкой контейнера.

Для серверных аватарок нужна колонка `users.avatar`. Go добавит её при запуске с включённым `DB_AUTO_MIGRATE`. Если рабочая роль базы ограничена, предварительно запусти штатную миграцию ролью с правами на изменение схемы.

### Чат GigaChat

Чат открывается с главного экрана после входа игрока. Для включения добавь в Amvera секрет `GIGACHAT_AUTH_KEY` с ключом авторизации. `GIGACHAT_SCOPE` по умолчанию равен `GIGACHAT_API_PERS`. [Получение ключа GigaChat](https://developers.sber.ru/docs/ru/gigachat/individuals-quickstart)

Если контейнеру нужен корневой сертификат НУЦ Минцифры, добавь его в обычную переменную `GIGACHAT_CA_PEM` и перезапусти приложение. Для однострочного поля закодируй весь PEM-файл в Base64 и добавь в начале строки `base64:`. [Документация по сертификатам](https://developers.sber.ru/docs/ru/gigachat/certificates)

Приложение передаёт до пяти последних сообщений для контекста. Go API хранит ключ и ограничивает частоту запросов до пяти в минуту на игрока. История чата остаётся в памяти экрана.

[Go API и миграции](backend/go/README.md) · [OpenAPI](openapi.yaml) · [Интеграция UDS](integrations/uds/README.md)

## Команда

| Участник | Роль |
|---|---|
| Егоров Алексей | Mobile-разработчик |
| Охлопкова Алёна | Дизайнер |
| Григорьев Максим | Менеджер |
| Дьяковский Артемий | Backend-разработчик |
