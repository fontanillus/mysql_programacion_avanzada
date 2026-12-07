-- ============================================================
-- UF05 - PROGRAMACIÓN DE OBJETOS MySQL
-- EJERCICIO 20 - EVENTOS
-- Base de datos: tienda_eventos
-- ============================================================

-- EJERCICIO 1. Comprobación y activación del planificador.
-- Consultar el estado actual de la variable global event_scheduler.
-- Si no está activa, habilitarla mediante sentencia SQL.

SHOW GLOBAL VARIABLES LIKE 'event_scheduler';

-- Preparación de entorno

DROP DATABASE IF EXISTS tienda_eventos;
CREATE DATABASE tienda_eventos;
USE tienda_eventos;

CREATE TABLE productos (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    precio DECIMAL(10,2) NOT NULL,
    en_oferta BOOLEAN DEFAULT FALSE
);

CREATE TABLE registros_auditoria (
    id INT AUTO_INCREMENT PRIMARY KEY,
    accion VARCHAR(150) NOT NULL,
    fecha_registro DATETIME NOT NULL
);

CREATE TABLE carritos_abandonados (
    id INT AUTO_INCREMENT PRIMARY KEY,
    usuario_id INT NOT NULL,
    fecha_creacion DATETIME NOT NULL
);

-- Datos de prueba
INSERT INTO productos (nombre, precio, en_oferta) VALUES
('Teclado Mecánico', 85.00, FALSE),
('Ratón Inalámbrico', 45.00, FALSE),
('Monitor 27"', 260.00, FALSE);

INSERT INTO registros_auditoria (accion, fecha_registro) VALUES
('Inicio de sesión admin', NOW() - INTERVAL 45 DAY),
('Cambio de tarifa', NOW() - INTERVAL 15 DAY),
('Exportación de catálogo', NOW() - INTERVAL 2 DAY);

INSERT INTO carritos_abandonados (usuario_id, fecha_creacion) VALUES
(101, NOW() - INTERVAL 10 DAY),
(102, NOW() - INTERVAL 5 DAY),
(103, NOW() - INTERVAL 1 DAY);

-- El Event Scheduler ya está activado (ON).
-- Si estuviera desactivado (OFF), ejecutaríamos: SET GLOBAL event_scheduler = ON;

-- EJERCICIO 2. Evento de una sola ejecución (AT y ON COMPLETION PRESERVE).
-- Crea un evento llamado activar_oferta_flash que se ejecute
-- una sola vez, exactamente 2 minutos después del momento
-- actual: NOW().
-- El evento debe actualizar la tabla productos poniendo en_oferta = TRUE todos los productos cuyo precio sea superior a 50.00.
-- Asegúrate de que el evento no se elimine automáticamente tras ejecutarse.

CREATE EVENT activar_oferta_flash
ON SCHEDULE
    AT NOW() + INTERVAL 2 MINUTE
ON COMPLETION
    PRESERVE
DO
    UPDATE productos AS p
    SET p.en_oferta = TRUE
    WHERE p.precio > 50.00;

-- Verificación del ejercicio 2
SELECT
    p.id,
    p.nombre,
    p.precio,
    p.en_oferta
FROM productos AS p;

SHOW EVENTS FROM tienda_eventos;

-- RESULTADO DE LA VERIFICACIÓN:
-- Transcurridos los 2 minutos, se comprueba que el evento se ha ejecutado automáticamente.
-- Los productos con precio superior a 50.00 tienen en_oferta = TRUE.
-- El producto de 45.00 mantiene en_oferta = FALSE.
-- El evento permanece almacenado gracias a ON COMPLETION PRESERVE.

-- EJERCICIO 3. Evento recurrente de limpieza (EVERY e INTERVAL).
-- Crea un evento llamado limpiar_auditoria_antigua que se ejecute cada día, comenzando a partir de mañana a las 02:00:00.
-- Su acción será eliminar de la tabla registros_auditoria todos los registros con una antigüedad superior a 30 días.

CREATE EVENT limpiar_auditoria_antigua
ON SCHEDULE
    EVERY 1 DAY
    STARTS '2026-12-08 02:00:00'
ON COMPLETION
    PRESERVE
DO
    DELETE FROM registros_auditoria
    WHERE fecha_registro < NOW() - INTERVAL 30 DAY;


