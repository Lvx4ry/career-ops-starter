# Instalación y aceptación

Esta guía prepara una instancia propia. La referencia es Windows, VMware Workstation y Ubuntu 24.04; otros entornos requieren adaptar los contratos de [architecture.md](architecture.md).

## 1. Inventariar y definir el alcance

Registrar sistema operativo, hipervisor, espacio disponible, herramientas de PowerShell/SSH/Git/GPG y agente de IA disponible. Confirmar con el usuario CV, stack, roles, ubicación, modalidad, restricciones salariales y alcance de fuentes. Consultar [configuration.md](configuration.md) para convertir esas respuestas en archivos privados.

**Cierre:** hay un inventario y un perfil propio; cada herramienta o integración ausente tiene un estado explícito. La rutina completa requiere Gmail y Drive; si no están disponibles, preparar únicamente el escaneo manual y dejar pendiente la automatización.

## 2. Crear una instancia fuera del repositorio

Desde el checkout, reemplazar la ruta de ejemplo por un destino privado elegido por el usuario:

```powershell
./scripts/windows/Initialize-Instance.ps1 -Destination 'D:\CareerOps\mi-instancia'
```

Leer la salida del inicializador y usar las rutas que haya creado. Completar `config.local.json` y los archivos de `private/` en ese destino. El directorio debe ser independiente del checkout, con acceso restringido al dueño. Revisar el destino antes de volver a inicializar una instancia existente.

**Cierre:** la instancia contiene sus scripts y plantillas, y ningún archivo personal se agregó al checkout.

## 3. Preparar Windows y la VM

1. Instalar o localizar VMware Workstation y sus herramientas de control. La instalación del producto y sus condiciones se resuelven en el equipo del usuario.
2. Obtener Ubuntu 24.04 desde su distribución oficial y crear una VM con 2 CPU y 4 GB de RAM como punto de partida. El kit no incluye una ISO ni un disco preparado.
3. Configurar red, una cuenta de Ubuntu y SSH. Usar una clave propia protegida y verificar la huella del servidor antes de confiar en la conexión.
4. Comprobar desde Windows inicio de VM, conexión SSH y apagado ordenado. Registrar las rutas y el destino SSH reales en la configuración privada.

**Cierre:** Windows puede conectarse a la VM correcta y la prueba deja evidencia del estado previo y final de encendido.

## 4. Instalar el entorno Ubuntu

Preparar `~/kit` con el contenido de `ubuntu-kit` generado en la instancia. Copiar también `private/profile.yml`, `private/criterio.txt`, `private/cv.md` y `private/voice.md` directamente dentro de `~/kit`. Si hay CV adicionales, prepararlos deliberadamente en `~/kit/documents`. Comprobar que están `portals.yml`, `versions.env`, el lockfile de dependencias que requiera el instalador y los scripts Ubuntu. Usar la conexión SSH propia con huella verificada para transferirlos.

Inspeccionar `scripts/ubuntu/install.sh` y sus requisitos antes de ejecutarlo. La referencia admite Linux x86_64 y necesita `curl`, `tar`, `sha256sum`, `gpg`, `openssl`, `flock` y `python3`. Preparar las herramientas ausentes con el administrador de paquetes del sistema y luego ejecutar como el usuario de Ubuntu de la rutina:

```bash
chmod 700 "$HOME/kit"
mkdir -p "$HOME/resultados"
chmod 700 "$HOME/resultados"
bash "$HOME/kit/install.sh"
```

El instalador obtiene el upstream fijado y Node.js `22.23.5`, con verificación de integridad de descarga y dependencias instaladas mediante el lockfile. Una instalación existente no se sobrescribe: resolver el destino o seguir [recovery.md](recovery.md). Las funciones de navegador/PDF pueden requerir dependencias adicionales cuando el flujo elegido las utilice; no son condición para toda búsqueda basada en proveedores API.

Comprobar que `~/career-ops` corresponde al commit `9170fed51af6894753a9f520074529d15e38a004`, que Node informa la versión fijada y que existe el directorio privado `~/resultados`. Ante una verificación fallida, conservar el error y resolver la descarga; no saltar el control de integridad.

**Cierre:** versiones, commit y resultado de las verificaciones quedaron registrados sin secretos.

## 5. Preparar el agente y los conectores

Instalar y autenticar el CLI elegido en Windows mediante su flujo normal. La VM ejecuta el escáner; el agente del host revisa los resultados y gestiona la entrega. Configurar el ejecutable y argumentos que admite la versión instalada. Ejecutar una prueba mínima en el mismo usuario, directorio y contexto que usará la rutina.

Para Gmail y Drive, verificar disponibilidad dentro de ese contexto, identidad de cuenta y destino. Obtener autorización concreta antes de la prueba que envíe un correo al propio usuario o suba un respaldo. Si falta un conector, mantener la rutina completa pendiente y documentar el alcance manual disponible. Otros servicios requieren un adaptador aún no implementado. Las credenciales nunca se copian al repositorio.

