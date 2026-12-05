-- Motor utilizado: SQL Server (SSMS)
-- ══════════════════════════════════════════
-- RetailPro / TechStore — Consultas con JOINs
-- Pre-entrega 5 (Módulo 5)
-- Base: Ventas_Tech_DB (creada en M3 con ventas_tech_db.sql)
-- Autor: Joaquin Veloso
-- ══════════════════════════════════════════

USE Ventas_Tech_DB;
GO


-- Consulta 1: Vista base del proyecto (INNER JOIN)
-- Propósito: tener en una sola fila cada venta con su cliente, ciudad, producto
-- y categoría. Es la consulta que voy a usar como fuente principal en Power BI:
-- categoría sirve para agrupar y ciudad para filtrar.
-- Métricas que voy a llevar a Power BI en M6 desde esta vista:
--   * Facturación mensual: SUM(total_venta) por mes de fecha_venta.
--   * Ranking de productos y de categorías: SUM(total_venta) por producto / categoria.
--   * Ticket promedio: SUM(total_venta) / cantidad de ventas (id_venta).
--   * Recurrencia de clientes: cantidad de ventas por cliente.
SELECT
    v.id_venta,
    v.fecha_venta,
    c.id_cliente,
    c.nombre                           AS cliente,
    c.ciudad,
    p.nombre_producto                  AS producto,
    cat.nombre_categoria               AS categoria,
    v.cantidad,
    v.precio_unitario,
    v.cantidad * v.precio_unitario     AS total_venta
FROM ventas v
INNER JOIN clientes   c   ON v.id_cliente   = c.id_cliente
INNER JOIN productos  p   ON v.id_producto  = p.id_producto
INNER JOIN categorias cat ON p.id_categoria = cat.id_categoria
ORDER BY v.fecha_venta, v.id_venta;
-- Hallazgo: Computación (Laptop Pro 15 y Monitor 4K 27) suma $4.950 de los $6.444 vendidos (77%),
-- y dos clientas, María López (Buenos Aires) y Laura Torres (Tucumán), concentran el 74%.


-- Consulta 2: Clientes sin ventas (LEFT JOIN)
-- Propósito: detectar clientes registrados que nunca compraron, para que CRM los contacte.
-- El LEFT JOIN trae a todos los clientes; los que no tienen venta quedan con
-- las columnas de ventas en NULL, y el WHERE se queda solo con esos.
SELECT
    c.nombre,
    c.email,
    c.fecha_registro
FROM clientes c
LEFT JOIN ventas v ON c.id_cliente = v.id_cliente
WHERE v.id_venta IS NULL;
-- Hallazgo: 0 de los 5 clientes registrados quedó sin comprar. CRM no necesita una
-- campaña de primera compra; el desafío es la frecuencia, porque nadie pasó de 2 compras.


-- Consulta 3: Productos sin ventas (LEFT JOIN)
-- Propósito: identificar artículos del catálogo sin movimiento, para que el área de
-- producto decida si los promociona o los da de baja.
-- La categoría va con LEFT JOIN para no perder un producto que no tenga categoría cargada.
SELECT
    p.nombre_producto,
    cat.nombre_categoria AS categoria,
    p.precio
FROM productos p
LEFT JOIN ventas     v   ON p.id_producto  = v.id_producto
LEFT JOIN categorias cat ON p.id_categoria = cat.id_categoria
WHERE v.id_venta IS NULL;
-- Hallazgo: 0 de los 6 productos del catálogo está sin ventas: todo rota. Para producto
-- el foco no son artículos muertos sino los de baja facturación, como Auriculares BT Pro ($360).


-- Consulta 4: Consolidado por período (UNION ALL)
-- Propósito: comparar los primeros diez días de marzo contra el resto del mes.
-- En mi base no hay canal ni sucursal, así que separo las ventas por fecha:
-- la columna "periodo" no existe en la tabla, la creo como texto fijo en cada SELECT
-- (cumple el rol de la columna "canal" de la consigna).
-- Uso UNION ALL y no UNION para que no se pierda ninguna venta repetida.
SELECT
    periodo,
    COUNT(*)   AS cantidad_ventas,
    SUM(total) AS total_periodo
FROM (
    SELECT fecha_venta, cantidad * precio_unitario AS total, 'Del 1 al 10 de marzo' AS periodo
    FROM ventas
    WHERE fecha_venta BETWEEN '2024-03-01' AND '2024-03-10'
    UNION ALL
    SELECT fecha_venta, cantidad * precio_unitario AS total, 'Del 11 al 31 de marzo' AS periodo
    FROM ventas
    WHERE fecha_venta BETWEEN '2024-03-11' AND '2024-03-31'
) AS consolidado
GROUP BY periodo
ORDER BY periodo;
-- Hallazgo: con la misma cantidad de ventas (5 y 5), del 11 en adelante se facturó $2.824 contra
-- $3.620 de los primeros diez días: 22% menos, sobre todo porque la venta más grande ($2.400) fue el 5/03.


-- ══════════════════════════════════════════
-- EXTRA: consultas de M4 con nombres reales
-- ══════════════════════════════════════════
-- En la devolución de M4 me sugirieron reemplazar los id por nombres cuando
-- viera JOIN. Repito dos consultas de M4 cruzando con las tablas descriptivas.

-- Extra 1: Ranking de productos de M4, con nombre y categoría
-- Propósito: que el ranking se lea sin tener que buscar a qué producto corresponde cada id.
-- Agrupo también por id_producto por si dos productos llegaran a tener el mismo nombre.
SELECT TOP 5
    p.nombre_producto                   AS producto,
    cat.nombre_categoria                AS categoria,
    SUM(v.cantidad)                     AS unidades_vendidas,
    SUM(v.cantidad * v.precio_unitario) AS total_facturado
FROM ventas v
INNER JOIN productos  p   ON v.id_producto  = p.id_producto
INNER JOIN categorias cat ON p.id_categoria = cat.id_categoria
GROUP BY p.id_producto, p.nombre_producto, cat.nombre_categoria
ORDER BY total_facturado DESC;
-- Hallazgo: en M4 el ranking decía "producto 1" y "producto 3"; con nombres se ve que los dos
-- primeros son Laptop Pro 15 y Monitor 4K 27, los dos de Computación: lo que vende es la categoría.

-- Extra 2: Clientes recurrentes de M4, con nombre y ciudad
-- Propósito: que CRM sepa a quién contactar sin traducir ids.
SELECT
    c.nombre                            AS cliente,
    c.ciudad,
    COUNT(*)                            AS cantidad_pedidos,
    SUM(v.cantidad * v.precio_unitario) AS total_gastado
FROM ventas v
INNER JOIN clientes c ON v.id_cliente = c.id_cliente
GROUP BY c.id_cliente, c.nombre, c.ciudad
HAVING COUNT(*) > 1
ORDER BY total_gastado DESC;
-- Hallazgo: los "clientes 1 y 5" de M4 son María López (Buenos Aires) y Laura Torres (Tucumán),
-- las únicas que compraron la Laptop Pro 15. Son las primeras que CRM debería cuidar.
