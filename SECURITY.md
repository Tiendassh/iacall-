# Seguridad y consentimiento en CÍRCULO

CÍRCULO está destinado exclusivamente a personas adultas.

## Reglas obligatorias
- No habilitar funciones sensibles hasta completar un mecanismo real de verificación/aseguramiento de edad apropiado para la jurisdicción.
- El consentimiento debe ser afirmativo, específico, informado y revocable. El silencio o la aceptación de términos generales no equivale a consentimiento para una interacción íntima.
- No permitir compartir, descargar, retransmitir ni publicar contenido íntimo de otra persona sin autorización explícita de quienes aparecen.
- No crear funciones de grabación, captura o seguimiento ocultos. Las llamadas deben indicar claramente cuándo se graban o capturan.
- Ofrecer bloqueo, denuncia, revocación de acceso y eliminación de cuenta/contenido.
- Mantener perfiles y medios privados por defecto; usar autorización por recurso y enlaces firmados de corta duración.
- Aplicar límites de acceso, auditoría de acciones sensibles, protección CSRF/XSS, rate limiting y gestión segura de sesiones.
- No guardar secretos en el repositorio. Usar variables de entorno y un gestor de secretos.

## Antes de producción
- Revisión legal por jurisdicción y evaluación de proveedores de verificación de edad.
- Pruebas de autorización horizontal/vertical, aislamiento entre conversaciones y permisos de archivos.
- Cifrado en tránsito y en reposo, copias de seguridad protegidas y procedimiento de incidentes.
- Revisión de seguridad independiente.
- Política clara de retención y eliminación de datos.

## Reportes
No subir datos personales, credenciales ni material íntimo a issues públicos. El repositorio debe permanecer privado.
