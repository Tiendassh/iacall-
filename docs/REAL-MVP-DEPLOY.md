# CÍRCULO — despliegue de la demo real

## Qué incluye esta rama
- Registro e inicio de sesión por email/password con Supabase Auth.
- Perfil privado con edad declarada, género, ciudad, bio y avatar privado.
- Preferencias de búsqueda (género, rango de edad y ciudad).
- Descubrimiento mutuo de perfiles aprobados.
- Solicitudes de conexión, aceptación/rechazo y chat en tiempo real.
- Bloqueo y denuncia; RLS en cada tabla y bucket privado para avatares.

## Requisito de seguridad para esta beta
El registro exige declaración de mayoría de edad, pero eso NO es una verificación legal de edad. Por eso cada perfil queda pendiente y no aparece en búsquedas hasta que una persona administradora compruebe la mayoría de edad fuera de la aplicación y apruebe el perfil. No habilitar material íntimo ni acceso público general con solo una casilla de edad.

## Preparar un proyecto Supabase exclusivo de CÍRCULO
1. Crear un proyecto Supabase independiente llamado circulo en la organización aprobada por el propietario.
2. Aplicar en orden los SQL de supabase/migrations/.
3. En Authentication > URL Configuration, agregar la URL final de Render como Site URL y redirect permitido.
4. Habilitar confirmación de email.
5. Obtener Project URL y publishable key (nunca service_role/secret key para el navegador).

## Desplegar frontend en Render
- Crear un Static Site desde este repositorio y la rama feat/circulo-real-mvp.
- Root directory: .
- Build command: bash render-build.sh
- Publish directory: dist
- Variables de entorno de build: SUPABASE_URL y SUPABASE_PUBLISHABLE_KEY.
- No configurar service_role ni database password en el frontend.

## Aprobar perfiles de prueba
Después de verificar la mayoría de edad por un procedimiento independiente, una persona administradora puede aprobar manualmente un perfil:
  update public.profiles
  set moderation_status = 'active', age_verified_at = now()
  where id = '<auth-user-uuid>';
No aprobar perfiles basándose únicamente en la autodeclaración de edad.

## Pruebas de aceptación
- Dos cuentas distintas confirman su email y completan perfiles.
- Ambos perfiles permanecen ocultos hasta aprobación administrativa.
- Tras aprobarlos, aparecen solo cuando las preferencias de ambos lados son compatibles.
- Una solicitud aparece como pendiente para la persona destinataria.
- El chat no se habilita hasta aceptación recíproca.
- Bloquear a una persona impide leer y enviar mensajes en esa conexión.
- Una tercera cuenta no puede leer mensajes ni acceder a conexiones ajenas.
- Un usuario no puede editar moderation_status ni age_verified_at.
