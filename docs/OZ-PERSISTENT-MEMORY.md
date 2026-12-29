# OZ — Memoria persistente y continuidad de Cami

## Requisito no negociable
La experiencia de voz de OZ debe conservar la continuidad de Cami. El usuario no debe tener que volver a explicar sus proyectos, decisiones, preferencias ni conversaciones recientes cada vez que inicia una sesión.
La voz en tiempo real y la memoria son subsistemas distintos: conectar un proveedor de audio NO conecta automáticamente el historial privado de ChatGPT ni crea memoria persistente. La memoria debe implementarse explícitamente en OZ.

## Objetivo de experiencia
- Recuperar contexto relevante de conversaciones anteriores.
- Reconocer proyectos activos, decisiones y tareas pendientes.
- Recordar preferencias estables y acuerdos explícitos.
- Distinguir hechos confirmados, hipótesis, propuestas y datos desactualizados.
- Responder con continuidad sin recitar innecesariamente toda la memoria.
- Admitir cuando no encuentra un dato, sin inventar ni fingir que lo recuerda.

## Fuentes de memoria
1. Conversaciones de OZ: historial propio persistido por usuario y sesión.
2. Importación histórica: conversaciones previas que el usuario exporte o aporte desde ChatGPT u otras fuentes. No asumir que OZ puede leer automáticamente la cuenta o el historial privado de ChatGPT.
3. Memoria curada: hechos y preferencias duraderas, decisiones confirmadas, proyectos, restricciones y acuerdos.
4. Artefactos de proyecto: repositorios, documentos, tareas y resultados de agentes conectados mediante integraciones autorizadas.

## Modelo de datos propuesto
- conversations: usuario, título, origen, fecha de inicio y fin.
- messages: conversación, rol, contenido, timestamp, metadatos y referencias a adjuntos.
- memory_items: usuario, tipo, contenido, estado, confianza, fecha de creación/actualización, fuente y vigencia.
- memory_sources: vínculo a conversación/mensaje/documento de origen y rango de texto.
- projects: nombre, objetivo, estado y contexto.
- project_decisions: decisión, fecha, motivo, estado (propuesta/confirmada/reemplazada) y fuente.
- tasks: objetivo, agente, estado, aprobaciones y resultado.
- user_memory_controls: preferencias de retención, exportación y eliminación.
Cada recuerdo importante debe poder rastrearse hasta su fuente. Una decisión nueva puede reemplazar otra, pero no debe borrar silenciosamente la historia de por qué cambió.

## Recuperación antes de responder
1. Identificar usuario y conversación activa.
2. Cargar resumen de continuidad y proyectos activos.
3. Recuperar recuerdos relevantes por tema, entidades, fechas y búsqueda semántica.
4. Recuperar mensajes originales asociados cuando la precisión importe.
5. Inyectar al modelo un contexto compacto con referencias y fechas.
6. Responder; actualizar memoria solo cuando corresponda y respetando controles del usuario.
No cargar indiscriminadamente todo el historial en cada turno. Usar búsqueda y recuperación por relevancia, ventana temporal y contexto del proyecto.

## Importación de las últimas semanas
Crear una herramienta de importación para archivos de exportación o conversaciones proporcionadas por el usuario:
- Aceptar formatos documentados según el export real.
- Conservar fechas, roles, contenido y adjuntos disponibles.
- Deduplicar sin alterar los originales.
- Mostrar cantidad de conversaciones y mensajes importados.
- Permitir revisar la memoria extraída antes de activarla.
- Conservar la referencia a la conversación original.
- Informar claramente qué no se pudo importar.
No inventar mensajes faltantes ni afirmar que se importó todo si solo se recibió una selección o un resumen.

## Memoria curada
Categorías: perfil conversacional y preferencias; proyectos y objetivos; decisiones y restricciones; tareas pendientes y próximos pasos; asuntos temporales con fecha de vencimiento.
Cada elemento debe incluir procedencia y vigencia. Los recuerdos contradictorios se marcan para reconciliación; no se mezclan como si ambos fueran actuales.

## Privacidad y control
- Memoria separada por usuario y con autorización en cada consulta.
- Cifrado en tránsito y en reposo.
- No enviar el historial completo a proveedores de voz por defecto.
- Enviar al modelo solo el contexto mínimo relevante para responder.
- No registrar audio crudo por defecto.
- Permitir consultar, corregir, exportar y borrar memoria e historial.
- Respetar solicitudes de no recordar determinados temas.
- Separar memoria personal de datos de agentes y registros técnicos.
- No usar conversaciones privadas para entrenar modelos externos sin consentimiento explícito.

## Integración con voz
Al abrir una sesión Realtime, el backend recupera el contexto autorizado y prepara las instrucciones/contexto iniciales. Durante la llamada, guardar mensajes de texto/transcripciones según configuración y consentimiento, asociar turnos a la conversación activa, actualizar resúmenes y recuerdos de forma controlada, permitir interrupciones sin perder el estado conversacional y recuperar el hilo al reconectar.
El proveedor de voz es intercambiable; la memoria pertenece a OZ y debe sobrevivir al cambio de proveedor.

## Criterios de aceptación
- Cami retoma un proyecto mencionado en días anteriores sin pedir al usuario que lo vuelva a explicar.
- Puede recuperar una decisión concreta y señalar de qué conversación/fecha proviene.
- Distingue una propuesta de una decisión confirmada.
- No inventa recuerdos cuando no encuentra evidencia.
- La memoria persiste al cerrar sesión, cambiar de dispositivo y cambiar de proveedor de voz.
- El usuario puede revisar, corregir, exportar y eliminar información.
- Una prueba de importación muestra claramente el alcance real importado.
- Pruebas multiusuario verifican que nunca se mezclen memorias entre cuentas.

## Orden de implementación
1. Persistencia de conversaciones y mensajes.
2. Memoria curada y referencias a fuentes.
3. Búsqueda híbrida (texto + semántica) y recuperación contextual.
4. Importador histórico y reporte de cobertura.
5. Integración de recuperación con el inicio de cada sesión de voz.
6. Controles de privacidad, exportación y eliminación.
7. Pruebas de continuidad con conversaciones reales aportadas por el usuario y datos de prueba.

## Estado actual
Este documento define el requisito y la arquitectura. El prototipo actual de OZ todavía no implementa memoria persistente, importación histórica ni conexión a un modelo conversacional. No afirmar que recuerda todo hasta que los criterios anteriores se hayan implementado y probado.