**Cierre:** la ejecución puede iniciar el agente; cada integración está probada o señalada como pendiente, sin suponer compatibilidad por estar disponible en otra aplicación.

## 6. Validar una ejecución manual

Consultar la ayuda y los parámetros del script copiado antes de invocarlo:

```powershell
Get-Help ./Ejecutar-rutina.ps1 -Full
Get-Help ./Programar-busqueda.ps1 -Full
```

La rutina completa exige retest aprobado incluso para lanzarse a mano. Antes de aprobarlo, probar los componentes por separado bajo supervisión: `Ejecutar-busqueda.ps1`, `Preparar-entrega.ps1` y la revisión/entrega del agente con el prompt y esquema de la instancia. El escaneo Ubuntu directo también se puede probar con `bash ~/kit/buscar.sh`. Revisar resultados, logs, criterios y estado. La prueba debe inspeccionar ofertas reales hasta el formulario cuando el acceso lo permita. Registrar separadamente los casos que requieren intervención humana. Mantener las autorizaciones de correo y respaldo como condición para probar esas operaciones.

**Cierre:** existe un resultado revisable con fuentes, restricciones de acceso y estado de finalización consistentes. No alcanza con que el proceso termine sin error.

## 7. Completar el retest

Usar datos sintéticos y simulaciones para fallas difíciles de provocar, y marcar qué pruebas fueron simuladas. Las integraciones reales se validan aparte. Guardar la evidencia en la instancia y completar `retest-completo.json` con el formato que exija el validador de los scripts; consultar ese formato antes de escribirlo. Un archivo vacío, una bandera escrita a mano o evidencia de otro equipo no certifican esta instancia.

| Escenario | Resultado observable requerido |
| --- | --- |
| Configuración incompleta | La validación identifica el campo y la programación queda bloqueada. |
| Búsqueda manual completa | Hay resultados y estado coherente; se cubre el alcance sin cupo artificial. |
| Interrupción entre tandas | Se conserva el checkpoint y el siguiente intento reanuda trabajo pendiente. |
| Día ya completado | Otro disparador no repite la búsqueda ni una entrega confirmada. |
| Error de una fuente | Se registra como error; no se transforma en «sin ofertas». |
| Formulario no encontrado | La candidata queda señalada para revisión, sin verificación inventada. |
| Cuota o límite del proveedor | El trabajo queda recuperable y el siguiente intento respeta el backoff. |
| Aprobación denegada | La operación no se realiza; se conserva el resultado y el motivo pendiente. |
| Envío duplicado o confirmación incierta | Se consulta el estado de entrega y se evita un segundo envío inadvertido. |
| Caché vencida o de otra versión | Se reconstruyen las entradas afectadas, sin reutilización silenciosa. |
| Zona horaria y cambio de fecha | El día de ejecución coincide con la zona configurada. |
| VM previamente encendida | La rutina la conserva encendida. |
| VM encendida por la tarea | Se realiza el apagado ordenado al terminar, según el contrato. |
| Launcher WScript | Un disparo manual de la tarea no muestra un destello de terminal. |
| Restauración limpia | Se descifra y compara el backup, se restaura en un destino vacío y se valida manualmente. |

**Cierre:** cada fila tiene evidencia, resultado y responsable de revisión. Resolver los fallos de funciones habilitadas y obtener la aprobación del retest antes de programar.

## 8. Programar y observar

Con el retest aprobado, probar `Ejecutar-rutina.ps1` manualmente y luego usar `Programar-busqueda.ps1` de la instancia con los parámetros de su ayuda. La configuración validada y las autorizaciones de Gmail y Drive son condiciones previas. Revisar que la tarea use WScript, que el horario y la zona sean correctos, que compruebe al iniciar sesión y que exista la comprobación recurrente cada 30 minutos. Observar una primera ejecución programada y confirmar deduplicación, logs y estado final de la VM.

**Cierre:** el usuario recibe las ubicaciones privadas, el estado de las integraciones, la evidencia de la primera ejecución y los pasos para detener o recuperar de [operations.md](operations.md).

## Variante Linux sin Windows ni VM

Preparar un usuario y un directorio privado; copiar los recursos necesarios a `~/kit`, ejecutar el instalador Ubuntu y probar `bash ~/kit/buscar.sh`. Este escaneo manual no requiere Gmail ni Drive y no envía correos. Para añadir revisión con IA, entrega y programación, adaptar expresamente la capa Windows a un agente y programador Linux que respeten zona horaria, estado diario, deduplicación y backoff. El control VMware y WScript no aplican, pero los demás contratos y el retest sí. Documentar los servicios y comandos reales de esa adaptación; este kit no implementa por defecto una rutina completa Linux desatendida.

Ver [Docker, respaldos legacy, Get on Board y rollback](portable-recovery.md).
