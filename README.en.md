# PRADOX

[Documentación en español](README.md)

PRADOX is a habit tracker for Android and the browser. It lets users schedule habits, check off daily sessions, review 7- and 30-day completion statistics, and receive rule-based recommendations. Firebase Authentication provides account identity. FastAPI and PostgreSQL store each account's habits, completion history, and reminder inbox.

## Run locally

With Python 3 and Docker Compose v2, run `python scripts/configure.py` and `docker compose up -d --build --wait --wait-timeout 180` at the repository root. Open the [local dashboard](http://127.0.0.1:8085/) and select **Explorar con datos de ejemplo** to try it with a disposable account. The default timezone is `America/Bogota` and can be changed from the settings menu.

Set a reminder time on a habit to see overdue sessions in the inbox while the app is open. Android also supports device notifications with inexact alarms. Archiving preserves history and removes the habit from today's checklist.

## Android build

After installing Flutter 3.44.0 and the Android SDK, run `flutter pub get --enforce-lockfile` and `flutter build apk --debug` under `mobile/`. Launch the APK in Android Studio's emulator while Compose runs on the host. The app defaults to `http://10.0.2.2:8085`. The [Spanish instructions](README.md) include the USB device setup.

[Swagger](http://127.0.0.1:8085/api/docs) · [CI builds](https://github.com/Danniel0663/PRADOX/actions/workflows/ci.yml) · [Verification](docs/VERIFICATION.md)

Author: **Danniel** · [Danniel0663](https://github.com/Danniel0663)
