-- =====================================================================
-- 01. TABLAS, RESTRICCIONES E ÍNDICES  (conectado a bd_selva_prado)
-- Recreo Turístico "La Selva del Prado"
-- =====================================================================
BEGIN;

-- Hora de Perú para todas las conexiones nuevas a esta base.
-- Se usa current_database() porque en un hosting la base puede tener otro nombre.
DO $$ BEGIN
    EXECUTE format('ALTER DATABASE %I SET timezone TO %L', current_database(), 'America/Lima');
END $$;
SET timezone TO 'America/Lima';

-- ---------- CONFIGURACIÓN DEL NEGOCIO --------------------------------
CREATE TABLE negocio (
    id_negocio        SMALLINT     NOT NULL DEFAULT 1,
    nombre_comercial  VARCHAR(100) NOT NULL,
    razon_social      VARCHAR(150),
    ruc               CHAR(11),
    direccion         VARCHAR(200),
    regimen_igv       VARCHAR(20)  NOT NULL DEFAULT 'GENERAL',
    CONSTRAINT pk_negocio PRIMARY KEY (id_negocio),
    CONSTRAINT ck_negocio_unico CHECK (id_negocio = 1),   -- una sola fila
    CONSTRAINT ck_negocio_ruc CHECK (ruc ~ '^(10|15|17|20)[0-9]{9}$'),
    CONSTRAINT ck_negocio_regimen CHECK (regimen_igv IN ('GENERAL','MYPE_RESTAURANTE'))
);
COMMENT ON TABLE negocio IS 'Datos del negocio (fila única).';

CREATE TABLE tasa_igv (
    regimen        VARCHAR(20)  NOT NULL,
    vigente_desde  DATE         NOT NULL,
    tasa           NUMERIC(5,4) NOT NULL,   -- IGV + IPM. Ej.: 0.1800
    CONSTRAINT pk_tasa_igv PRIMARY KEY (regimen, vigente_desde),
    CONSTRAINT ck_tasa_regimen CHECK (regimen IN ('GENERAL','MYPE_RESTAURANTE')),
    CONSTRAINT ck_tasa_valor CHECK (tasa >= 0 AND tasa < 1)
);
COMMENT ON TABLE tasa_igv IS 'Tasa total del impuesto según régimen y fecha de vigencia.';

-- ---------- MAESTRAS -------------------------------------------------
CREATE TABLE empleado (
    id_empleado  INT GENERATED ALWAYS AS IDENTITY,
    dni          CHAR(8)      NOT NULL,
    nombres      VARCHAR(60)  NOT NULL,
    apellidos    VARCHAR(60)  NOT NULL,
    telefono     VARCHAR(9),
    rol          VARCHAR(10)  NOT NULL,
    activo       BOOLEAN      NOT NULL DEFAULT TRUE,
    usuario_bd   VARCHAR(63),          -- usuario de PostgreSQL con el que inicia sesión
    CONSTRAINT pk_empleado PRIMARY KEY (id_empleado),
    CONSTRAINT uq_empleado_dni UNIQUE (dni),
    CONSTRAINT uq_empleado_usuario UNIQUE (usuario_bd),
    CONSTRAINT ck_empleado_dni CHECK (dni ~ '^[0-9]{8}$'),
    CONSTRAINT ck_empleado_telefono CHECK (telefono ~ '^9[0-9]{8}$'),
    CONSTRAINT ck_empleado_nombres CHECK (btrim(nombres) <> '' AND btrim(apellidos) <> ''),
    CONSTRAINT ck_empleado_rol CHECK (rol IN ('ADMIN','CAJERO','MOZO','COCINA'))
);

CREATE TABLE mesa (
    id_mesa      INT GENERATED ALWAYS AS IDENTITY,
    numero_mesa  SMALLINT NOT NULL,
    capacidad    SMALLINT NOT NULL,
    operativa    BOOLEAN  NOT NULL DEFAULT TRUE,   -- FALSE = en mantenimiento
    CONSTRAINT pk_mesa PRIMARY KEY (id_mesa),
    CONSTRAINT uq_mesa_numero UNIQUE (numero_mesa),
    CONSTRAINT ck_mesa_numero CHECK (numero_mesa > 0),
    CONSTRAINT ck_mesa_capacidad CHECK (capacidad > 0)
);
COMMENT ON TABLE mesa IS 'LIBRE u OCUPADA no se guarda: lo calcula la vista vw_estado_mesas.';

