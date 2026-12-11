# PRADOX

[English documentation](README.en.md)

PRADOX ayuda a programar hábitos, registrar su cumplimiento y mantener una rutina. La aplicación Flutter comparte el tablero entre Android y el navegador. FastAPI gestiona los hábitos y el historial en PostgreSQL, con cuentas de Firebase Authentication.

[![PRADOX CI](https://github.com/Danniel0663/PRADOX/actions/workflows/ci.yml/badge.svg)](https://github.com/Danniel0663/PRADOX/actions/workflows/ci.yml)

**[Abrir demo pública](https://danniel0663.github.io/PRADOX/)** · Sin registro

Empieza con hábitos de ejemplo o crea los tuyos. Puedes marcar sesiones, comparar el progreso de 7 y 30 días, cambiar la zona horaria y usar la bandeja de recordatorios. La demo guarda los cambios en este navegador. El entorno local permite probar cuentas de Firebase, persistencia en PostgreSQL y los avisos del dispositivo con el cliente Android. [Ver el cliente Android](docs/android.png).

![Rutina diaria de PRADOX con sesiones pendientes, progreso semanal y recomendación](docs/dashboard.png)

[Vista móvil en Chromium](docs/movil.png)

## Ejecutar en local

Requisitos: Git, Python 3 y Docker con Compose v2.

```powershell
git clone https://github.com/Danniel0663/PRADOX.git
cd PRADOX
python scripts/configure.py
docker compose up -d --build --wait --wait-timeout 180
```

Abre [PRADOX](http://127.0.0.1:8085/) y pulsa **Explorar con datos de ejemplo** para recorrer el flujo con una cuenta desechable. También puedes crear una cuenta local y empezar con el historial vacío.

1. Crea un hábito y selecciona los días programados. La hora de recordatorio es opcional.
2. Marca una sesión en **Hoy** y revisa su efecto en **Progreso**. Puedes consultar 7 o 30 días.
3. Si ya pasó la hora de un hábito de hoy que sigue pendiente, **Recordatorios** muestra el aviso y permite marcarlo como leído.
4. Edita el nombre, la categoría o la hora. Archiva el hábito cuando dejes de practicarlo. El historial se conserva. Para cambiar sus días, crea un hábito con el nuevo calendario.

El panel actualiza los avisos cada 30 segundos mientras está abierto. Las recomendaciones usan el cumplimiento semanal y las rachas de la cuenta. La zona inicial es `America/Bogota` y se puede cambiar desde el menú. [Swagger](http://127.0.0.1:8085/api/docs) · [Estado de la API](http://127.0.0.1:8085/api/ready).

## Cliente Android

El APK de depuración se genera con Flutter 3.44.0 para Android 8.0 o superior. [Captura en Android 15](docs/android.png). Descárgalo desde los artefactos de una [ejecución de CI](https://github.com/Danniel0663/PRADOX/actions/workflows/ci.yml) o compílalo con Flutter y Android SDK:

```powershell
cd mobile
flutter pub get --enforce-lockfile
flutter build apk --debug
```

El APK apunta a `http://10.0.2.2:8085`, la dirección del equipo anfitrión desde el emulador de Android Studio. Para usar un dispositivo conectado por USB con la API local, ejecuta `adb reverse tcp:8085 tcp:8085` y compila con `flutter build apk --debug --dart-define=API_BASE_URL=http://127.0.0.1:8085`.

En Android puedes habilitar los avisos del dispositivo desde **Recordatorios**. Se programan con alarmas locales según los días y la zona del perfil. Android puede retrasar la entrega por sus políticas de batería. El panel web usa su bandeja integrada.

## Datos y verificación

Compose publica la app en loopback. Firebase Auth usa el [emulador oficial](https://firebase.google.com/docs/emulator-suite/connect_auth) para el entorno local. PostgreSQL guarda los hábitos, completados y avisos. El emulador exporta las cuentas en un volumen local cuando se detiene correctamente. Usa `docker compose down` para detener ambos servicios conservando sus volúmenes. Las sesiones del cliente duran hasta que se cierra la app o expira el token.

Consulta [las pruebas y sus alcances](docs/VERIFICATION.md) para distinguir los flujos ejecutados en Chromium de la compilación de Android. El código del cliente está en `mobile/`, la API en `pradox/` y el entorno Firebase en `firebase/`.

Autor: **Danniel** · [Danniel0663](https://github.com/Danniel0663)
