# career-ops-starter

**Opción experimental:** [escáner con Docker Compose y migración sin disco virtual](docs/docker.md). VMware sigue siendo el valor predeterminado.

Kit para que una persona y su IA preparen una rutina privada de búsqueda laboral basada en [career-ops](https://github.com/career-ops-hq/career-ops). Incluye un punto de partida para configuración, ejecución, recuperación y pruebas. Cada instalación usa el perfil, las cuentas y los permisos de su dueño.

La referencia es Windows con VMware Workstation y una VM Ubuntu 24.04 de 2 CPU y 4 GB de RAM. Codex CLI es el agente de referencia. Otro host, hipervisor o agente puede adaptarse si conserva los [contratos de funcionamiento](docs/architecture.md) y supera las pruebas. No se promete instalación automática universal.

El kit organiza búsquedas y prepara resultados para revisión. El contacto con reclutadores y las postulaciones automáticas están desactivados por alcance. Un resumen por correo al propio usuario requiere su autorización y un conector compatible.

La rutina completa de referencia requiere Gmail y un respaldo privado en Drive autorizados y comprobados. Sin esas integraciones se puede preparar y probar el escaneo manual en Ubuntu; la programación completa queda pendiente. Sustituirlas por otros servicios exige una adaptación que este kit no implementa.

## Empezar con tu IA

Cloná este repositorio y pasale a tu IA el siguiente texto. Es un pedido para preparar una instalación propia, no para copiar la configuración de otra persona.

```text
Quiero instalar y personalizar career-ops-starter para mi búsqueda laboral.
Leé primero AGENTS.md y docs/install.md del repositorio.
Detectá mi sistema y las herramientas disponibles. Explicá qué adaptaciones
necesita mi entorno antes de cambiarlo. Creá mi instancia privada fuera del
repositorio público y guardá allí mi configuración y mis archivos personales.
Preguntame por mi CV, stack, roles objetivo, ubicación/modalidad, salario y
alcance de la búsqueda; usá únicamente mis preferencias. Confirmá qué cuenta
y qué destino corresponden a cada integración antes de conectarla.
Usá las versiones fijadas por el kit y verificá las descargas. Guiame en los
pasos de VM, autenticación y aprobación que requieran mi intervención.
Prepará una ejecución manual, mostrame evidencia de las pruebas de
docs/install.md y dejá pendiente la programación hasta aprobar el retest
completo. Pedime autorización específica antes de enviar un resumen a mi
correo o subir un backup privado a Drive. Conservá las aprobaciones normales
de mi agente y no contactes reclutadores ni envíes postulaciones.
Al terminar, indicá qué funciona, qué sigue pendiente y cómo detener,
reanudar y recuperar la instalación.
```

## Documentación

- [Instalación y pruebas de aceptación](docs/install.md): preparar una instancia y decidir cuándo programarla.
- [Configuración personal](docs/configuration.md): perfil, horarios, agente, correo y respaldo.
- [Arquitectura y contratos](docs/architecture.md): responsabilidades y requisitos para adaptar el sistema.
- [Operación diaria](docs/operations.md): ejecutar, inspeccionar, reanudar y detener.
- [Solución de problemas](docs/troubleshooting.md): diagnóstico por síntoma.
- [Recuperación](docs/recovery.md): respaldo cifrado y restauración comprobada.
- [Publicación](docs/publishing.md): separar el kit público de las instancias privadas.
- [Pruebas realizadas y cómo repetirlas](docs/validation.md): evidencia del kit y límites de esa validación.

## Versiones y alcance

El upstream está fijado a `career-ops-hq/career-ops`, versión `v1.40.0`, commit `9170fed51af6894753a9f520074529d15e38a004`. La instalación de referencia utiliza Node.js `22.23.5`. Las versiones fijadas favorecen reproducibilidad; las actualizaciones necesitan una revisión y un nuevo retest.

Este repositorio no distribuye discos de VM, una ISO de Ubuntu, credenciales de IA ni datos personales. La preparación de la VM y los inicios de sesión se realizan en el entorno de cada usuario. Las pruebas locales del código no certifican por sí solas un recorrido real con VMware, un proveedor de IA, correo y Drive: esa evidencia se obtiene por instancia antes de activarla.

El wrapper se distribuye bajo [MIT](LICENSE). La atribución y licencia del upstream se documentan en [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
