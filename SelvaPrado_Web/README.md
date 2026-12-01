# La Selva del Prado — sistema web

Aplicación web de pedidos y caja del Recreo Turístico «La Selva del Prado».
Laravel 13 con **arquitectura en capas** sobre la base de datos PostgreSQL `bd_selva_prado`
(scripts en la carpeta hermana `SelvaPrado_BD`).

## Pantallas por puesto

| Puesto | Pantallas |
|---|---|
| Mozo | Mesas (estado en tiempo real), pedido: agregar productos, anular líneas, marcar servido, cerrar cuenta |
| Cocina | Comanda separada en cocina y bar; avanza cada línea: pendiente → en preparación → listo |
| Cajero | Caja (abrir, ingresos y egresos, cerrar con arqueo), cobro con boleta o factura y pago mixto, comprobantes, anular pedidos |
| Administrador | Todo lo anterior, reportes, carta (precios y disponibilidad), personal y contraseñas, anular comprobantes |

## Capas

```
Presentación   routes/web.php · app/Http/Controllers · app/Http/Requests · app/Http/Middleware · resources/views
     │         (valida la entrada y muestra la respuesta; no conoce SQL)
Servicios      app/Services
     │         (casos de uso: abrir pedido, cobrar, cerrar caja...; indica quién opera)
Datos          app/Repositories/Contracts (interfaces) · app/Repositories/Pg (PostgreSQL)
     │         (llaman a las funciones fn_* y a las vistas vw_*; traducen los errores de la base)
Base de datos  bd_selva_prado: 17 tablas, triggers y funciones que hacen cumplir las reglas del negocio
```

- Los servicios dependen de **interfaces**; `AppServiceProvider` decide la implementación.
- Los repositorios **no escriben en las tablas** de operación: llaman a `fn_abrir_pedido`,
  `fn_cobrar`, etc. Las reglas (caja abierta, pago exacto con Yape, factura con RUC...) viven
  en PostgreSQL y no se pueden saltar desde la aplicación.
- Cuando la base rechaza una operación, `RepositorioPostgres` convierte el error en
  `ReglaNegocioException` y el usuario ve el mensaje en la misma pantalla.
- La aplicación se conecta con el usuario `selva_web` (rol `rol_selva_app`). Cada empleado
  inicia sesión con su DNI y su contraseña (tabla `acceso_web`, solo hash bcrypt), y la
  aplicación pasa su DNI a la base para registrar quién hizo cada operación. La base nunca
  acepta que la aplicación cambie la fecha de una operación.

## Instalación local

Requisitos: PHP 8.3 o superior (con `pdo_pgsql`), Composer y PostgreSQL 17.

1. Crear la base con los scripts de `SelvaPrado_BD`, en orden: `00` a `06` y luego `08_aplicacion_web.sql`
   (`07_pruebas.sql` es opcional; ver el LEEME de esa carpeta).
2. Crear el usuario de la aplicación (con una contraseña tuya):
   ```sql
   CREATE ROLE selva_web LOGIN PASSWORD 'una-contraseña-segura' IN ROLE rol_selva_app;
   ```
3. Configurar y arrancar:
   ```powershell
   composer install
   copy .env.example .env        # completar DB_PASSWORD
   php artisan key:generate
   php artisan db:seed           # SOLO pruebas: da acceso web a los empleados ficticios
   php artisan serve
   ```
4. Abrir http://localhost:8000. Las cuentas de prueba (DNI y contraseña) están en
   `database/seeders/DatabaseSeeder.php`.

## Subirlo a internet

**Guía paso a paso para Railway: [`../DESPLIEGUE.md`](../DESPLIEGUE.md)** (incluye el script
`SelvaPrado_BD/instalar_en_la_nube.ps1`, que instala la base y genera las variables).

Resumen para cualquier otro hosting con PHP 8.3+ y PostgreSQL:

1. Subir este proyecto a un repositorio de GitHub (el `.env` no se sube: está en `.gitignore`).
2. Crear la base PostgreSQL en el hosting y ejecutar en ella los scripts `01` a `06` y `08`
   (el `00` no hace falta: el hosting ya crea la base). Crear el usuario `selva_web` como en el paso 2.
3. Crear el servicio web desde el repositorio con estas variables de entorno:
   `APP_ENV=production`, `APP_DEBUG=false`, `APP_KEY` (salida de `php artisan key:generate --show`),
   `APP_URL` (la dirección pública) y `DB_HOST`, `DB_PORT`, `DB_DATABASE`, `DB_USERNAME=selva_web`, `DB_PASSWORD`.
4. Dar acceso al primer administrador desde la consola del hosting (pide la contraseña oculta):
   ```
   php artisan selva:clave 40000001
   ```
   En producción **no** se ejecuta `db:seed`. Reemplaza los empleados ficticios por los reales.
5. Compartir la dirección pública que entrega el hosting.

> En un PostgreSQL administrado no hay superusuario: las pruebas 34 a 45 de `07_pruebas.sql`,
> que simulan usuarios, solo se ejecutan en tu computadora. El sistema funciona igual.
