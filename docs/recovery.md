# Respaldo y recuperación

Un respaldo útil permite recuperar configuración, perfil, criterios, CV, voz, resultados, checkpoints y registro de entregas. Identificar también las dependencias que se reinstalan y las cuentas que necesitan una nueva autenticación. El checkout público por sí solo no contiene la instancia.

## Crear un respaldo comprobado

1. Pausar los disparadores y terminar o detener ordenadamente la ejecución activa. Registrar el checkpoint y el estado de entrega antes de copiar datos.
2. Reunir los archivos privados necesarios en un área temporal privada. Preparar un manifiesto de archivos y hashes para compararlos durante la restauración. Si el respaldo contiene claves SSH u otro material de autenticación, incluirlo deliberadamente y tratarlo con el mismo nivel de protección que la instancia.
3. Cifrar el archivo mediante GPG con AES256. El `backup.sh` de referencia usa una clave generada en `~/.careerops-recovery`, con permisos privados; nunca mostrar su contenido en logs ni copiarla junto al archivo que se sube a Drive. Una implementación manual puede usar entrada interactiva u otro mecanismo seguro.
4. Descifrar una copia de prueba en otro directorio privado. Comparar el contenido descifrado con el original mediante `cmp` o una comparación binaria equivalente, y validar el manifiesto. Registrar la evidencia sin exponer el contenido.
5. Conservar la clave o frase de recuperación fuera del equipo respaldado, en una ubicación segura elegida por el dueño. Comprobar que la persona puede recuperarla.
6. Limpiar las copias temporales sin cifrar después de verificar los destinos exactos. Conservar el respaldo cifrado y el registro privado de validación.

**Cierre:** el respaldo fue descifrado y comparado correctamente, y la clave puede recuperarse aunque falle la PC.

El script Ubuntu `backup.sh` cifra y verifica su archivo mediante una prueba de descifrado y `cmp`. Su cobertura es la que enumera el script: revisar que incluye todos los datos Ubuntu necesarios. Completar por separado el respaldo de la configuración, claves y estado de Windows, y cualquier resultado que quede fuera de esa lista. Ejecutar el script no prueba por sí solo que la instancia completa sea recuperable.

El respaldo diario se prepara durante el escaneo, antes de la revisión y el envío del agente Windows. Recibe `evaluaciones.json` existente al comenzar; las decisiones y entregas nuevas ingresan al siguiente respaldo. Por eso hay una brecha entre el último respaldo y el último estado local. Para un cierre completo, respaldar por separado ese estado después de la entrega. Tras una pérdida del equipo, reconciliar el correo enviado/recibido y reconstruir lo faltante antes de reanudar: el backup del escaneo no promete recuperar instantáneamente el checkpoint final de esa misma entrega.

## Copia privada en Drive

Confirmar cuenta, carpeta privada y autorización para subir el respaldo. Verificar `backup.folder_id` y `backup.authorized` en la instancia. Subir únicamente el archivo cifrado; la clave y las copias sin cifrar permanecen fuera de ese destino.

Verificar tamaño y hash del objeto remoto. Si el conector no ofrece un hash suficiente, descargar una copia cifrada en un destino privado y calcularlo localmente para comparar con el archivo enviado. Un enlace existente o una respuesta de carga exitosa no prueban integridad. Evitar permisos públicos o enlaces compartidos por defecto.

**Cierre:** el objeto remoto está en el destino autorizado y sus bytes y hash coinciden con el archivo cifrado local.

## Restauración limpia

1. Elegir un equipo o directorio vacío, privado y fuera del repositorio. Mantener sus tareas automáticas deshabilitadas.
2. Obtener el respaldo cifrado y verificar su hash. Recuperar la clave por el canal separado y descifrar en ese destino.
3. Comparar manifiesto y contenido. Revisar `config.local.json`: rutas Windows, `.vmx`, cuenta SSH, huellas y zona horaria pueden necesitar ajustes en el nuevo equipo.
4. Reconstruir Ubuntu y las dependencias fijadas cuando sea necesario. El kit genera `ubuntu-kit` con `install.sh`, `buscar.sh`, `restore.sh` y `versions.env`; leer el script de restauración de esa versión antes de usarlo. Restaurar los datos privados y estados en las ubicaciones correspondientes.
5. Autenticar nuevamente el agente y los conectores mediante sus flujos normales. Verificar cuenta, destino y autorizaciones existentes; resolver cambios con el dueño.
6. Ejecutar una prueba manual que conserve la deduplicación de entregas anteriores. Reconciliar cualquier envío incierto con el servicio.
7. Completar el retest aplicable y obtener aprobación antes de programar la nueva instancia. Evitar que la instalación anterior siga ejecutándose en paralelo.

**Cierre:** la instancia restaurada funciona manualmente, reconoce sus estados anteriores y cuenta con evidencia y aprobación antes de activarse.

## Si falta material

Sin clave no se debe prometer recuperar un respaldo cifrado. Sin estado de entregas, consultar el servicio de correo antes de volver a enviar. Sin respaldo de datos privados, reconstruir el perfil con la persona; no inferirlo del kit ni del perfil de otro usuario.

Ver [Docker, respaldos legacy, Get on Board y rollback](portable-recovery.md).
