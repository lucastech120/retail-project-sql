-- Pre-entrega modulo 4 - Consultas multicapa para analisis de negocio
-- Ejecutar sobre retail_project, luego de cargar script.sql.
-- Adaptacion del esquema anterior: crear un catalogo de categorias
-- sin eliminar la columna categoria ni modificar las ventas existentes.
CREATE TABLE IF NOT EXISTS categorias (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(50) NOT NULL UNIQUE
);

INSERT INTO categorias (nombre)
SELECT DISTINCT p.categoria
FROM productos AS p
ON CONFLICT (nombre) DO NOTHING;

-- 1. Rentabilidad por categoria (ingresos brutos).
-- Permite identificar las categorias con mayor volumen de ventas
-- para orientar las decisiones de reposicion y promocion.
-- Umbral definido en 2 unidades porque la base tiene pocos registros
-- de prueba; se muestran las categorias que superan ese volumen.
-- Se usa el precio historico de cada venta, no el precio actual.
SELECT cat.nombre AS categoria,
       SUM(v.cantidad) AS unidades_vendidas,
       SUM(v.cantidad * v.precio_unitario) AS ingreso_total
FROM ventas AS v
JOIN productos AS p ON v.producto_id = p.id
JOIN categorias AS cat ON p.categoria = cat.nombre
GROUP BY cat.id, cat.nombre
HAVING SUM(v.cantidad) > 2
ORDER BY ingreso_total DESC;

-- 2. Clientes sin compras.
-- Identifica clientes registrados que todavia no compraron,
-- para dirigir promociones de primera compra y mejorar la conversion.
SELECT c.id,
       c.nombre AS cliente,
       COALESCE(SUM(v.cantidad), 0) AS unidades_compradas
FROM clientes AS c
LEFT JOIN ventas AS v ON c.id = v.cliente_id
GROUP BY c.id, c.nombre
HAVING COUNT(v.id) = 0
ORDER BY c.nombre;

-- 3. Top de compras por cliente.
-- Identifica el producto comprado con mayor frecuencia y la fecha
-- de la ultima transaccion para personalizar ofertas y fidelizar clientes.
-- Se cuentan registros de compra, no unidades. En caso de empate,
-- se prioriza el producto con menor id para obtener un resultado estable.
SELECT c.nombre AS cliente,
       (
           SELECT p.nombre
           FROM ventas AS v2
           JOIN productos AS p ON v2.producto_id = p.id
           WHERE v2.cliente_id = c.id
           GROUP BY p.id, p.nombre
           ORDER BY COUNT(*) DESC, p.id ASC
           LIMIT 1
       ) AS producto_mas_comprado,
       MAX(v.fecha) AS ultima_transaccion
FROM clientes AS c
JOIN ventas AS v ON c.id = v.cliente_id
GROUP BY c.id, c.nombre
ORDER BY c.nombre;