CREATE TABLE categoria (
    id_categoria      INT GENERATED ALWAYS AS IDENTITY,
    nombre_categoria  VARCHAR(50) NOT NULL,
    area_preparacion  VARCHAR(10) NOT NULL,
    CONSTRAINT pk_categoria PRIMARY KEY (id_categoria),
    CONSTRAINT uq_categoria_nombre UNIQUE (nombre_categoria),
    CONSTRAINT ck_categoria_area CHECK (area_preparacion IN ('COCINA','BAR'))
);

CREATE TABLE producto (
    id_producto   INT GENERATED ALWAYS AS IDENTITY,
    id_categoria  INT          NOT NULL,
    nombre        VARCHAR(80)  NOT NULL,
    descripcion   VARCHAR(200),
    precio        NUMERIC(8,2) NOT NULL,           -- incluye IGV
    disponible    BOOLEAN      NOT NULL DEFAULT TRUE,
    CONSTRAINT pk_producto PRIMARY KEY (id_producto),
    CONSTRAINT fk_producto_categoria FOREIGN KEY (id_categoria) REFERENCES categoria,
    CONSTRAINT ck_producto_nombre CHECK (btrim(nombre) <> ''),
    CONSTRAINT ck_producto_precio CHECK (precio > 0)
);
-- Impide "Juane de gallina" y "juane de gallina" como productos distintos.
CREATE UNIQUE INDEX uq_producto_nombre ON producto (lower(btrim(nombre)));

CREATE TABLE historial_precio (
    id_historial     INT GENERATED ALWAYS AS IDENTITY,
    id_producto      INT          NOT NULL,
    precio_anterior  NUMERIC(8,2) NOT NULL,
    precio_nuevo     NUMERIC(8,2) NOT NULL,
    fecha_cambio     TIMESTAMPTZ  NOT NULL DEFAULT now(),
    usuario_bd       VARCHAR(63)  NOT NULL DEFAULT session_user,
    CONSTRAINT pk_historial_precio PRIMARY KEY (id_historial),
    CONSTRAINT fk_historial_producto FOREIGN KEY (id_producto) REFERENCES producto
);

CREATE TABLE cliente (
    id_cliente           INT GENERATED ALWAYS AS IDENTITY,
    tipo_documento       VARCHAR(3)   NOT NULL,
    numero_documento     VARCHAR(12)  NOT NULL,
    nombre_razon_social  VARCHAR(150) NOT NULL,
    direccion            VARCHAR(200),
    telefono             VARCHAR(9),
    CONSTRAINT pk_cliente PRIMARY KEY (id_cliente),
    CONSTRAINT uq_cliente_documento UNIQUE (tipo_documento, numero_documento),
    CONSTRAINT ck_cliente_tipo CHECK (tipo_documento IN ('DNI','RUC','CE')),
    CONSTRAINT ck_cliente_documento CHECK (
           (tipo_documento = 'DNI' AND numero_documento ~ '^[0-9]{8}$')
        OR (tipo_documento = 'RUC' AND numero_documento ~ '^(10|15|17|20)[0-9]{9}$')
        OR (tipo_documento = 'CE'  AND numero_documento ~ '^[A-Z0-9]{8,12}$')),
    CONSTRAINT ck_cliente_nombre CHECK (btrim(nombre_razon_social) <> ''),
    CONSTRAINT ck_cliente_telefono CHECK (telefono ~ '^9[0-9]{8}$')
);

CREATE TABLE metodo_pago (
    id_metodo      INT GENERATED ALWAYS AS IDENTITY,
    nombre_metodo  VARCHAR(30) NOT NULL,
    es_efectivo    BOOLEAN     NOT NULL DEFAULT FALSE,  -- solo el efectivo da vuelto
    activo         BOOLEAN     NOT NULL DEFAULT TRUE,
    CONSTRAINT pk_metodo_pago PRIMARY KEY (id_metodo),
    CONSTRAINT uq_metodo_nombre UNIQUE (nombre_metodo)
);

