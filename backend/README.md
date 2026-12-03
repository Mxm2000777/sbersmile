# Firebase-бэкенд СберУлыбки

Архивная инструкция. Текущие приложение и админка используют [Go API](go/README.md).

Firebase Auth выдаёт сессию игроку или администратору. Firebase Cloud Functions
проверяет токен, обрабатывает запросы и хранит состояние в Cloud Firestore.
Доступ к документам напрямую из клиентских приложений закрыт правилами Firestore.
Пользовательские маршруты используют формы JSON из [openapi.yaml](../openapi.yaml).

## Локальный запуск

Нужны Node.js 22, Java 21 или новее и Flutter. Команды для PowerShell из корня
репозитория:

```powershell
cd backend
$env:FIREBASE_EMULATORS_PATH = Join-Path (Get-Location) '.firebase/emulators'
$env:FUNCTIONS_DISCOVERY_TIMEOUT = '40'
npm.cmd ci --prefix functions
npm.cmd install --prefix .firebase/cli firebase-tools@15.37.0
node .firebase/cli/node_modules/firebase-tools/lib/bin/firebase.js emulators:start --project demo-sbersmile --only auth,firestore,functions
```

На Windows с Android Studio можно использовать её Java. Если `java -version`
показывает старую версию, задай `JAVA_HOME` на папку `jbr` внутри установки
Android Studio и добавь `$env:JAVA_HOME\bin` в начало `PATH` этого терминала.

Для локального стенда используется проект `demo-sbersmile`. Зайди в Emulator
Suite на `http://localhost:4000/auth`, создай пользователя с email и паролем.
В терминале из корня проекта выдай ему роль:

```powershell
node backend/functions/assign-local-admin.js admin@example.test
```

В двух отдельных терминалах из корня проекта запусти клиент и админку. Каждый
получит свой браузерный origin, поэтому гостевой и админский вход независимы.

```powershell
$firebaseDemo = @(
  '--dart-define=API_BASE_URL=http://127.0.0.1:5001/demo-sbersmile/us-central1/api/api/v1'
  '--dart-define=FIREBASE_EMULATOR_HOST=127.0.0.1'
  '--dart-define=FIREBASE_PROJECT_ID=demo-sbersmile'
  '--dart-define=FIREBASE_APP_ID=1:1234567890:web:0123456789abcdef'
  '--dart-define=FIREBASE_API_KEY=demo-api-key'
  '--dart-define=FIREBASE_MESSAGING_SENDER_ID=1234567890'
)
flutter run -d chrome --web-port=5173 @firebaseDemo
# Во втором терминале повтори определение $firebaseDemo и запусти:
flutter run -d chrome --web-port=5174 -t lib/admin_main.dart @firebaseDemo
```

Для Android-эмулятора используй `10.0.2.2` в двух адресах вместо `127.0.0.1`.
Укажи идентификатор приложения Android вместо Web App ID.

## Сценарий защиты

1. В клиенте открой личный кабинет и сохрани имя и email. Пользователь появится
   в админке после обновления списка участников.
2. В админке войди и опубликуй челлендж «Две оплаты улыбкой». Укажи цель 2 и
   демо-промокод как награду.
3. В клиенте открой «Активность» → «Челленджи» → «Доступные» и вступи.
4. В админке дважды симулируй оплату для выбранного участника. Сервер обновит
   XP, стрик и прогресс. За оплату начисляется 50 XP, за завершение челленджа
   ещё 25 XP. Две оплаты в один день добавляют один день к стрику.
5. Обнови список челленджей. В завершённых появится задание, а во вкладке
   «Награды» можно получить демо-промокод.

Проверка API через работающие эмуляторы:

```powershell
node backend/functions/check-demo.js
```

## Сборка для облачного проекта

Для проекта `sbersmile` используется локальный файл `.env.firebase.web.json`
в корне репозитория. Он содержит параметры зарегистрированного веб-приложения
и адрес функции `api` в регионе `us-central1`. При сборке Flutter передай
параметры из этого файла:

```powershell
flutter build web --dart-define-from-file=.env.firebase.web.json --output build/sbersmile-web
flutter build web --dart-define-from-file=.env.firebase.web.json --target lib/admin_main.dart --output build/sbersmile-admin-web
```

Для запросов в облако нужно включить Anonymous и Email/Password, создать
Firestore и опубликовать функцию `api`. Для публикации Functions нужен
тариф Blaze. Параметр `FIREBASE_EMULATOR_HOST` используется при локальном
запуске с демо-проектом.

Интеграции Firebase Cloud Messaging и GigaChat пока не входят в сценарий
защиты. GigaChat при необходимости вызывается отдельной Cloud Function.

## Локальный API с облачными Firebase Auth и Firestore

Этот режим сохраняет тестовые данные в облачный проект `sbersmile`.
Запускается только эмулятор Functions, а Auth и Firestore используются
из облака. CLI должен быть авторизован в проекте. Из папки `backend/`:

```powershell
$env:FUNCTIONS_DISCOVERY_TIMEOUT = '75'
node .firebase/cli/node_modules/firebase-tools/lib/bin/firebase.js emulators:start --project sbersmile --only functions --config firebase.cloud-test.json --inspect-functions 9231
```

Для Flutter Web и админки используй параметры веб-приложения `sbersmile`
и адрес API `http://127.0.0.1:5002/sbersmile/us-central1/api/api/v1`.
Для Android-эмулятора используй параметры зарегистрированного
Android-приложения и адрес `http://10.0.2.2:5002/sbersmile/us-central1/api/api/v1`.
Параметр `FIREBASE_EMULATOR_HOST` здесь не нужен, чтобы клиенты использовали
облачный Firebase Auth. Для админки нужен облачный пользователь с ролью
`admin: true`, назначенной в Firebase Auth.

Для запуска Android-эмулятора в debug-режиме с облачным Firebase выполни
`flutter run --dart-define=GO_API_BASE_URL=` из корня репозитория. Клиент
автоматически входит в Firebase как гость. При повторном запуске Firebase
сохраняет сессию и прогресс.
Локальный API на порту 5002 должен быть запущен. При наличии нескольких
устройств выбери Android-эмулятор в списке Flutter.

Для Flutter Web и админки используется локальная конфигурация
`.env.firebase.cloud-web.json`:

```powershell
flutter run -d edge --web-port=5175 -t lib/admin_main.dart --dart-define-from-file=.env.firebase.cloud-web.json
```

Достижения в «Активности» поставляются с API. Во вкладку челленджей попадают
задания, опубликованные через админку.
