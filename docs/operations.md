# Operación diaria

Trabajar desde la copia privada de la instancia. Consultar `Get-Help ./<script>.ps1 -Full` para los parámetros de la versión instalada; cuando corresponda, `-CarpetaVM` identifica explícitamente su carpeta raíz.

## Elegir una acción

| Archivo | Uso |
| --- | --- |
| `Ejecutar-rutina.ps1` | Coordinar la rutina completa y su estado. |
| `Ejecutar-busqueda.ps1` | Ejecutar el tramo de búsqueda. |
| `Estado-diario.ps1` | Consultar qué ocurrió y qué queda pendiente. |
| `Preparar-entrega.ps1` | Preparar el material que se revisará o entregará. |
| `Programar-busqueda.ps1` | Registrar las tareas después de validar configuración y retest. |
| `Iniciar-rutina.js` | Iniciar mediante WScript sin destello de terminal. |
| `Common.ps1` | Funciones compartidas; no es una acción cotidiana independiente. |

`Estado-diario.ps1` define una función; para consultar el estado desde la raíz de la instancia:

```powershell
. ./Estado-diario.ps1
Get-CareerOpsDailyDecision -CarpetaVM (Get-Location).Path
```

La decisión de escaneo se complementa con los registros de `entrega-estado`: un escaneo completado no implica que la revisión, el correo o el respaldo remoto hayan terminado.

## Ejecutar y revisar

1. Comprobar la configuración efectiva, la fecha local y el estado diario. Si el día ya terminó, conservar ese estado y revisar el resultado existente.
2. Lanzar la rutina manual o dejar actuar a la tarea habilitada. Evitar dos ejecuciones concurrentes sobre la misma instancia.
3. Revisar resultado, checkpoint y errores por fuente. Una fuente que falló reduce la cobertura de esa ejecución y queda visible como pendiente o error.
4. Revisar cada candidata: ficha completa, ubicación, condiciones y acceso al formulario. Señalar cualquier verificación pendiente.
5. Preparar la entrega. Enviar el resumen al propio correo solamente si existe autorización, conector funcional y evidencia de que aún no fue enviado.

La rutina conserva un estado diario con deduplicación de búsqueda y entrega. En la referencia, los días hábiles tienen un disparo a las 08:35, una comprobación inmediata al iniciar sesión y comprobaciones recurrentes cada 30 minutos. Un fallo respeta el backoff de cuatro horas. Los horarios se interpretan con la zona configurada; verificar la configuración real de Windows cuando cambie la zona del equipo.

## Interrumpir y reanudar

Para detener futuras ejecuciones, deshabilitar las tareas de esta instancia en el Programador de tareas. Para un trabajo en curso, preferir una parada ordenada y esperar la escritura del checkpoint. Antes de cerrar la VM, comprobar que no quede una escritura activa.

Para reanudar, consultar el estado, resolver la causa pendiente y ejecutar la rutina sobre la misma instancia. Conservar el checkpoint y el registro de entregas. Si hubo un correo con resultado incierto, reconciliar con el servicio antes de repetirlo. No borrar el estado para forzar una nueva ejecución: un retest deliberado debe usar un destino de prueba aislado o una decisión explícita de reinicio revisada por la persona.

## Comprobar el apagado

La rutina apaga la VM únicamente si esa ejecución la encendió. Si el usuario la tenía encendida, debe permanecer así. Ante una interrupción del controlador, revisar el estado de la VM antes de actuar; la pérdida de conexión no implica que esté apagada.

## Actualizar

Conservar un respaldo comprobado de la instancia, revisar los cambios del kit y copiar únicamente los componentes de actualización necesarios. Mantener los archivos privados y el estado, migrar formatos de manera explícita y repetir las pruebas afectadas. Cambiar upstream, Node, CLI, permisos o programador requiere retest antes de reactivar tareas.