CREATE TABLE serie_comprobante (
    serie             CHAR(4)     NOT NULL,
    tipo_comprobante  VARCHAR(7)  NOT NULL,
    ultimo_numero     INT         NOT NULL DEFAULT 0,
    activa            BOOLEAN     NOT NULL DEFAULT TRUE,
    CONSTRAINT pk_serie PRIMARY KEY (serie),
    CONSTRAINT ck_serie_tipo CHECK (tipo_comprobante IN ('BOLETA','FACTURA')),
    CONSTRAINT ck_serie_formato CHECK (serie ~ '^[BF][0-9]{3}$'
                                       AND left(serie,1) = left(tipo_comprobante,1)),
    CONSTRAINT ck_serie_numero CHECK (ultimo_numero BETWEEN 0 AND 99999999)
);

-- ---------- CAJA -----------------------------------------------------
CREATE TABLE turno_caja (
    id_turno        INT GENERATED ALWAYS AS IDENTITY,
    id_cajero       INT           NOT NULL,
    fecha_apertura  TIMESTAMPTZ   NOT NULL DEFAULT now(),
    monto_inicial   NUMERIC(10,2) NOT NULL,
    fecha_cierre    TIMESTAMPTZ,
    monto_contado   NUMERIC(10,2),                 -- efectivo contado al cerrar
    observacion     VARCHAR(200),
    CONSTRAINT pk_turno_caja PRIMARY KEY (id_turno),
    CONSTRAINT fk_turno_cajero FOREIGN KEY (id_cajero) REFERENCES empleado,
    CONSTRAINT ck_turno_inicial CHECK (monto_inicial >= 0),
    CONSTRAINT ck_turno_contado CHECK (monto_contado >= 0),
    CONSTRAINT ck_turno_fechas CHECK (fecha_cierre >= fecha_apertura),
    CONSTRAINT ck_turno_cierre CHECK ((fecha_cierre IS NULL) = (monto_contado IS NULL))
);
-- Solo puede haber UNA caja abierta a la vez.
CREATE UNIQUE INDEX uq_turno_abierto ON turno_caja ((fecha_cierre IS NULL))
    WHERE fecha_cierre IS NULL;

CREATE TABLE movimiento_caja (
    id_movimiento  INT GENERATED ALWAYS AS IDENTITY,
    id_turno       INT           NOT NULL,
    tipo           VARCHAR(7)    NOT NULL,
    concepto       VARCHAR(150)  NOT NULL,
    monto          NUMERIC(10,2) NOT NULL,
    fecha          TIMESTAMPTZ   NOT NULL DEFAULT now(),
    CONSTRAINT pk_movimiento_caja PRIMARY KEY (id_movimiento),
    CONSTRAINT fk_movimiento_turno FOREIGN KEY (id_turno) REFERENCES turno_caja,
    CONSTRAINT ck_movimiento_tipo CHECK (tipo IN ('INGRESO','EGRESO')),
    CONSTRAINT ck_movimiento_concepto CHECK (btrim(concepto) <> ''),
    CONSTRAINT ck_movimiento_monto CHECK (monto > 0)
);

