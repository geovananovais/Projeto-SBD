SET search_path TO deposito;
SET jit = off;

DROP INDEX IF EXISTS idx_pedido_cliente;

EXPLAIN ANALYZE
SELECT v.id_pedido, v.id_cliente, v.cliente, v.data_pedido::date AS data_pedido, v.valor_total
FROM vw_pedido_resumo v
WHERE v.status <> 'CANCELADO'
  AND v.valor_total > (
      SELECT avg(v2.valor_total)
      FROM vw_pedido_resumo v2
      WHERE v2.id_cliente = v.id_cliente
        AND v2.status <> 'CANCELADO'
  )
ORDER BY v.id_cliente, v.data_pedido;

CREATE INDEX idx_pedido_cliente ON pedido (id_cliente);
ANALYZE pedido;

EXPLAIN ANALYZE
SELECT v.id_pedido, v.id_cliente, v.cliente, v.data_pedido::date AS data_pedido, v.valor_total
FROM vw_pedido_resumo v
WHERE v.status <> 'CANCELADO'
  AND v.valor_total > (
      SELECT avg(v2.valor_total)
      FROM vw_pedido_resumo v2
      WHERE v2.id_cliente = v.id_cliente
        AND v2.status <> 'CANCELADO'
  )
ORDER BY v.id_cliente, v.data_pedido;
