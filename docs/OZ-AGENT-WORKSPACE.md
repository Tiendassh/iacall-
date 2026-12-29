# OZ — Centro de conversación y coordinación

OZ es la interfaz de conversación y coordinación de CÍRCULO, inspirada en el flujo de GUSTY AI CONTROL y Chatlink: chat central, agentes especializados, tablero de tareas y revisión previa.

## Experiencia
- Chat con OZ para convertir objetivos en planes.
- Equipo previsto: Desarrollo, Investigación, Contenido y Operaciones.
- Tablero con agente asignado, alcance, contexto y estado.
- Los borradores de esta versión viven solo en la memoria del navegador.

## Estado real
La interfaz en frontend/oz.html es un prototipo. Las respuestas son locales y orientativas; no hay modelo conectado, persistencia, autenticación, ni agentes externos. Las tareas se pierden al recargar. Ningún comando se ejecuta desde el navegador.

## Arquitectura objetivo
1. API OZ: identidad, sesiones, conversaciones, permisos y auditoría.
2. Orquestador: transforma pedidos en tareas tipadas y asigna agentes.
3. Conector de agentes: worker autenticado en VPS, cola de trabajos y reporte.
4. Aprobaciones: mostrar objetivo, archivos/servicios afectados, acciones propuestas, riesgos y reversión.
5. Resultados: resumen, logs saneados, artefactos y verificación independiente.

## Estados
draft → awaiting_approval → queued → running → succeeded / failed / cancelled.

Acciones destructivas, despliegues, infraestructura, gastos o acceso a datos sensibles requieren aprobación explícita y alcance claro.

## Seguridad
- Nunca exponer tokens o secretos en el navegador.
- La API, no el cliente, valida identidad y permisos.
- Credenciales separadas y permisos mínimos por agente.
- Trazabilidad de solicitud, aprobación y ejecución.
- No registrar contenido privado en logs.
- Revocación de sesiones y eliminación de datos antes de producción.

## Próximos hitos
Persistencia PostgreSQL, autenticación, API de tareas/aprobaciones, worker de VPS, conector Telegram/OpenCode, pruebas de extremo a extremo y revisión de seguridad.