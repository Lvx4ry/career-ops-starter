# Preparar una publicación pública

Publicar el kit permite que otras personas creen sus propias instancias. La revisión incluye el contenido actual y todo el historial que vaya a quedar visible.

## Lista permitida

Revisar explícitamente cada archivo que se prepara para publicar. Las categorías permitidas son:

- README, instrucciones para agentes, licencia y atribuciones.
- Documentación de instalación, configuración, operación y recuperación con ejemplos ficticios.
- Scripts y recursos de runtime sin configuración personal incorporada.
- Plantillas con campos vacíos o datos inequívocamente sintéticos.
- Pruebas y fixtures sintéticos que no dependen del entorno de una persona.
- Archivos de empaquetado y control del repositorio necesarios para estas categorías.

Una categoría permitida no aprueba automáticamente todos los archivos de una carpeta. Revisar también cadenas incrustadas, comentarios, nombres de archivos y metadatos.

## Revisión de privacidad

1. Comparar el listado de archivos preparados para publicar con la lista permitida. Excluir instancias, `config.local.json`, carpetas privadas, resultados, logs, checkpoints, retests personales, backups, claves, tokens, discos de VM e ISOs.
2. Buscar correos reales, nombres y rutas de usuarios, enlaces privados, IDs de Drive, destinatarios preconfigurados, CV y contenido de perfiles. Revisar coincidencias manualmente; una búsqueda automática no demuestra por sí sola ausencia de datos privados.
3. Revisar el diff completo y el historial que se publicará. Si un secreto apareció en un commit, retirarlo del archivo actual no lo quita del historial: resolver la exposición y sus credenciales antes de publicar.
4. Ejecutar las pruebas del paquete desde el checkout preparado:

   ```powershell
   ./tests/Test-Offline.ps1
   python -B ./tests/test_recovery.py
   python ./tests/check_package.py
   ```

5. Registrar qué pruebas pasaron y cuáles dependen de una instalación real. Mantener el README preciso sobre ese alcance.
6. Confirmar licencia y atribución del wrapper y del upstream. Conservar los avisos del upstream en cualquier distribución que incluya su código.

**Cierre:** solo hay contenido permitido, las búsquedas y el historial fueron revisados, y los resultados de pruebas son reproducibles. La publicación a un servicio se realiza cuando el usuario la haya autorizado; preparar el paquete no implica que ya esté publicado.

## Entrega a un amigo

Compartir el enlace del repositorio y el prompt del README. Cada destinatario crea su instancia privada, completa su propio perfil y autentica sus propias cuentas. No enviar una copia de la instancia de otra persona para facilitar la instalación. Cuando se prepare un ZIP, generarlo a partir del contenido público revisado y comprobar también su listado antes de compartirlo.
