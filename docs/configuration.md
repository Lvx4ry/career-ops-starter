# Configuración personal

La fuente de verdad de una instalación es su `config.local.json`, fuera del repositorio. Los scripts de la instancia resuelven por defecto su carpeta desde `$PSScriptRoot`; `-CarpetaVM` permite indicar otra carpeta raíz cuando el script admite ese parámetro. Consultar su ayuda antes de operar sobre más de una instancia.

## Perfil propio

Conversar con el dueño de la instalación sobre estos puntos antes de completar los archivos:

| Tema | Decisión necesaria |
| --- | --- |
| CV y experiencia | Experiencia comprobable, idiomas, seniority y variantes de CV disponibles. |
| Stack | Tecnologías fuertes, tecnologías aceptables y áreas que quiere evitar. |
| Roles | Puestos objetivo, alternativas y responsabilidades excluidas. |
| Ubicación | Países y ciudades admitidos, remoto/híbrido/presencial, husos y requisitos de residencia o permiso laboral. |
| Salario | Piso, moneda, período y tratamiento de ofertas sin salario publicado. |
| Alcance | Fuentes, industrias, restricciones y criterio para revisar casos ambiguos. |
| Voz | Idioma y estilo para resúmenes y borradores que revisará la persona. |

Guardar datos estructurados en `private/profile.yml`, criterios en `private/criterio.txt`, experiencia en `private/cv.md` y voz en `private/voice.md`. Los CV adicionales son opcionales y permanecen en el área privada. Resolver contradicciones entre archivos antes de ejecutar; no completar experiencia ni preferencias a partir de ejemplos del kit.

## Campos de configuración

| Campo | Uso |
| --- | --- |
| `instance_id` | Identidad propia de la instancia para distinguir sus estados y entregas. |
| `timezone` | Identificador de zona horaria de Windows. Elegirlo con el usuario y verificar la fecha efectiva. |
| `start_time` | Hora local; referencia `08:35`. |
| `weekdays_only` | Referencia `true` para días hábiles. |
| `retry_hours` | Intervalo entre reintentos; referencia `4`. |
| `check_minutes` | Intervalo de comprobación; referencia `30`. |
| `vm.vmrun` | Ruta real del controlador VMware. |
| `vm.vmx` | Ruta real del archivo de configuración de la VM propia. |
| `vm.ssh_user` | Usuario de Ubuntu para la rutina. |
| `vm.ssh_key` | Archivo de clave SSH de la instancia; referencia `operator`. |
| `vm.known_hosts` | Archivo de huellas verificadas; referencia `known_hosts`. |
| `vm.host_key_alias` | Alias estable para la huella; referencia `career-ops`. |
| `agent.executable` | Ejecutable del agente; vacío permite intentar detectar Codex. |
| `agent.arguments` | Lista de argumentos del CLI. La referencia es `exec`, `--ephemeral`, `--skip-git-repo-check`. Verificar que la versión instalada los admita. |
| `mail.sender` | Cuenta propia comprobada para el envío. |
| `mail.recipient` | Correo del propio usuario al que autorizó enviar el resumen. |
| `mail.subject_prefix` | Prefijo para identificar entregas; referencia `Career-Ops`. |
| `mail.authorized` | Referencia `false`; habilitar tras la autorización de correo del usuario. |
| `backup.folder_id` | Destino privado de Drive elegido y verificado para el respaldo cifrado. |
| `backup.authorized` | Referencia `false`; habilitar tras la autorización del respaldo remoto. |

Los argumentos del agente no incluyen opciones para eludir aprobaciones. Una sesión interactiva exitosa no garantiza que el mismo CLI pueda operar desatendido; comprobarlo en el contexto de la rutina y dejar las operaciones pendientes cuando necesiten intervención.

La rutina completa de referencia exige ambos permisos: correo propio y respaldo privado de Drive. Los valores iniciales `false` mantienen la activación bloqueada. El usuario puede elegir conservar solo el escaneo manual Ubuntu, sin envíos; reemplazar Gmail o Drive requiere implementar y validar otro adaptador.

## Cambios y validación

Después de editar, validar formato, campos obligatorios, rutas existentes, zona horaria, identidad del usuario SSH y conectores habilitados. Probar manualmente las funciones afectadas. Un cambio de perfil o criterios invalida las decisiones previas que dependan de ellos; un cambio de destino de correo o Drive requiere verificar nuevamente el destino y su autorización.

Guardar las autorizaciones y la evidencia en la instancia privada. Los valores `authorized` expresan el estado configurado; escribir `true` por cuenta del agente no obtiene la autorización humana. Actualizar el retest y registrar de nuevo las tareas cuando cambien horarios, argumentos, rutas o contexto de ejecución.

Ver [Docker, respaldos legacy, Get on Board y rollback](portable-recovery.md).
