# Emmanuel APAFA — versión de desarrollo 1.1

Aplicación Flutter para administrar la participación de las familias de Emmanuel School. La identidad visual usa azul marino y dorado, sin logotipo.

## Módulos incluidos

- **Acceso:** inicio de sesión mediante DNI de ocho dígitos y contraseña. El DNI se transforma en HMAC-SHA256 en el servidor; no se almacena en texto plano.
- **Panel administrativo:** navegación de resumen, familias, actividades y asistencia.
- **Padrón familiar:** alta de ficha familiar y primera cuenta de padre/madre.
- **Detalle familiar:** consulta de integrantes, vinculación de un segundo padre/madre con usuario independiente y alta de estudiantes con grado y sección.
- **Actividades:** registro de faenas, reuniones, asambleas y actividades institucionales.
- **Asistencia:** registro manual por ficha familiar, edición de registros existentes e historial visible para los padres.
- **Portal familiar:** cada padre/madre autenticado consulta el historial de asistencia de su familia.

La asistencia se registra con una restricción única por `familia_id + actividad_id`. Por tanto, dos cuentas de padres vinculadas a una misma familia no generan dos asistencias.

## Requisitos

- Flutter 3.19 o superior.
- Proyecto Supabase.
- Supabase CLI.
- Android Studio o Xcode según la plataforma de compilación.

## Configuración inicial

1. Crea un proyecto Supabase.
2. Ejecuta `supabase/schema.sql` en el SQL Editor.
3. Configura los secretos de las Edge Functions:

```bash
supabase secrets set SUPABASE_URL=https://TU-PROYECTO.supabase.co
supabase secrets set SUPABASE_ANON_KEY=TU_ANON_KEY
supabase secrets set SUPABASE_SERVICE_ROLE_KEY=TU_SERVICE_ROLE_KEY
supabase secrets set DNI_HMAC_SECRET="UN_SECRETO_ALEATORIO_LARGO"
```

4. Despliega las funciones:

```bash
supabase functions deploy login-dni
supabase functions deploy provision-family
supabase functions deploy provision-parent
```

5. Crea la cuenta inicial de presidencia de forma segura en Supabase Auth y registra su UUID en `public.usuarios` con `rol='presidente'` y `activo=true`. No crees esa cuenta desde el cliente Flutter.
6. Instala dependencias y ejecuta:

```bash
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://TU-PROYECTO.supabase.co --dart-define=SUPABASE_ANON_KEY=TU_ANON_KEY
```

**Nunca incluyas `SUPABASE_SERVICE_ROLE_KEY` en Flutter, en repositorios públicos ni en archivos distribuidos a los usuarios.** Solo se configura como secreto del entorno de Supabase.

## Reglas funcionales

- Una familia puede tener más de un padre/madre y varios estudiantes.
- Cada padre/madre tiene su propio usuario y contraseña.
- Las cuentas vinculadas comparten una sola ficha familiar.
- La asistencia se contabiliza por familia, no por cantidad de padres.
- Las altas de cuentas se realizan en funciones de servidor con autorización exclusiva de presidencia.
- Las políticas RLS restringen la consulta de padres y estudiantes a su familia y a los roles administrativos autorizados.

## Pendientes antes de producción

Esta versión es código fuente de desarrollo; no está desplegada ni certificada. No se ha podido compilar en este entorno porque no está instalado Flutter. Antes de utilizar información real, un desarrollador debe:

1. Compilar y probar en Android/iOS y corregir cualquier incompatibilidad de versión.
2. Probar todas las políticas RLS con cuentas de presidencia, secretaría, vocalía y padres de distintas familias.
3. Implementar recuperación/cambio de contraseña, bloqueo o limitación de intentos de acceso y flujo de activación segura de cuentas.
4. Implementar QR firmado y validado en servidor si se habilitará asistencia por QR. El registro QR no debe confiar en datos enviados libremente por el dispositivo.
5. Incorporar solicitudes de justificación y revisión, reportes exportables, edición controlada, historial de auditoría y respaldos.
6. Definir aviso de privacidad, consentimiento de responsables, acceso mínimo a datos de menores, retención y rectificación.
7. Realizar pruebas de seguridad y aceptación con datos ficticios antes de migrar al padrón real.

No uses DNI, teléfonos ni datos de estudiantes reales en pruebas preliminares.

## Generar el APK instalable para Android

El repositorio incluye el flujo `.github/workflows/android-apk.yml`. Este genera la carpeta Android nativa, compila la versión release y publica `app-release.apk` como artefacto descargable.

### Opción A: compilación automática en GitHub

1. Sube el contenido de esta carpeta a un repositorio GitHub.
2. En GitHub abre **Settings → Secrets and variables → Actions → New repository secret**.
3. Si ya tienes Supabase configurado, crea los secretos `SUPABASE_URL` y `SUPABASE_ANON_KEY`. Usa únicamente la clave pública/anon o publishable; nunca la service-role.
4. Abre **Actions → Build Emmanuel APAFA Android APK → Run workflow**.
5. Al terminar correctamente, descarga el artefacto **Emmanuel-APAFA-Android-APK**. Dentro estará `app-release.apk`.
6. Transfiere el APK al teléfono Android e instálalo. Android puede pedir autorización para instalar aplicaciones desde esa fuente.

Si todavía no se agregan los secretos de Supabase, se podrá compilar una versión de demostración, pero el inicio de sesión y las operaciones conectadas al servidor no funcionarán hasta configurar el backend.

### Opción B: compilación local

Requiere Flutter SDK estable, Android SDK y Java 17. Desde esta carpeta ejecuta:

```bash
export SUPABASE_URL="https://TU-PROYECTO.supabase.co"
export SUPABASE_ANON_KEY="TU_CLAVE_ANON_O_PUBLISHABLE"
./scripts/build_android.sh
```

El archivo resultante será `build/app/outputs/flutter-apk/app-release.apk`.

### Importante sobre distribución

El APK generado por este flujo es una compilación release instalable, pero no está firmado con una clave privada propia de distribución ni publicado en Google Play. Para actualizaciones consistentes y publicación, se debe configurar una clave de firma Android (`.jks`) y guardar sus credenciales como secretos de GitHub. No incluyas claves privadas ni `SUPABASE_SERVICE_ROLE_KEY` dentro de la aplicación.