-- ---------- ATENCIÓN -------------------------------------------------
CREATE TABLE pedido (
    id_pedido            INT GENERATED ALWAYS AS IDENTITY,
    tipo_pedido          VARCHAR(6)  NOT NULL DEFAULT 'SALON',
    id_mesa              INT,
    id_mozo              INT         NOT NULL,
    fecha_hora_apertura  TIMESTAMPTZ NOT NULL DEFAULT now(),
    fecha_hora_cierre    TIMESTAMPTZ,
    estado_pedido        VARCHAR(10) NOT NULL DEFAULT 'ABIERTO',
    id_anulado_por       INT,
    motivo_anulacion     VARCHAR(150),
    CONSTRAINT pk_pedido PRIMARY KEY (id_pedido),
    CONSTRAINT fk_pedido_mesa FOREIGN KEY (id_mesa) REFERENCES mesa,
    CONSTRAINT fk_pedido_mozo FOREIGN KEY (id_mozo) REFERENCES empleado,
    CONSTRAINT fk_pedido_anulador FOREIGN KEY (id_anulado_por) REFERENCES empleado,
    CONSTRAINT ck_pedido_tipo CHECK (tipo_pedido IN ('SALON','LLEVAR')),
    CONSTRAINT ck_pedido_mesa CHECK ((tipo_pedido = 'SALON') = (id_mesa IS NOT NULL)),
    CONSTRAINT ck_pedido_estado CHECK (estado_pedido IN ('ABIERTO','CERRADO','PAGADO','ANULADO')),
    CONSTRAINT ck_pedido_fechas CHECK (fecha_hora_cierre >= fecha_hora_apertura),
    CONSTRAINT ck_pedido_cierre CHECK ((estado_pedido = 'ABIERTO') = (fecha_hora_cierre IS NULL)),
    CONSTRAINT ck_pedido_anulacion CHECK (
        CASE WHEN estado_pedido = 'ANULADO'
             THEN id_anulado_por IS NOT NULL AND btrim(coalesce(motivo_anulacion,'')) <> ''
             ELSE id_anulado_por IS NULL AND motivo_anulacion IS NULL END)
);
-- Una mesa no puede tener dos pedidos abiertos (el trigger además impide abrir
-- un pedido si la mesa tiene una cuenta por cobrar).
CREATE UNIQUE INDEX uq_pedido_mesa_abierta ON pedido (id_mesa)
    WHERE estado_pedido = 'ABIERTO';

CREATE TABLE detalle_pedido (
    id_detalle       INT GENERATED ALWAYS AS IDENTITY,
    id_pedido        INT           NOT NULL,
    id_producto      INT           NOT NULL,
    cantidad         SMALLINT      NOT NULL,
    precio_unitario  NUMERIC(8,2)  NOT NULL,       -- lo copia un trigger desde la carta
    subtotal         NUMERIC(10,2) GENERATED ALWAYS AS (cantidad * precio_unitario) STORED,
    estado_linea     VARCHAR(14)   NOT NULL DEFAULT 'PENDIENTE',
    hora_registro    TIMESTAMPTZ   NOT NULL DEFAULT now(),
    observacion      VARCHAR(150),
    CONSTRAINT pk_detalle_pedido PRIMARY KEY (id_detalle),
    CONSTRAINT fk_detalle_pedido FOREIGN KEY (id_pedido) REFERENCES pedido,
    CONSTRAINT fk_detalle_producto FOREIGN KEY (id_producto) REFERENCES producto,
    CONSTRAINT ck_detalle_cantidad CHECK (cantidad > 0),
    CONSTRAINT ck_detalle_precio CHECK (precio_unitario > 0),
    CONSTRAINT ck_detalle_estado CHECK (estado_linea IN
        ('PENDIENTE','EN_PREPARACION','LISTO','ENTREGADO','ANULADO'))
);

