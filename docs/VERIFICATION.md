# Verificación

- **Python** comprueba fechas y días programados, conservación del historial, rachas y reglas de recomendación.
- **FastAPI, Firebase Auth y PostgreSQL** se prueban en Compose. Las pruebas comprueban registro, inicio de sesión, rechazo de tokens inválidos, aislamiento por cuenta, concurrencia de registros diarios, recordatorios, zonas horarias e historial después de volver a iniciar sesión.
- **Flutter** pasa análisis estático y pruebas de widgets para la lista de hábitos, la validación del formulario y los controles de estadísticas.
- **Chromium** recorre el tablero compilado en Flutter. Prueba el registro diario y sus estadísticas en escritorio, y crea un hábito con recordatorio en un viewport móvil.
- **Android** se verifica con la compilación del APK de depuración. El APK se instaló en un emulador Android 15, donde se probó el acceso de demostración, el registro diario, su efecto en el progreso y la entrega de una notificación del sistema con la app en segundo plano. [Captura en Android](android.png).

La prueba de reinicio confirma que Firebase restaura la cuenta y PostgreSQL conserva su hábito y su sesión registrada. Las cuentas y hábitos de las pruebas se crean dentro de un entorno desechable. La captura del tablero muestra la cuenta de demostración y sus tres hábitos de ejemplo.
