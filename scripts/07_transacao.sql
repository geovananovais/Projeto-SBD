SET search_path TO deposito;

SELECT id_produto, quantidade_m3 FROM estoque WHERE id_produto IN (2, 5) ORDER BY id_produto;

BEGIN;

INSERT INTO pedido (id_cliente, id_obra, data_pedido, status)
VALUES (940, (SELECT min(id_obra) FROM obra WHERE id_cliente = 940), now(), 'ABERTO');

INSERT INTO item_pedido (id_pedido, id_produto, id_unidade, quantidade, preco_unitario)
SELECT currval(pg_get_serial_sequence('pedido', 'id_pedido')), pu.id_produto, pu.id_unidade, x.quantidade, pu.preco_venda
FROM (VALUES (2, 3, 20.00), (5, 3, 10.00)) AS x (id_produto, id_unidade, quantidade)
JOIN produto_unidade pu ON pu.id_produto = x.id_produto AND pu.id_unidade = x.id_unidade;

INSERT INTO parcela (id_pedido, numero_parcela, valor, data_vencimento)
SELECT currval(pg_get_serial_sequence('pedido', 'id_pedido')),
       k,
       round(t.total * (1 + 0.0149 * 3) / 3, 2),
       CURRENT_DATE + 30 * k
FROM (SELECT sum(quantidade * preco_unitario) AS total
      FROM item_pedido
      WHERE id_pedido = currval(pg_get_serial_sequence('pedido', 'id_pedido'))) t
CROSS JOIN generate_series(1, 3) AS k;

DO $$
DECLARE
    v_parcela INTEGER;
    v_valor   NUMERIC;
BEGIN
    SELECT id_parcela, valor INTO v_parcela, v_valor
    FROM parcela
    WHERE id_pedido = currval(pg_get_serial_sequence('pedido', 'id_pedido'))
      AND numero_parcela = 1;

    CALL sp_registrar_pagamento(v_parcela, v_valor, 'PIX');
END $$;

COMMIT;

SELECT * FROM vw_pedido_resumo WHERE id_pedido = (SELECT max(id_pedido) FROM pedido WHERE id_cliente = 940);
SELECT id_parcela, numero_parcela, valor, data_vencimento, valor_pago, situacao
FROM vw_parcela_situacao
WHERE id_pedido = (SELECT max(id_pedido) FROM pedido WHERE id_cliente = 940)
ORDER BY numero_parcela;
SELECT id_produto, quantidade_m3 FROM estoque WHERE id_produto IN (2, 5) ORDER BY id_produto;

BEGIN;

INSERT INTO pedido (id_cliente, id_obra, data_pedido, status)
VALUES (940, (SELECT min(id_obra) FROM obra WHERE id_cliente = 940), now(), 'ABERTO');

INSERT INTO item_pedido (id_pedido, id_produto, id_unidade, quantidade, preco_unitario)
VALUES (currval(pg_get_serial_sequence('pedido', 'id_pedido')), 2, 3, 5000, 125.00);

ROLLBACK;

SELECT count(*) AS pedidos_de_hoje_do_cliente_940
FROM pedido
WHERE id_cliente = 940 AND data_pedido::date = CURRENT_DATE;
SELECT id_produto, quantidade_m3 FROM estoque WHERE id_produto = 2;

BEGIN;

UPDATE pedido
SET status = 'CANCELADO'
WHERE id_pedido = (SELECT max(id_pedido) FROM pedido WHERE id_cliente = 940);

SELECT id_produto, quantidade_m3 FROM estoque WHERE id_produto IN (2, 5) ORDER BY id_produto;

ROLLBACK;

SELECT id_pedido, status FROM pedido WHERE id_pedido = (SELECT max(id_pedido) FROM pedido WHERE id_cliente = 940);
SELECT id_produto, quantidade_m3 FROM estoque WHERE id_produto IN (2, 5) ORDER BY id_produto;
