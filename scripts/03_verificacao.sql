SET search_path TO deposito;

SELECT 'cliente' AS tabela, count(*) AS linhas FROM cliente
UNION ALL SELECT 'obra', count(*) FROM obra
UNION ALL SELECT 'produto', count(*) FROM produto
UNION ALL SELECT 'unidade_medida', count(*) FROM unidade_medida
UNION ALL SELECT 'produto_unidade', count(*) FROM produto_unidade
UNION ALL SELECT 'pedido', count(*) FROM pedido
UNION ALL SELECT 'item_pedido', count(*) FROM item_pedido
UNION ALL SELECT 'fornecedor', count(*) FROM fornecedor
UNION ALL SELECT 'compra', count(*) FROM compra
UNION ALL SELECT 'item_compra', count(*) FROM item_compra
UNION ALL SELECT 'parcela', count(*) FROM parcela
UNION ALL SELECT 'pagamento', count(*) FROM pagamento
UNION ALL SELECT 'estoque', count(*) FROM estoque
UNION ALL SELECT 'motorista', count(*) FROM motorista
UNION ALL SELECT 'caminhao', count(*) FROM caminhao
UNION ALL SELECT 'entrega', count(*) FROM entrega
UNION ALL SELECT 'licenca', count(*) FROM licenca
UNION ALL SELECT 'extracao', count(*) FROM extracao
ORDER BY linhas DESC;

SELECT min(data_pedido)::date AS primeiro_pedido, max(data_pedido)::date AS ultimo_pedido FROM pedido;

SELECT 'entregas acima da capacidade do caminhão' AS regra, count(*) AS violacoes
FROM entrega e JOIN caminhao c ON c.id_caminhao = e.id_caminhao
WHERE e.volume_transportado_m3 > c.capacidade_m3
UNION ALL
SELECT 'entregas de pedido sem obra ou cancelado', count(*)
FROM entrega e JOIN pedido p ON p.id_pedido = e.id_pedido
WHERE p.id_obra IS NULL OR p.status = 'CANCELADO'
UNION ALL
SELECT 'extração acima do limite anual da licença', count(*)
FROM (SELECT e.id_licenca, extract(year FROM e.data_extracao), sum(e.volume_extraido_m3) AS total
      FROM extracao e GROUP BY 1, 2) x
JOIN licenca l ON l.id_licenca = x.id_licenca
WHERE x.total > l.limite_anual_m3
UNION ALL
SELECT 'extração fora da validade ou de produto que não é areia', count(*)
FROM extracao e
JOIN licenca l ON l.id_licenca = e.id_licenca
JOIN produto pr ON pr.id_produto = e.id_produto
WHERE e.data_extracao NOT BETWEEN l.data_emissao AND l.data_validade OR pr.categoria <> 'AREIA'
UNION ALL
SELECT 'parcelas com pagamento acima do valor', count(*)
FROM (SELECT pa.id_parcela FROM parcela pa JOIN pagamento pg ON pg.id_parcela = pa.id_parcela
      GROUP BY pa.id_parcela, pa.valor HAVING sum(pg.valor_pago) > pa.valor) x
UNION ALL
SELECT 'pagamentos em cheque de cliente que não aceita cheque', count(*)
FROM pagamento pg
JOIN parcela pa ON pa.id_parcela = pg.id_parcela
JOIN pedido p ON p.id_pedido = pa.id_pedido
JOIN cliente c ON c.id_cliente = p.id_cliente
WHERE pg.forma_pagamento = 'CHEQUE' AND NOT c.aceita_cheque
UNION ALL
SELECT 'pedidos sem nenhuma parcela', count(*)
FROM pedido p WHERE NOT EXISTS (SELECT 1 FROM parcela pa WHERE pa.id_pedido = p.id_pedido)
ORDER BY regra;

SELECT pr.nome,
       e.quantidade_m3 AS estoque_gravado,
       round(coalesce(c.entrada, 0) + coalesce(x.entrada, 0) - coalesce(v.saida, 0), 3) AS estoque_calculado
FROM estoque e
JOIN produto pr ON pr.id_produto = e.id_produto
LEFT JOIN (SELECT id_produto, sum(quantidade_m3) AS entrada FROM item_compra GROUP BY id_produto) c
       ON c.id_produto = e.id_produto
