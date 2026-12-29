# Arquitectura inicial

## Componentes
- **Web móvil/PWA:** interfaz responsive; sin indexación pública.
- **API:** FastAPI para identidad, perfiles, conexiones, conversaciones y permisos.
- **Datos:** PostgreSQL como fuente de verdad; políticas de aislamiento por usuario y conversación.
- **Tiempo real:** WebSocket para chat y eventos; WebRTC para llamadas.
- **Multimedia:** almacenamiento privado compatible con S3, metadatos en PostgreSQL y URLs firmadas de corta duración.
- **IA local:** Ollama para conversación; Whisper para transcripción; motor local de traducción; TTS es-AR opcional.

## Límites de confianza
El navegador nunca decide permisos. La API valida identidad, membresía y consentimiento en cada operación. Los archivos no se sirven desde una carpeta pública. Los trabajadores de medios reciben referencias autorizadas y credenciales de alcance limitado.

## Privacidad
- No indexar perfiles ni contenido.
- No registrar texto íntimo, transcripciones ni contenido multimedia en logs.
- Separar datos de cuenta, preferencias privadas y contenido conversacional.
- Aplicar retención configurable y borrado verificable.
- La memoria de IA debe ser visible, editable y desactivable por cada usuario.

## Despliegue
El VPS pequeño actual puede servir para desarrollo y pruebas limitadas. La carga de modelos, transcripción y procesamiento de video requiere dimensionamiento separado; diseñar workers escalables para el VPS de mayor capacidad. No desplegar servicios expuestos hasta configurar HTTPS, secretos, firewall, backups y controles de acceso.
