# Escáner portátil con Docker Compose · experimental

El backend opcional sustituye el arranque de VMware y el transporte SSH para el escáner Node. En Windows se mantienen el programador, la revisión, la deduplicación y las autorizaciones. El contenedor termina después de cada ejecución. El volumen conserva la instalación, los datos y la clave de recuperación. No ejecutar down -v ni limpiar volúmenes. La imagen no incluye datos privados. Proteger el volumen y la carpeta de instancia como datos sensibles.

## Preparación aislada

Usar contenedores Linux amd64 y Compose v2.17 o superior con soporte de dockerfile_inline. Seguir [instalación](install.md) para crear una instancia NUEVA fuera del repositorio con Initialize-Instance.ps1. No copiar encima de una instancia desplegada. Completar private y ubuntu-kit/portals.yml, y revisar permisos. Usar un instance_id único en minúsculas, por ejemplo ensayo, y runtime igual a docker en config.local.json. Dejar desactivadas las entregas y las tareas. El proyecto Compose debe llamarse cops- seguido del identificador exacto. Reutilizar el nombre reutiliza el volumen.

Desde la raíz privada, con el ejemplo ensayo:

~~~powershell
docker compose -p cops-ensayo -f docker/compose.yaml config --quiet
docker compose -p cops-ensayo -f docker/compose.yaml build scanner
~~~

Elegir UNA vía para poblar el volumen. Una instalación nueva usa el instalador del kit con las versiones fijadas.

~~~powershell
docker compose -p cops-ensayo -f docker/compose.yaml run --rm scanner init
~~~

Para migrar, en cambio, seguir el apartado siguiente. Si falla la instalación, inspeccionar el error y usar otro volumen limpio. Nunca reutilizar como destino el volumen original.

## Recuperación sin trasladar el VMDK

1. Confirmar el origen y versión del instalador, las rutas privadas y el último correo. Pausar la tarea anterior antes del corte y esperar a que termine la ejecución activa. Conservar intactos la VM y los scripts del host.
2. Comprobar resultados/respaldo.tar.gz.gpg y la disponibilidad de su clave separada. Si falta el archivo, seguir [recuperación](recovery.md) desde Ubuntu. Verificar descifrado, manifiesto y copia externa. Guardar aparte y cifrados los cambios locales del kit, perfil, conectores, configuración y estado de Windows, incluidos evaluaciones.json, entrega-estado, entregas, resultados y archivos de revisión. No incluir sesiones de navegador en el repositorio. Revisar también cambios privados dentro de Ubuntu fuera de los directorios cubiertos por backup.sh.
3. Restaurar únicamente un respaldo propio y verificado. El restaurador ejecuta el instalador del archivo. Revisar su procedencia y los scripts antes de continuar. Desde PowerShell y la nueva instancia, con el archivo cifrado en una ubicación privada:

~~~powershell
$archive = (Resolve-Path -LiteralPath '..\respaldo.tar.gz.gpg').Path
docker compose -p cops-ensayo -f docker/compose.yaml run --rm -v "${archive}:/recovery.gpg:ro" scanner restore
~~~

4. Verificar versión, perfil, pipeline y entregas previas. La copia de Ubuntu precede a la última entrega de Windows. Recuperar el estado final del host, revisar diferencias de scripts y MCP, renovar autenticaciones y reconciliar Gmail antes de reprogramar. El criterio en private/criterio.txt prevalece al escanear. No copiar aprobaciones de pruebas viejas.
5. Probar el escáner sin correo y sin activar tareas. Usar una copia de prueba sin marcadores de hoy para ejercitar el controlador. En Windows ejecutar .\Ejecutar-busqueda.ps1 desde la instancia. Verificar la fecha, el resumen, los resultados y el respaldo, y comprobar que la segunda ejecución omite el día terminado. Validar fuentes reales, formularios, agente, conectores y retest en el equipo de destino. Los proveedores que requieran navegador o PDF pueden necesitar dependencias adicionales.
6. Probar una recuperación independiente con el nuevo archivo y su clave antes de retirar VMware. Para recuperar la clave de una instalación nueva, copiar el archivo /home/ubuntu/.careerops-recovery del volumen a un destino local protegido mediante un montaje privado separado, guardarla en un gestor y eliminar la copia temporal. No imprimirla ni adjuntarla al respaldo. Mantener una única tarea activa. Para volver atrás detener Docker, conciliar el estado y reactivar la tarea original solo si no duplicará entregas.

## Linux y pruebas

En Linux copiar scripts/docker a docker, scripts/ubuntu a ubuntu-kit, config/upstream-package-lock.json a ubuntu-kit/package-lock.json y preparar private, resultados y ubuntu-kit/portals.yml fuera del repo. El usuario ubuntu del contenedor necesita lectura de las entradas y escritura de resultados. Usar los mismos comandos Compose con el mismo nombre de proyecto para cada operación de la instancia. Tras init o restore:

~~~sh
docker compose -p cops-ensayo -f docker/compose.yaml run --rm -T scanner status
docker compose -p cops-ensayo -f docker/compose.yaml run --rm -T scanner scan
docker compose -p cops-ensayo -f docker/compose.yaml run --rm -T scanner backup
~~~

scan solicita una búsqueda manual sin el calendario de Windows. Para trasladar solo el escáner a un servidor basta con el volumen restaurado y las entradas. Automatizar el ciclo completo requiere portar la planificación, revisión y entregas o comunicar el servidor con el host. No hay servicio remoto configurado.

En el repo ejecutar bash tests/test-container.sh con Node, GPG y utilidades de Ubuntu. Sustituye el instalador y escáner por datos sintéticos, pero usa cifrado y restauración reales. La variante --mock-backup solo comprueba el flujo sin cifrado. Ninguna sustituye probar Docker, el controlador Windows y la restauración de la instancia.
