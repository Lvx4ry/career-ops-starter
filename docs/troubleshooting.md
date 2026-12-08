# Solución de problemas

Primero consultar `Estado-diario.ps1`, el checkpoint y los logs privados de la instancia correcta. Registrar hora local, etapa, error exacto y estado previo de la VM. Al compartir un diagnóstico, crear una copia redactada sin CV, correos, credenciales, rutas personales ni identificadores de cuentas.

| Síntoma | Comprobación | Resolución y evidencia de cierre |
| --- | --- | --- |
| La tarea no se registra | Validación de configuración y formato/estado de `retest-completo.json`. | Corregir los campos o completar el retest. La tarea se registra solo después de la aprobación real. |
| No arranca la VM | Rutas `vmrun` y `.vmx`, disponibilidad de VMware y permisos del usuario de la tarea. | Probar el control manual sobre la VM correcta y guardar estado previo/final. |
| SSH falla | Red, usuario, clave, permisos y huella conocida. | Verificar la huella por un canal confiable y recuperar una conexión autenticada. No desactivar la comprobación de identidad. |
| Hash de descarga incorrecto | Versión solicitada, archivo descargado y fuente de verificación. | Descartar el archivo fallido y repetir una descarga verificada; conservar el error si persiste. |
| El CLI funciona a mano pero no en la tarea | Ejecutable, argumentos, PATH, usuario, directorio y sesión autenticada. | Repetir una prueba mínima en el contexto exacto de la tarea con resultado y logs comprobables. |
| Gmail o Drive no aparecen | Capacidades del CLI Windows usado por la entrega y cuenta autenticada. | Resolver la conexión y probarla; mientras tanto, mantener la rutina completa pendiente y limitarse al escaneo manual. Otro servicio requiere una adaptación. |
| Aparece una aprobación | Operación exacta solicitada y permisos del agente. | Pedir la intervención necesaria; conservar el trabajo hasta que la persona decida. |
| El proveedor agotó cuota | Error del servicio, estado diario y hora del último intento. | Conservar checkpoint, informar la limitación y respetar el backoff configurado. |
| El resultado dice cero ofertas | Estados de cada fuente y acceso a páginas. | Aceptar cero solo con consultas completadas; informar los errores de cobertura por separado. |
| La oferta no tiene formulario verificable | Ficha completa, enlace de postulación, ubicación y bloqueos de acceso. | Registrar la limitación para revisión humana, conservando la URL y evidencia disponible. |
| Se repite una búsqueda | Fecha local, zona, instancia elegida, estado de finalización y disparadores concurrentes. | Corregir la causa y demostrar que otro disparo del mismo día no repite trabajo terminado. |
| Se repite o falta un correo | Identidad de entrega, estado local y mensajes del servicio. | Reconciliar lo enviado antes de reintentar; probar deduplicación sin enviar correos innecesarios. |
| Se ve un destello de terminal | Acción de la tarea y uso de `Iniciar-rutina.js` con WScript. | Restaurar el launcher y verificar visualmente un disparo de prueba. |
| La VM se apagó mientras estaba en uso | Estado inicial registrado y quién inició la VM. | Corregir el control de propiedad del arranque y probar ambos escenarios del retest. |
| La búsqueda usa criterios viejos | Versiones y antigüedad de caché, criterio y checkpoint. | Invalidar las entradas afectadas y comprobar el nuevo criterio en una ejecución manual. |

Una falla repetida de acceso a una fuente puede necesitar autenticación o una alternativa autorizada. No convertir un bloqueo en autorización para saltar controles. Si la causa no está resuelta, dejar el estado como pendiente y documentar la próxima acción concreta.
