# Recuperación y cambio de versión

## Preparar un destino nuevo

VMware sigue siendo el valor predeterminado. Para Docker, usar un checkout revisado y crear otra instancia según [instalación](install.md). El inicializador prepara el contexto docker con código, versiones y lock públicos. No añadir documentos, archivos locales ni credenciales a ese contexto. Si la instancia es antigua, inicializar otra en vez de reutilizar su contexto. En Linux copiar también scripts/ubuntu/install.sh y versions.env a docker, y config/upstream-package-lock.json a docker/package-lock.json. Mantener LF en scripts, Python, YAML y versions.env.

Elegir un instance_id nuevo y usar siempre el mismo proyecto Compose para ese destino. No activar programación, correo ni carga remota. Para una instalación vacía seguir [Docker](docker.md). Para recuperar, omitir init. Construir con el motor local y acceso a las dependencias públicas **antes** de copiar datos.

~~~powershell
$project = 'cops-ensayo'
$dc = @('compose','-p',$project,'-f','docker/compose.yaml','-f','docker/recovery.yaml')
docker @dc config --quiet
if ($LASTEXITCODE) { throw 'Compose' }
docker @dc build scanner
if ($LASTEXITCODE) { throw 'Build' }
New-Item -ItemType Directory recovered-private,recovery-output,recovery-input -ErrorAction Stop
~~~

## Migrar un respaldo actual o anterior

Verificar el SHA-256 contra un manifiesto independiente. Trabajar con una copia llamada recovery.gpg en la raíz privada. El archivo debe ser propio, contener la misma revisión de upstream y tener un perfil, criterio, CV, portales y guía válidos. No hay un número fijo de entradas. Se conserva el árbol de datos. Los scripts del archivo se ignoran. Comparar y portar por separado cualquier modificación local de código.

El restaurador acepta voz.md o voice.md en kit o data/private. Detiene la recuperación si las guías difieren. Si se necesita una guía externa verificada, copiarla a recovery-input/voice.md y agregar al comando restore, antes de scanner, los argumentos `-e RECOVERY_VOICE=/input/voice.md`. Para dar prioridad al último estado de Windows, comprobar su fecha y hash, copiar evaluaciones.json a recovery-input y agregar `-e RECOVERY_EVALUATIONS=/input/evaluaciones.json` a restore y verify. No usar archivos de ejemplo. Conservar el original.

~~~powershell
docker @dc run --rm scanner restore
if ($LASTEXITCODE) { throw 'Restore' }
docker @dc run --rm -T scanner verify
if ($LASTEXITCODE) { throw 'Verify' }
docker @dc run --rm -T scanner backup
if ($LASTEXITCODE) { throw 'Backup' }
docker @dc run --rm -T scanner verify
if ($LASTEXITCODE) { throw 'Persistence' }
~~~

Introducir la clave en el terminal cuando GPG la solicite. El volumen privado conserva la clave con modo 600. Nunca imprimirla. El overlay deja el contenedor sin red, usa una salida separada y monta el archivo en solo lectura. No usar scan en el ensayo. Cada run crea otro contenedor. verify compara el manifiesto SHA-256 inicial antes de cualquier búsqueda que cambie el estado. El backup realiza un descifrado y una comparación binaria. Probar el segundo GPG de recovery-output en otra instancia vacía antes del corte.

Comparar recovered-private con el perfil esperado. Al preparar el paso a servicio, conservar aparte el directorio private anterior y usar los cuatro archivos recuperados en private. Verificar los portales del volumen y el criterio que usará Windows. El Compose principal usa private en solo lectura y resultados como salida. No usar las plantillas para reanudar. Recuperar los checkpoints, entregas, caché y evaluaciones finales del host por separado según [recuperación](recovery.md). Revisar diferencias posteriores al GPG, autenticaciones y entregas inciertas. No trasladar autorizaciones ni aprobaciones antiguas.

## Actualización y vuelta atrás

Registrar la revisión del kit, upstream y proyecto anterior. Crear y comprobar un respaldo cifrado y el estado final del host. Repetir el ensayo con otro directorio y volumen. Si cambia upstream, restaurar primero con la revisión original y evaluar la actualización de datos por separado. Nunca editar el marcador de revisión para forzarla. Completar [validación](validation.md) antes de autorizar un corte con un solo ejecutor.

Si falla una etapa, conservar el volumen para diagnóstico y usar otro proyecto limpio. Para revertir, detener el nuevo ejecutor, comparar checkpoints, evaluaciones y correo desde el corte y trasladar los cambios pendientes de forma controlada. Volver al kit y volumen anteriores o a la VM conservada. Confirmar que no haya envíos duplicados antes de reanudar. No usar down -v.

## Get on Board opcional

En el archivo privado config.local.json, getonbrd_mcp vale false por defecto. Activarlo solo con un agente Codex compatible con opciones globales -c y una sesión OAuth autorizada para el servidor oficial. Autenticar por el flujo normal del cliente fuera del repositorio. No guardar tokens en la configuración. El adaptador de Windows solicita solo mcp:pro.read y job_details. Las preguntas se tratan como datos externos. Ante una falla se marca el formulario sin verificar. Desactivar el campo para volver al comportamiento anterior. No habilita postulaciones ni mensajes.

## Ensayo repetible en Windows

Desde un clon limpio, con Docker Desktop local, usar una extracción comprobada del archivo del host que contenga manifest.json (lista con path y sha256), host/resultados/respaldo.tar.gz.gpg y host/evaluaciones.json. Ejecutar desde la raíz del repositorio:

~~~powershell
.\tests\Test-RecoveryDrill.ps1 -Extracted $rutaExtraida
~~~

El script genera dos proyectos nuevos y deja los datos privados bajo LOCALAPPDATA y en sus volúmenes. Solicita la clave GPG en cada recuperación. Solo el primer volumen importa las evaluaciones de Windows. El segundo debe recuperarlas del nuevo GPG y compararlas sin reemplazarlas. No ejecuta búsquedas, conectores ni tareas. El build descarga dependencias públicas. Los contenedores de recuperación no tienen red. Mantener las copias protegidas. El ensayo no comprueba la entrega del host ni sustituye las pruebas de aceptación.

## Comparar dos generaciones de respaldo

Desde Linux o WSL con Python 3 y GPG, ejecutar `python3 tests/compare_recovery.py /ruta/al/ensayo`. La carpeta de ensayo contiene los directorios 1 y 2 generados por Test-RecoveryDrill.ps1. Usar únicamente las copias propias ya verificadas. GPG solicita la clave dos veces en la terminal. La comparación lee el GPG original y el regenerado de la primera ronda en memoria, sin extraer archivos ni iniciar Docker. Verifica los datos de aplicación, la guía anterior, los campos reconstruidos del kit y las evaluaciones contra la copia de Windows.

PASS no certifica todos los archivos del kit. Revisar localmente los cambios del kit, especialmente documentos adicionales y scripts personalizados, con `--details`. No compartir esa lista si tiene nombres privados. REVIEW indica diferencias que requieren investigación antes de cambiar de sistema. No valida el correo, MCP ni los checkpoints de Windows.
