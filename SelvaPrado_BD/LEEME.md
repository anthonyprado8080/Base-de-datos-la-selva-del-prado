# Base de datos «La Selva del Prado» — versión 2

16 tablas (+1 de acceso web) · 8 vistas · reglas del negocio dentro de la base de datos.
Instalada y probada desde cero en PostgreSQL 17 (01/12/2026): 48 de 48 pruebas en `OK`.
La aplicación web que la usa está en la carpeta hermana `SelvaPrado_Web`.
Todos los datos de personas y clientes agregados en esta versión son **ficticios**.

## 1. Preparar pgAdmin 4

1. Si no lo tienes, instala PostgreSQL desde postgresql.org (el instalador de
   Windows incluye pgAdmin 4). Anota la contraseña que pongas al usuario `postgres`.
2. Abre pgAdmin 4 y despliega **Servers > PostgreSQL**.
3. Si ya existe `bd_selva_prado` (tu versión anterior), consérvala con otro nombre:
   clic derecho sobre ella > *Disconnect*, abre un Query Tool en `postgres` y ejecuta
   `ALTER DATABASE bd_selva_prado RENAME TO bd_selva_prado_v1;`

## 2. Instalar (en este orden)

Para cada archivo: Query Tool > **Open File** (Ctrl+O) > ejecutar con **F5**.

| # | Archivo | Conectado a | Qué hace |
|---|---------|-------------|----------|
| 0 | `00_crear_base.sql` | postgres | Crea la base vacía |
| 1 | `01_tablas.sql` | bd_selva_prado | 16 tablas, restricciones, índices |
| 2 | `02_funciones_triggers.sql` | bd_selva_prado | Reglas y operaciones |
| 3 | `03_datos.sql` | bd_selva_prado | Datos de prueba (una sola vez) |
| 4 | `04_vistas.sql` | bd_selva_prado | Reportes |
| 5 | `05_consultas.sql` | bd_selva_prado | JOIN y cálculos: **selecciona una consulta** y F5 |
| 6 | `06_seguridad.sql` | bd_selva_prado | Roles por puesto y rol de la aplicación web |
| 7 | `07_pruebas.sql` | bd_selva_prado | Ejecuta todo: las 48 filas deben decir `OK` |
| 8 | `08_aplicacion_web.sql` | bd_selva_prado | Tabla `acceso_web` (contraseñas de la web, solo hash) |

Las pruebas (paso 7) requieren los datos del paso 3 sin cambios: si ya usaste la
aplicación web, reinstala desde el paso 0 antes de ejecutarlas.

Desde PowerShell (usa la contraseña guardada en pgpass o la pide):

```powershell
$psql = "C:\Program Files\PostgreSQL\17\bin\psql.exe"
& $psql -U postgres -d postgres -f 00_crear_base.sql
"01_tablas","02_funciones_triggers","03_datos","04_vistas","06_seguridad","08_aplicacion_web","07_pruebas" | % { & $psql -U postgres -d bd_selva_prado -v ON_ERROR_STOP=1 -f "$_.sql" }
```

- Después del paso 0: clic derecho en *Databases* > *Refresh*, y abre el Query Tool
  sobre `bd_selva_prado`.
- Si aparece *current transaction is aborted*, ejecuta `ROLLBACK;`, corrige y repite.
- Ejecuta las pruebas (paso 7) antes de registrar operaciones nuevas.
- Diagrama: clic derecho en `bd_selva_prado` > **ERD For Database**.

## 3. Las tablas

| Grupo | Tablas |
|-------|--------|
| Configuración | `negocio`, `tasa_igv` |
| Maestras | `empleado`, `mesa`, `categoria`, `producto`, `cliente`, `metodo_pago`, `serie_comprobante` |
| Caja | `turno_caja`, `movimiento_caja` |
| Operación | `pedido`, `detalle_pedido`, `comprobante`, `pago` |
| Auditoría | `historial_precio` |

## 4. Un día de trabajo

Los datos de prueba dejan abierta la caja del 15/11 y dos pedidos (9 y 10).
Ejecuta **una sentencia a la vez**. `(SELECT max(id_pedido) FROM pedido)` es el último
pedido creado; los números pueden saltar porque las pruebas consumen correlativos internos.

