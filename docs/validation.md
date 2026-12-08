# Validación del kit

Pruebas realizadas el 7 de diciembre de 2026, con ejemplos ficticios y una instancia de prueba independiente:

- `tests/Test-Offline.ps1`: 28 comprobaciones en Windows PowerShell 5.1. Incluyen separación de la instancia, rechazo de configuración incompleta, aislamiento de bloqueos por instancia, zona horaria, horario, fin de semana, resultados incompletos, copias estables, día terminado, entrega sin confirmar y espera entre reintentos. No ejecutan VMware, correo, un modelo ni una tarea programada.
- `tests/check_package.py`: auditoría de tipos y ubicaciones de archivos, configuración pública sin destinatarios/autorizaciones, patrones de datos privados, JSON y enlaces locales. Complementada con revisión del contenido; no sustituye una auditoría humana de futuras contribuciones.
- `tests/test-linux.sh`: instalación desde el archivo público fijado, comprobación SHA256 de fuente y Node, `npm ci` con lockfile, validación de portales sin errores, cifrado y descifrado comparados, conservación del historial de envíos, reinstalación/restauración limpia y rechazo de sobrescritura. Usa `CAREEROPS_HOME` en una carpeta temporal; no cambia el home del usuario ni su instalación existente.
- El wrapper del escáner se probó con un escáner sintético que termina correctamente y otro que falla. Solo el caso correcto publica la marca de finalización. Esto no certifica la disponibilidad de portales externos.
- El launcher WScript proviene de una rutina real donde se reprodujo el destello de Windows Terminal y se comprobó su ausencia después del cambio, incluso con un proceso hijo. La prueba se repite en cada nueva instalación porque depende de Windows y sus políticas.

## Reproducir

Windows, desde el checkout:

```powershell
./tests/Test-Offline.ps1
python ./tests/check_package.py
```

Ubuntu x86_64, con los prerrequisitos de instalación:

```bash
bash tests/test-linux.sh
```

La prueba Linux descarga dependencias fijadas y usa espacio temporal. No realiza búsquedas de trabajo ni envía datos a correo/Drive. Las integraciones con IA, VMware, Gmail y Drive, la autorización de cada destino y el retest completo corresponden a cada instancia. Estos resultados no habilitan automáticamente la programación de un amigo.