-- ---------- COBRO ----------------------------------------------------
CREATE TABLE comprobante (
    id_comprobante    INT GENERATED ALWAYS AS IDENTITY,
    id_pedido         INT           NOT NULL,
    serie             CHAR(4)       NOT NULL,
    numero            INT           NOT NULL,
    id_cliente        INT,
    id_turno          INT           NOT NULL,
    fecha_emision     TIMESTAMPTZ   NOT NULL DEFAULT now(),
    tasa_igv          NUMERIC(5,4)  NOT NULL,      -- tasa vigente al emitir
    total_pagar       NUMERIC(10,2) NOT NULL,      -- lo calcula un trigger
    valor_venta       NUMERIC(10,2) GENERATED ALWAYS AS
                          (round(total_pagar / (1 + tasa_igv), 2)) STORED,
    igv               NUMERIC(10,2) GENERATED ALWAYS AS
                          (total_pagar - round(total_pagar / (1 + tasa_igv), 2)) STORED,
    estado            VARCHAR(8)    NOT NULL DEFAULT 'EMITIDO',
    fecha_anulacion   TIMESTAMPTZ,
    id_anulado_por    INT,
    motivo_anulacion  VARCHAR(150),
    CONSTRAINT pk_comprobante PRIMARY KEY (id_comprobante),
    CONSTRAINT fk_comprobante_pedido FOREIGN KEY (id_pedido) REFERENCES pedido,
    CONSTRAINT fk_comprobante_serie FOREIGN KEY (serie) REFERENCES serie_comprobante,
    CONSTRAINT fk_comprobante_cliente FOREIGN KEY (id_cliente) REFERENCES cliente,
    CONSTRAINT fk_comprobante_turno FOREIGN KEY (id_turno) REFERENCES turno_caja,
    CONSTRAINT fk_comprobante_anulador FOREIGN KEY (id_anulado_por) REFERENCES empleado,
    CONSTRAINT uq_comprobante_numero UNIQUE (serie, numero),
    CONSTRAINT ck_comprobante_numero CHECK (numero BETWEEN 1 AND 99999999),
    CONSTRAINT ck_comprobante_total CHECK (total_pagar > 0),
    CONSTRAINT ck_comprobante_estado CHECK (estado IN ('EMITIDO','ANULADO')),
    CONSTRAINT ck_comprobante_anulacion CHECK (
        CASE WHEN estado = 'ANULADO'
             THEN fecha_anulacion IS NOT NULL AND id_anulado_por IS NOT NULL
                  AND btrim(coalesce(motivo_anulacion,'')) <> ''
             ELSE fecha_anulacion IS NULL AND id_anulado_por IS NULL
                  AND motivo_anulacion IS NULL END)
);
-- Un pedido tiene como máximo un comprobante vigente (los anulados se conservan).
CREATE UNIQUE INDEX uq_comprobante_vigente ON comprobante (id_pedido)
    WHERE estado = 'EMITIDO';

CREATE TABLE pago (
    id_pago         INT GENERATED ALWAYS AS IDENTITY,
    id_comprobante  INT           NOT NULL,
    id_metodo       INT           NOT NULL,
    monto           NUMERIC(10,2) NOT NULL,        -- parte del total que cubre
    monto_recibido  NUMERIC(10,2) NOT NULL,        -- dinero entregado
    vuelto          NUMERIC(10,2) GENERATED ALWAYS AS (monto_recibido - monto) STORED,
    nro_operacion   VARCHAR(30),                   -- Yape / tarjeta
    CONSTRAINT pk_pago PRIMARY KEY (id_pago),
    CONSTRAINT fk_pago_comprobante FOREIGN KEY (id_comprobante) REFERENCES comprobante,
    CONSTRAINT fk_pago_metodo FOREIGN KEY (id_metodo) REFERENCES metodo_pago,
    CONSTRAINT ck_pago_monto CHECK (monto > 0),
    CONSTRAINT ck_pago_recibido CHECK (monto_recibido >= monto)
);

-- ---------- ÍNDICES PARA CLAVES FORÁNEAS Y FECHAS --------------------
CREATE INDEX ix_producto_categoria   ON producto (id_categoria);
CREATE INDEX ix_historial_producto   ON historial_precio (id_producto);
CREATE INDEX ix_turno_cajero         ON turno_caja (id_cajero);
CREATE INDEX ix_movimiento_turno     ON movimiento_caja (id_turno);
CREATE INDEX ix_pedido_mesa          ON pedido (id_mesa);
CREATE INDEX ix_pedido_mozo          ON pedido (id_mozo);
CREATE INDEX ix_pedido_apertura      ON pedido (fecha_hora_apertura);
CREATE INDEX ix_detalle_pedido       ON detalle_pedido (id_pedido);
CREATE INDEX ix_detalle_producto     ON detalle_pedido (id_producto);
CREATE INDEX ix_comprobante_pedido   ON comprobante (id_pedido);
CREATE INDEX ix_comprobante_cliente  ON comprobante (id_cliente);
CREATE INDEX ix_comprobante_turno    ON comprobante (id_turno);
CREATE INDEX ix_comprobante_fecha    ON comprobante (fecha_emision);
CREATE INDEX ix_pago_comprobante     ON pago (id_comprobante);
CREATE INDEX ix_pago_metodo          ON pago (id_metodo);

COMMIT;
