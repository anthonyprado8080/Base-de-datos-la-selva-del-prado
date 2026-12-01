# Subir «La Selva del Prado» a internet (Railway)

Railway aloja en un mismo proyecto la aplicación Laravel y la base PostgreSQL, y entrega una
dirección pública con HTTPS. Necesitas una cuenta de **GitHub** y otra de **Railway**
(puedes entrar a Railway con tu cuenta de GitHub).

> **Costo.** Según la documentación de Railway, una cuenta nueva tiene una prueba de 30 días
> con US$ 5 de crédito; después hay un plan gratuito con servicios que se duermen cuando no
> se usan y un plan Hobby de US$ 5 al mes. Revisa los precios vigentes en
> https://railway.com/pricing antes de empezar. Los pagos y la creación de cuentas los haces tú.

Tiempo estimado: 20 a 30 minutos.

---

## 1. Subir el código a GitHub

1. En https://github.com/new crea un repositorio **privado** y **vacío** (sin README),
   por ejemplo `selva-del-prado`.
2. En PowerShell, desde la carpeta `DISEÑO` (el repositorio local ya está creado y con su primer commit):
   ```powershell
   git remote add origin https://github.com/TU_USUARIO/selva-del-prado.git
   git push -u origin main
   ```
   Git te pedirá iniciar sesión en GitHub en el navegador.

Se suben `SelvaPrado_BD` (scripts) y `SelvaPrado_Web` (aplicación). No se suben el `.env`,
las librerías (`vendor`) ni los informes `.docx`.

Para que tu amigo vea el código: en GitHub, *Settings > Collaborators > Add people*.

## 2. Crear el proyecto en Railway

1. En https://railway.com crea un proyecto: **New Project > Deploy from GitHub repo** y elige
   `selva-del-prado`. Railway crea el servicio web; el primer intento fallará porque la
   aplicación está en una subcarpeta y aún no tiene variables. Es normal.
2. Abre ese servicio > **Settings > Source > Root Directory** y escribe `/SelvaPrado_Web`.
3. En el proyecto: **+ Create > Database > PostgreSQL**. Railway crea el servicio `Postgres`.
   Si le pones otro nombre, cambia `Postgres` por ese nombre en las variables del paso 4.

## 3. Instalar la base de datos en la nube (desde tu computadora)

1. Servicio `Postgres` > **Variables** > copia el valor de `DATABASE_PUBLIC_URL`
   (empieza con `postgresql://`).
2. En PowerShell, dentro de `SelvaPrado_BD`:
   ```powershell
   .\instalar_en_la_nube.ps1 -Url "PEGA_AQUÍ_DATABASE_PUBLIC_URL"
   ```
   - Crea las tablas, las reglas, las vistas, los roles y **los datos de prueba** del informe
     (útiles para mostrar el sistema). Para una base real, sin datos de prueba, agrega `-SinDatosDePrueba`.
   - Crea el usuario `selva_web` con una contraseña aleatoria.
   - Guarda las variables del servicio web en `SelvaPrado_BD\variables_railway.txt`.
   - Al final pregunta si quieres asignar la contraseña web del administrador: responde `s`
     y escribe una contraseña segura (no se muestra en pantalla).

   Si PowerShell bloquea el script, ejecuta antes (solo afecta a esa ventana):
   ```powershell
   Set-ExecutionPolicy -Scope Process Bypass
   ```

## 4. Configurar el servicio web

1. Servicio web > **Variables > Raw Editor** > pega el contenido de `variables_railway.txt` > **Update Variables**.
2. **Borra** `variables_railway.txt` de tu computadora: tiene la contraseña de la base.
3. Servicio web > **Settings > Networking > Generate Domain**. Railway te da una dirección
   como `https://selva-del-prado-production.up.railway.app`.
4. Agrega la variable `APP_URL` con esa dirección y vuelve a desplegar (**Deploy**).

## 5. Probar

Abre la dirección pública e ingresa con el DNI del administrador y la contraseña del paso 3.
Desde **Personal** crea los usuarios reales y sus contraseñas; los empleados de prueba no
tienen acceso web en la nube.

---

## Si algo falla

Revisa **Deployments > View logs** del servicio web.

| Mensaje en los registros | Causa | Solución |
|---|---|---|
| `could not find driver` | Falta la extensión de PostgreSQL | Verifica que el Root Directory sea `/SelvaPrado_Web` (ahí está el `composer.json` que la pide) |
| `No application encryption key` o error 500 al abrir | Falta `APP_KEY` | Revisa que pegaste todas las variables |
| `permission denied for schema public` o algo con `migrations` | Railway intentó ejecutar migraciones | Agrega `RAILPACK_SKIP_MIGRATIONS=true` (este sistema no usa migraciones) |
| `password authentication failed for user "selva_web"` | Contraseña distinta | Vuelve a ejecutar la parte del usuario: borra el servicio Postgres y repite el paso 3, o pide ayuda |
| La página carga sin estilos o con enlaces `http://` | `APP_URL` mal escrita | Usa la dirección exacta con `https://` |

## Mantenimiento

- **Cambios en la aplicación:** haz commit y `git push`; Railway vuelve a desplegar solo.
- **Respaldo de la base:** `pg_dump` con la `DATABASE_PUBLIC_URL`:
  ```powershell
  & "C:\Program Files\PostgreSQL\17\bin\pg_dump.exe" -Fc -f "selva_nube_$(Get-Date -f yyyyMMdd).backup" "PEGA_AQUÍ_DATABASE_PUBLIC_URL"
  ```
- **No compartas** la `DATABASE_PUBLIC_URL`: da acceso total a la base.