LEFT JOIN (SELECT id_produto, sum(volume_extraido_m3) AS entrada FROM extracao GROUP BY id_produto) x
       ON x.id_produto = e.id_produto
LEFT JOIN (SELECT ip.id_produto, sum(ip.quantidade * pu.fator_m3) AS saida
           FROM item_pedido ip
           JOIN pedido p ON p.id_pedido = ip.id_pedido
           JOIN produto_unidade pu ON pu.id_produto = ip.id_produto AND pu.id_unidade = ip.id_unidade
           WHERE p.status <> 'CANCELADO'
           GROUP BY ip.id_produto) v
       ON v.id_produto = e.id_produto
ORDER BY pr.id_produto;

DO $$
BEGIN
    BEGIN
        INSERT INTO cliente (nome, tipo_pessoa, cpf_cnpj, telefone) VALUES ('Teste', 'PF', '123', '62999990000');
        RAISE NOTICE 'FALHOU: CPF com 3 dígitos foi aceito';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'OK: CPF com tamanho errado foi rejeitado';
    END;

    BEGIN
        INSERT INTO cliente (nome, tipo_pessoa, cpf_cnpj, telefone)
        SELECT 'Teste', 'PF', cpf_cnpj, '62999990000' FROM cliente WHERE id_cliente = 1;
        RAISE NOTICE 'FALHOU: CPF repetido foi aceito';
    EXCEPTION WHEN unique_violation THEN
        RAISE NOTICE 'OK: CPF repetido foi rejeitado';
    END;

    BEGIN
        INSERT INTO pedido (id_cliente, id_obra, status)
        SELECT c.id_cliente, o.id_obra, 'ABERTO'
        FROM cliente c, obra o
        WHERE o.id_cliente <> c.id_cliente
        LIMIT 1;
        RAISE NOTICE 'FALHOU: pedido com obra de outro cliente foi aceito';
    EXCEPTION WHEN foreign_key_violation THEN
        RAISE NOTICE 'OK: pedido com obra de outro cliente foi rejeitado';
    END;

    BEGIN
        INSERT INTO item_pedido (id_pedido, id_produto, id_unidade, quantidade, preco_unitario)
        VALUES (1, 1, 99, 1, 10);
        RAISE NOTICE 'FALHOU: unidade não cadastrada para o produto foi aceita';
    EXCEPTION WHEN foreign_key_violation THEN
        RAISE NOTICE 'OK: venda em unidade não cadastrada para o produto foi rejeitada';
    END;

    BEGIN
        INSERT INTO parcela (id_pedido, numero_parcela, valor, data_vencimento) VALUES (1, 13, 100, CURRENT_DATE);
        RAISE NOTICE 'FALHOU: parcela 13 foi aceita';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'OK: parcela acima de 12 foi rejeitada';
    END;

    BEGIN
        INSERT INTO pagamento (id_parcela, valor_pago, forma_pagamento) VALUES (1, 50, 'BOLETO');
        RAISE NOTICE 'FALHOU: forma de pagamento BOLETO foi aceita';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'OK: forma de pagamento inexistente foi rejeitada';
    END;

    BEGIN
        UPDATE estoque SET quantidade_m3 = -1 WHERE id_produto = 1;
        RAISE NOTICE 'FALHOU: estoque negativo foi aceito';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'OK: estoque negativo foi rejeitado';
    END;

    BEGIN
        INSERT INTO caminhao (id_motorista, placa, modelo, capacidade_m3, ano_fabricacao) VALUES (1, 'ABC1234', 'Teste', 10, 2020);
        RAISE NOTICE 'FALHOU: segundo caminhão para o mesmo motorista foi aceito';
    EXCEPTION WHEN unique_violation THEN
        RAISE NOTICE 'OK: motorista que já tem caminhão foi rejeitado';
    END;

    BEGIN
        INSERT INTO licenca (numero_licenca, orgao_emissor, data_emissao, data_validade, limite_anual_m3)
        VALUES ('LO-TESTE', 'SEMAD-GO', '2026-01-01', '2025-01-01', 1000);
        RAISE NOTICE 'FALHOU: licença com validade antes da emissão foi aceita';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'OK: licença com validade antes da emissão foi rejeitada';
    END;
END $$;
