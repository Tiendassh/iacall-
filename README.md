# CÍRCULO

Plataforma privada para personas adultas. Acceso por invitación, perfiles, conexiones recíprocas, chat privado y multimedia con transcripción/traducción.

## Principios
- Solo personas adultas; verificación de mayoría de edad antes de habilitar funciones sensibles.
- Consentimiento afirmativo y revocable para conexiones, chats grupales, llamadas y contenido íntimo.
- Privacidad por defecto: repositorio y despliegue privados, archivos no públicos, permisos por conversación y enlaces temporales.
- Sin publicación pública ni indexación de perfiles.
- Controles de bloqueo, denuncia, revocación y eliminación de contenido/cuenta.

## Arquitectura inicial
- `backend/`: API FastAPI.
- `frontend/`: interfaz web móvil, oscura y responsive.
- Próximos módulos: PostgreSQL, almacenamiento privado S3-compatible, WebSocket, WebRTC, Ollama, Whisper y traducción/subtitulado.

## Desarrollo local
```bash
cd backend
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
uvicorn app.main:app --reload
```

API: http://127.0.0.1:8000  
Documentación: http://127.0.0.1:8000/docs

## Estado
Bootstrap inicial. La autenticación real, verificación de edad, persistencia, subida segura de archivos, cifrado, moderación, videollamadas y traducción deben implementarse y probarse antes de producción. No cargar material íntimo real en este entorno de desarrollo.
