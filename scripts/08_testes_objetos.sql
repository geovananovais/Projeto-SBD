SET search_path TO deposito;

SELECT fn_saldo_licenca(2, 2025) AS saldo_licenca_2_em_2025,
       fn_saldo_licenca(2, 2026) AS saldo_licenca_2_em_2026;

DO $$
DECLARE
    v_antes  NUMERIC;
    v_depois NUMERIC;
BEGIN
    SELECT quantidade_m3 INTO v_antes FROM estoque WHERE id_produto = 1;
    BEGIN
        INSERT INTO extracao (id_licenca, id_produto, data_extracao, volume_extraido_m3)
        VALUES (2, 1, DATE '2026-11-21', 100);
        SELECT quantidade_m3 INTO v_depois FROM estoque WHERE id_produto = 1;
        RAISE NOTICE 'OK: extração de 100 m³ aceita; estoque de areia fina foi de % para %', v_antes, v_depois;
        RAISE EXCEPTION 'desfazer teste';
    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM <> 'desfazer teste' THEN RAISE; END IF;
    END;

    BEGIN
        INSERT INTO extracao (id_licenca, id_produto, data_extracao, volume_extraido_m3)
        VALUES (2, 1, DATE '2026-11-21', 20000);
        RAISE NOTICE 'FALHOU: extração acima do limite anual foi aceita';
    EXCEPTION WHEN raise_exception THEN
        RAISE NOTICE 'OK: %', SQLERRM;
    END;

    BEGIN
        INSERT INTO extracao (id_licenca, id_produto, data_extracao, volume_extraido_m3)
        VALUES (3, 1, DATE '2026-11-21', 10);
        RAISE NOTICE 'FALHOU: extração com licença suspensa foi aceita';
    EXCEPTION WHEN raise_exception THEN
        RAISE NOTICE 'OK: %', SQLERRM;
    END;

    BEGIN
        INSERT INTO extracao (id_licenca, id_produto, data_extracao, volume_extraido_m3)
        VALUES (2, 5, DATE '2026-11-21', 10);
        RAISE NOTICE 'FALHOU: extração de brita foi aceita';
    EXCEPTION WHEN raise_exception THEN
        RAISE NOTICE 'OK: %', SQLERRM;
    END;

    BEGIN
        INSERT INTO extracao (id_licenca, id_produto, data_extracao, volume_extraido_m3)
        VALUES (1, 1, DATE '2026-11-21', 10);
        RAISE NOTICE 'FALHOU: extração com licença vencida foi aceita';
    EXCEPTION WHEN raise_exception THEN
        RAISE NOTICE 'OK: %', SQLERRM;
    END;

    BEGIN
        INSERT INTO entrega (id_pedido, id_caminhao, data_entrega, volume_transportado_m3)
        SELECT id_pedido, 1, now(), 30 FROM pedido WHERE status = 'ABERTO' AND id_obra IS NOT NULL LIMIT 1;
        RAISE NOTICE 'FALHOU: entrega acima da capacidade foi aceita';
    EXCEPTION WHEN raise_exception THEN
        RAISE NOTICE 'OK: %', SQLERRM;
    END;

    BEGIN
        INSERT INTO entrega (id_pedido, id_caminhao, data_entrega, volume_transportado_m3)
        SELECT id_pedido, 3, now(), 10 FROM pedido WHERE id_obra IS NULL LIMIT 1;
        RAISE NOTICE 'FALHOU: entrega de pedido de retirada foi aceita';
    EXCEPTION WHEN raise_exception THEN
        RAISE NOTICE 'OK: %', SQLERRM;
    END;

    BEGIN
        INSERT INTO item_compra (id_compra, id_produto, quantidade_m3, custo_m3)
        VALUES (1, 6, 40, 70);
        SELECT quantidade_m3 INTO v_depois FROM estoque WHERE id_produto = 6;
        RAISE NOTICE 'OK: compra de 40 m³ de pó de brita somou no estoque, que ficou em %', v_depois;
        RAISE EXCEPTION 'desfazer teste';
    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM <> 'desfazer teste' THEN RAISE; END IF;
    END;
END $$;

DO $$
DECLARE
    v_parcela INTEGER;
    v_saldo   NUMERIC;
BEGIN
    SELECT s.id_parcela, s.saldo INTO v_parcela, v_saldo
    FROM vw_parcela_situacao s
    JOIN cliente c ON c.id_cliente = s.id_cliente
    WHERE s.situacao = 'ATRASADA' AND s.status_pedido <> 'CANCELADO' AND NOT c.aceita_cheque
    ORDER BY s.id_parcela
    LIMIT 1;

    BEGIN
        CALL sp_registrar_pagamento(v_parcela, v_saldo + 100, 'PIX');
        RAISE NOTICE 'FALHOU: pagamento maior que o saldo foi aceito';
    EXCEPTION WHEN raise_exception THEN
        RAISE NOTICE 'OK: %', SQLERRM;
    END;

    BEGIN
        CALL sp_registrar_pagamento(v_parcela, v_saldo, 'CHEQUE');
        RAISE NOTICE 'FALHOU: cheque de cliente que não aceita cheque foi aceito';
    EXCEPTION WHEN raise_exception THEN
        RAISE NOTICE 'OK: %', SQLERRM;
    END;

    BEGIN
        CALL sp_registrar_pagamento(v_parcela, v_saldo, 'PIX');
        RAISE NOTICE 'OK: parcela % quitada com PIX de %; situação agora: %', v_parcela, v_saldo,
            (SELECT situacao FROM vw_parcela_situacao WHERE id_parcela = v_parcela);
        RAISE EXCEPTION 'desfazer teste';
    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM <> 'desfazer teste' THEN RAISE; END IF;
    END;
END $$;
