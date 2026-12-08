# Arquitectura y contratos

## Fronteras

| Capa | Responsabilidad | Datos |
| --- | --- | --- |
| Repositorio público | Plantillas, instalador, scripts y documentación | Ejemplos sintéticos y versiones fijadas |
| Instancia Windows | Configuración privada, programación y control de la VM | `config.local.json`, `private/`, estado y evidencia |
| VM Ubuntu | Ejecutar el escáner Node y preparar el respaldo cifrado | `~/kit`, `~/career-ops`, `~/resultados` |
| Agente Windows y conectores | Revisar las ofertas y realizar integraciones autorizadas | Sesiones del dueño, con permisos explícitos |
| Respaldo | Recuperar la instancia | Archivo cifrado y material de recuperación separado |

`Initialize-Instance.ps1` copia plantillas y scripts a un destino fuera del repositorio. Esa copia es independiente: cambiar o eliminar el checkout público no debe romper una instancia ya preparada. Las actualizaciones se hacen deliberadamente, conservando datos y repitiendo las pruebas afectadas.

En Ubuntu, `~/kit` contiene los recursos y la configuración necesarios para la instalación y ejecución; `~/career-ops` contiene el upstream fijado; `~/resultados` conserva resultados y evidencias de la búsqueda. Revisar la configuración efectiva de la instancia antes de mover archivos entre host y VM.

## Contrato de ejecución

La rutina resuelve la fecha en la zona horaria configurada, consulta el estado del día, verifica disponibilidad del entorno y ejecuta únicamente el trabajo pendiente. Conserva un checkpoint por tanda y un registro separado del resultado de cada fuente. Una ejecución interrumpida reanuda lo pendiente sin repetir entregas confirmadas.

La búsqueda recorre el alcance acordado con el usuario. No se detiene al reunir una cantidad arbitraria de ofertas. Para cada candidata revisa la ficha completa, la ubicación y el formulario de postulación. Un formulario no encontrado o inaccesible queda identificado para revisión; no se presenta como una postulación verificada. Los errores de fuente se informan por separado de las fuentes consultadas sin coincidencias.

La caché es versionada y vence a los siete días. Un cambio de criterio, versión de esquema o vencimiento exige invalidar o reconstruir las entradas afectadas. Los checkpoints deben permitir identificar el criterio y el estado del recorrido al que pertenecen.

## Contrato de programación

La referencia programa días hábiles a las 08:35, una comprobación inmediata al iniciar sesión y otra recurrente cada 30 minutos. Los disparadores consultan la misma fecha local y el mismo estado. Una búsqueda completada y un correo confirmado se deduplican por día; un intento fallido respeta un intervalo de reintento de cuatro horas. Cambiar la zona horaria requiere comprobar también la interpretación del Programador de tareas de Windows.

La tarea usa WScript con `Iniciar-rutina.js` para iniciar sin ventana visible. La VM se apaga al terminar únicamente cuando la ejecución actual fue quien la encendió. Una VM que el usuario ya tenía encendida permanece encendida. Debe existir evidencia de validación de configuración y un `retest-completo.json` aprobado antes de registrar la tarea.

## Contrato del adaptador de IA

`agent.executable` y `agent.arguments` seleccionan el ejecutable y sus argumentos. Codex CLI es la referencia, no una garantía de compatibilidad con cualquier CLI. El adaptador debe conservar instrucciones, rutas, estados de salida, logs privados, reanudación y límites de permisos. El código de salida exitoso del proceso no sustituye la evidencia de que la búsqueda produjo un resultado completo.

La rutina completa de referencia requiere Gmail y Drive autorizados. Tener un conector disponible en una aplicación no demuestra que exista dentro del CLI de Windows que ejecuta la entrega. Comprobar lectura, identidad de cuenta y cada operación necesaria en ese contexto exacto. Cuando una aprobación requiere presencia humana, conservar el trabajo y mostrar el paso pendiente. El escaneo manual Ubuntu puede probarse sin esos conectores; reemplazar los servicios de entrega o respaldo es una adaptación aún no implementada.

## Contrato de entrega y respaldo

La entrega conserva una identidad estable que permite deduplicación. Antes de repetir un envío cuyo resultado fue incierto, reconciliar el registro local con el servicio de correo. Un error de confirmación no prueba que el envío haya fallado.

El respaldo utiliza GPG con AES256 y se prueba mediante descifrado y comparación de contenido. La clave o frase de recuperación se conserva fuera del equipo respaldado. Drive recibe únicamente el archivo cifrado, en un destino privado autorizado; la verificación remota compara bytes y hash. Los pasos y límites operativos están en [recovery.md](recovery.md).

## Adaptaciones

Un host Linux puede reemplazar el control VMware y el Programador de tareas por servicios nativos. Otro hipervisor puede reemplazar el control de encendido y SSH. Otro agente puede reemplazar el adaptador de CLI. Cada adaptación documenta qué contrato implementa, cómo lo prueba y qué capacidades quedan pendientes; reutilizar nombres de archivos no demuestra equivalencia funcional.
