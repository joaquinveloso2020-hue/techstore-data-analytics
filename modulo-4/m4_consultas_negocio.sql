-- Motor utilizado: SQL Server (SSMS)
-- ══════════════════════════════════════════
-- RetailPro / TechStore — Consultas SQL de negocio
-- Pre-entrega 4 (Módulo 4)
-- Base: Ventas_Tech_DB (creada en M3 con ventas_tech_db.sql)
-- Autor: Joaquin Veloso
-- ══════════════════════════════════════════

USE Ventas_Tech_DB;
GO

-- En todas las consultas el importe de cada venta es cantidad * precio_unitario,
-- porque la tabla ventas no guarda un total (y no hace falta: se calcula).


-- === CONSULTA 1: Resumen ejecutivo mensual ===
-- Total facturado, cantidad de pedidos y ticket promedio por mes.
-- Agrupo también por año para que marzo 2024 y marzo 2025 no se mezclen
-- cuando haya más datos. Hoy todas las ventas son de marzo 2024: sale una sola fila.
SELECT
    YEAR(fecha_venta)                                  AS anio,
    MONTH(fecha_venta)                                 AS mes,
    SUM(cantidad * precio_unitario)                    AS total_facturado,
    COUNT(*)                                           AS cantidad_pedidos,
    CAST(AVG(cantidad * precio_unitario) AS DECIMAL(10,2)) AS ticket_promedio
FROM ventas
GROUP BY YEAR(fecha_venta), MONTH(fecha_venta)
ORDER BY anio, mes;


-- === CONSULTA 2: Ranking de productos ===
-- Top 5 de productos por total facturado, con las unidades vendidas.
SELECT TOP 5
    id_producto,
    SUM(cantidad)                   AS unidades_vendidas,
    SUM(cantidad * precio_unitario) AS total_facturado
FROM ventas
GROUP BY id_producto
ORDER BY total_facturado DESC;


-- === CONSULTA 3: Clientes recurrentes ===
-- Clientes con más de un pedido. El filtro va en HAVING y no en WHERE
-- porque se aplica sobre el COUNT, que existe recién después de agrupar.
SELECT
    id_cliente,
    COUNT(*)                        AS cantidad_pedidos,
    SUM(cantidad * precio_unitario) AS total_gastado
FROM ventas
GROUP BY id_cliente
HAVING COUNT(*) > 1
ORDER BY total_gastado DESC;


-- === CONSULTA 4: Productos por encima / por debajo del promedio ===
-- Primero armo el total por producto en un CTE. Después comparo cada total
-- contra el promedio de ESOS totales (subconsulta), no contra el promedio
-- de las filas de ventas, que daría otro número.
WITH totales_por_producto AS (
    SELECT
        id_producto,
        SUM(cantidad * precio_unitario) AS total_facturado
    FROM ventas
    GROUP BY id_producto
)
SELECT
    id_producto,
    total_facturado,
    CAST((SELECT AVG(total_facturado) FROM totales_por_producto) AS DECIMAL(10,2))
                                    AS promedio_por_producto,
    CASE
        WHEN total_facturado > (SELECT AVG(total_facturado) FROM totales_por_producto)
            THEN 'Por encima'
        ELSE 'Por debajo'
    END                             AS comparacion_promedio
FROM totales_por_producto
ORDER BY total_facturado DESC;


-- ══════════════════════════════════════════
-- HALLAZGOS
-- ══════════════════════════════════════════
-- 1. Dos productos explican casi toda la facturación. El producto 1 factura
--    $3.600 de un total de $6.444 (56%) con solo 3 unidades, y junto con el
--    producto 3 llegan a $4.950 (77%). Son los únicos 2 de 6 productos por
--    encima del promedio por producto ($1.074).
--
-- 2. Vender más unidades no significa facturar más. El producto 2 es el que
--    más unidades vendió (13, más que cualquier otro), pero quedó 5.º en el
--    ranking con $364, apenas el 6% del total.
--
-- 3. Los 5 clientes compraron 2 veces cada uno, así que todos son recurrentes,
--    pero el gasto está muy concentrado: los clientes 1 y 5 suman $4.740 (74%).
--    Además, el ticket promedio ($644,40) lo tiran para arriba unas pocas
--    ventas grandes: solo 3 de las 10 lo superan, todas de los productos 1 y 3.