```sql
SELECT fn_cerrar_caja(154.00);                          -- cierra la caja de prueba
SELECT fn_abrir_caja('40000002', 100.00);               -- DNI del cajero, sencillo inicial
SELECT fn_abrir_pedido(1, '45873211');                  -- mesa, DNI del mozo (NULL = para llevar)
SELECT fn_agregar_producto((SELECT max(id_pedido) FROM pedido), 'Juane de gallina', 2, 'Sin ají');
SELECT * FROM vw_comanda;                               -- cocina y bar
SELECT fn_cerrar_pedido((SELECT max(id_pedido) FROM pedido));                            -- devuelve el total
SELECT fn_cobrar((SELECT max(id_pedido) FROM pedido), 'B001',
  '[{"metodo":"Efectivo","monto":24,"recibido":50},{"metodo":"Yape","monto":20}]');
SELECT * FROM vw_comprobante_detallado ORDER BY fecha_emision DESC;
SELECT * FROM vw_arqueo_caja;
```

Otras: `fn_anular_pedido`, `fn_anular_comprobante`, `fn_registrar_cliente`
(devuelve el id que se pasa a `fn_cobrar` en una factura), `fn_movimiento_caja`.

## 5. Qué se mejoró respecto al informe

| Problema en la versión anterior | Solución |
|---|---|
| Yape/tarjeta aceptaban vuelto (RN13) | Trigger en `pago` |
| Se podía guardar un comprobante con IGV 0 | El IGV es columna calculada |
| Dos pedidos abiertos en la misma mesa | Índice único y trigger |
| Se podían borrar líneas y comprobantes cobrados | Bloqueado; los comprobantes se anulan |
| Comprobante de pedido no pagado o con total digitado | Total automático y `fn_cobrar` |
| IGV 18 % escrito en tres lugares | Tabla `tasa_igv` por régimen y fecha |
| Factura sin datos del comprador | Tabla `cliente` |
| Un solo método de pago por cuenta | Tabla `pago` (pago mixto) |
| Correlativo escrito a mano | `serie_comprobante` |
| Estado de la mesa actualizado a mano | Se calcula (`vw_estado_mesas`) |
| Sin control de caja ni pedidos para llevar | Turnos, arqueo y tipo de pedido |
| Sin permisos | 4 roles |
| Se podía operar con el DNI de otra persona | Cada empleado se vincula a su usuario (`usuario_bd`) |
| Se podían registrar operaciones con fecha pasada | Solo un superusuario puede indicar otra fecha |
| Una línea podía registrarse antes de abrir el pedido | Trigger en `detalle_pedido` |

## 6. Dar acceso a una persona

1. En pgAdmin: *Login/Group Roles > Create*. En *Definition* pon **su** contraseña
   (la escribe la persona o tú, no se guarda en estos scripts); en *Privileges*,
   *Can login* = Sí; en *Membership*, el rol de su puesto (`rol_selva_mozo`,
   `rol_selva_cajero`, `rol_selva_cocina` o `rol_selva_admin`).
2. Vincúlalo con su ficha de empleado:
   `UPDATE empleado SET usuario_bd = 'rosa' WHERE dni = '47120938';`
3. Desde entonces esa persona opera **sin escribir DNI**, siempre con la hora actual:
   `SELECT fn_abrir_pedido(1, NULL);`. Si escribe un DNI ajeno, la base lo rechaza.

El usuario `postgres` no está vinculado a nadie: puede indicar DNI y fecha, por eso
sirve para cargar datos de prueba. No lo uses para la atención diaria.

## 7. Copia de seguridad

```powershell
& "C:\Program Files\PostgreSQL\17\bin\pg_dump.exe" -U postgres -Fc -f "selva_$(Get-Date -f yyyyMMdd).backup" bd_selva_prado
```

Para restaurarla: `pg_restore -U postgres -d bd_selva_prado_restaurada archivo.backup`
(crea antes la base vacía). Guarda la copia fuera de esta computadora.

## 8. Límites (importante)

- **IGV:** quedó en régimen `GENERAL` (18 %). Si el negocio es MYPE de restaurante y
  cumple los requisitos de la Ley 31556, la tasa total es 10.5 % en 2026 y 15 % en 2027:
  `UPDATE negocio SET regimen_igv = 'MYPE_RESTAURANTE';` Confírmalo con tu contador.
- **SUNAT:** esta base registra las ventas, pero no emite comprobantes electrónicos.
- Los DNI `4000000x` y los clientes con RUC son de prueba.
- Si una aplicación se conecta con un único usuario compartido, la base no puede
  distinguir quién opera: cada persona debe tener su propio usuario (sección 6).
- Aún no incluye: dividir una cuenta en varios comprobantes, descuentos, propinas,
  número de comensales, reservas ni servicios del recreo distintos del restaurante
  (entradas, piscina, etc.).
