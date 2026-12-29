# OZ — Voz conversacional en tiempo real

## Objetivo de producto

La experiencia principal de OZ debe ser una conversación de voz continua desde el navegador móvil: el usuario inicia una sesión, habla con naturalidad, recibe audio de respuesta y puede interrumpir al asistente sin tener que pulsar «enviar» en cada turno.

No se debe presentar el prototipo actual de SpeechRecognition/SpeechSynthesis como voz en tiempo real. Es una demostración local del navegador y sus respuestas son fijas.

## Decisión de arquitectura

Implementar una capa de proveedor intercambiable para no acoplar OZ a un único servicio:

- **Primera integración a evaluar: OpenAI Realtime por WebRTC** para el cliente web móvil. Su API admite audio-a-audio, estado de conversación, turn-taking, interrupciones y herramientas. WebRTC es el transporte recomendado para navegador.
- **Alternativa de voz: ElevenLabs Eleven Realtime**. v1 Mini está orientado a conversaciones naturales rápidas; v1 Max añade capacidades para instrucciones complejas y llamadas a herramientas. La API Realtime compatible con OpenAI usa WebSocket, no WebRTC; no confundirla con ElevenAgents, que es un producto separado.
- **Voz local/fallback**: conservar la posibilidad de integrar Whisper/Faster-Whisper + Ollama + Piper, pero no usar la síntesis del navegador como solución final.

La selección final de proveedor debe validarse con una prueba comparativa en un teléfono real, en español rioplatense, antes de comprometer costos recurrentes. No se debe prometer que una voz de API sea idéntica a la voz de ChatGPT.

## Componentes

1. **Frontend móvil**: botón iniciar/finalizar, permiso de micrófono, indicador de escucha/pensamiento/habla, transcripción opcional, mute y botón de interrupción.
2. **Session broker backend**: autentica al usuario y emite credenciales efímeras de corta duración para el proveedor elegido. Las claves permanentes nunca llegan al navegador.
3. **Realtime transport**: WebRTC para OpenAI Realtime; adaptador WebSocket para Eleven Realtime. Mantener interfaces internas comunes para eventos de audio, texto, errores y fin de turno.
4. **Conversation policy**: personalidad de Cami/OZ, idioma es-AR, respuestas naturales y breves, contexto autorizado y reglas de privacidad.
5. **Tool gateway**: el modelo nunca ejecuta comandos directamente. Las solicitudes de herramientas se envían al backend, que valida identidad, permisos, esquema, alcance y nivel de riesgo.
6. **Agent worker**: tareas para VPS/GitHub/otros agentes mediante cola autenticada. Las acciones sensibles pasan por aprobación explícita del usuario.
7. **Audit and privacy**: no almacenar audio crudo por defecto; evitar contenido privado en logs; permitir terminar sesión y revocar credenciales.

## Flujo esperado

1. El usuario pulsa «Iniciar conversación».
2. El frontend solicita permiso de micrófono y obtiene una sesión efímera desde el backend.
3. Se abre el canal de audio en tiempo real.
4. El usuario habla de forma natural; detección de voz y turn-taking gestionan pausas.
5. OZ responde por audio; si el usuario interrumpe, se cancela la reproducción y se escucha el nuevo turno.
6. Si se solicita una acción, el modelo emite una llamada estructurada a herramienta.
7. El backend valida permisos y, cuando corresponde, presenta una aprobación antes de encolar la tarea.
8. OZ comunica el resultado y mantiene el hilo conversacional.

## Estados de interfaz

- idle: lista para iniciar.
- requesting_microphone: solicitando permiso.
- connecting: preparando sesión.
- listening: escuchando.
- thinking: procesando.
- speaking: reproduciendo respuesta.
- interrupted: respuesta interrumpida por el usuario.
- reconnecting: recuperando conexión.
- error: error accionable y opción de reintentar.
- ended: sesión finalizada.

## Seguridad obligatoria

- HTTPS en el sitio y credenciales efímeras con expiración corta.
- Claves de proveedor exclusivamente en variables de entorno del backend.
- Nunca confiar en permisos o roles enviados por el cliente.
- Allowlist de herramientas y validación estricta de argumentos.
- Confirmación humana para despliegues, cambios en VPS, gastos, borrados o acceso a información sensible.
- No activar llamadas telefónicas reales ni grabación persistente como parte de la primera versión.
- La demo no se habilita para usuarios reales hasta contar con autenticación, límites de uso, controles de abuso y revisión de seguridad.

## Plan de implementación

1. Crear un adaptador de proveedor y endpoint backend de sesión efímera.
2. Implementar una primera conexión Realtime en una página de prueba protegida.
3. Probar desde Android: latencia, español argentino, interrupciones, ruido y reconexión.
4. Comparar Eleven Realtime Mini con la alternativa seleccionada si se dispone de credenciales y presupuesto autorizado.
5. Conectar contexto conversacional y, por separado, el gateway de herramientas.
6. Ejecutar pruebas de permisos, expiración, cancelación y ausencia de secretos en el cliente.
7. Recién después integrar el modo voz en el chat principal de OZ.

## Variables de entorno previstas

Los nombres exactos se definirán al implementar el proveedor. Nunca colocar valores reales en el repositorio. Usar únicamente un archivo .env local excluido de Git o el gestor de secretos del hosting.