-- RESULTADO DE LA VERIFICACIÓN:
-- Se comprueba que el evento se ha creado correctamente.
-- Es recurrente y se ejecutará cada día a las 02:00:00.
-- No tiene fecha de finalización.
-- Primera ejecución programada: 08/12/2026.
-- Pendiente de verificar la eliminación automática de registros.

SHOW EVENTS FROM tienda_eventos;    

-- EJERCICIO 4. Evento recurrente acotado en el tiempo (STARTS y ENDS).
-- Crea un evento llamado depurar_carritos_campana que se ejecute cada 6 horas.
-- Debe iniciarse dentro de 1 hora y finalizar exactamente 7 días después de su inicio.
-- En cada ejecución, eliminará de la tabla carritos_abandonados aquellos carritos creados hace más de 7 días.

CREATE EVENT depurar_carritos_campana
ON SCHEDULE
    EVERY 6 HOUR
    STARTS NOW() + INTERVAL 1 HOUR
    ENDS NOW() + INTERVAL 1 HOUR + INTERVAL 7 DAY
ON COMPLETION
    PRESERVE
DO
    DELETE FROM carritos_abandonados
    WHERE fecha_creacion < NOW() - INTERVAL 7 DAY;

SHOW EVENTS FROM tienda_eventos;    

-- RESULTADO DE LA VERIFICACIÓN:
-- El evento se ha creado correctamente.
-- Es recurrente y está programado cada 6 horas.
-- Comienza una hora después de su creación.
-- Finaliza exactamente 7 días después de su inicio.
-- ON COMPLETION PRESERVE conserva el evento al finalizar.
-- Pendiente de verificar la eliminación automática de carritos.

-- EJERCICIO 5. Consulta y verificación de metadatos.
-- Muestra los eventos de la base de datos tienda_eventos usando SHOW EVENTS.

SHOW EVENTS FROM tienda_eventos; 

-- Realiza una consulta contra INFORMATION_SCHEMA.EVENTS
-- para obtener:
--     EVENT_NAME       (nombre del evento)
--     STATUS           (estado)
--     EVENT_TYPE       (tipo)
--     EVENT_DEFINITION (definición)
--     STARTS           (fecha de inicio)
--     ENDS             (fecha de fin)

-- Únicamente para la base de datos tienda_eventos.

SELECT
    e.EVENT_NAME AS nombre_evento,
    e.STATUS AS estado,
    e.EVENT_TYPE AS tipo_evento,
    e.EVENT_DEFINITION AS definicion_evento,
    e.STARTS AS fecha_inicio,
    e.ENDS AS fecha_fin
FROM INFORMATION_SCHEMA.EVENTS AS e
WHERE e.EVENT_SCHEMA = 'tienda_eventos';

USE tienda_eventos;

-- RESULTADO DE LA VERIFICACIÓN:
-- Se recuperan correctamente los tres eventos de tienda_eventos.
-- El evento de ejecución única aparece como DISABLED.
-- Los dos eventos recurrentes aparecen como ENABLED.
-- Se comprueban sus definiciones y fechas de inicio y fin.
-- Pendiente de verificar la ejecución de los eventos recurrentes.

-- EJERCICIO 6. Gestión y ciclo de vida.
-- Deshabilita temporalmente el evento limpiar_auditoria_antigua sin borrarlo.

ALTER EVENT limpiar_auditoria_antigua DISABLE;

SHOW EVENTS FROM tienda_eventos;

-- RESULTADO:
-- El evento limpiar_auditoria_antigua se ha deshabilitado.
-- No se elimina de la base de datos.
-- No se ejecutará mientras permanezca deshabilitado.
-- Puede reactivarse mediante ALTER EVENT ... ENABLE.

-- Elimina el evento depurar_carritos_campana evitando errores si no existiera.
DROP EVENT IF EXISTS depurar_carritos_campana;

SHOW EVENTS FROM tienda_eventos;
-- RESULTADO DE LA VERIFICACIÓN:
-- El evento depurar_carritos_campana se ha eliminado.
-- IF EXISTS evita errores si el evento no existe.
-- Los otros dos eventos permanecen almacenados.
-- Ambos se encuentran deshabilitados.
-- No quedan eventos activos en tienda_eventos.
