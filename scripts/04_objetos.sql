SET search_path TO deposito;

CREATE OR REPLACE VIEW vw_pedido_resumo AS
SELECT p.id_pedido,
       p.id_cliente,
       c.nome AS cliente,
       c.tipo_pessoa,
       p.data_pedido,
       p.status,
       CASE WHEN p.id_obra IS NULL THEN 'RETIRADA' ELSE 'ENTREGA' END AS modalidade,
       round(sum(ip.quantidade * ip.preco_unitario), 2) AS valor_total,
       round(sum(ip.quantidade * pu.fator_m3), 2) AS volume_m3,
       (SELECT count(*) FROM parcela pa WHERE pa.id_pedido = p.id_pedido) AS qtd_parcelas
FROM pedido p
JOIN cliente c ON c.id_cliente = p.id_cliente
JOIN item_pedido ip ON ip.id_pedido = p.id_pedido
JOIN produto_unidade pu ON pu.id_produto = ip.id_produto AND pu.id_unidade = ip.id_unidade
GROUP BY p.id_pedido, p.id_cliente, c.nome, c.tipo_pessoa, p.data_pedido, p.status, p.id_obra;

CREATE OR REPLACE VIEW vw_parcela_situacao AS
SELECT pa.id_parcela,
       pa.id_pedido,
       p.id_cliente,
       p.status AS status_pedido,
       pa.numero_parcela,
       pa.valor,
       pa.data_vencimento,
       coalesce(sum(pg.valor_pago), 0) AS valor_pago,
       pa.valor - coalesce(sum(pg.valor_pago), 0) AS saldo,
       CASE WHEN coalesce(sum(pg.valor_pago), 0) >= pa.valor THEN 'PAGA'
            WHEN pa.data_vencimento < CURRENT_DATE THEN 'ATRASADA'
            ELSE 'A VENCER' END AS situacao
FROM parcela pa
JOIN pedido p ON p.id_pedido = pa.id_pedido
LEFT JOIN pagamento pg ON pg.id_parcela = pa.id_parcela
GROUP BY pa.id_parcela, pa.id_pedido, p.id_cliente, p.status, pa.numero_parcela, pa.valor, pa.data_vencimento;

CREATE OR REPLACE FUNCTION fn_saldo_licenca(p_id_licenca INTEGER, p_ano INTEGER)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_limite    NUMERIC;
    v_extraido  NUMERIC;
BEGIN
    SELECT limite_anual_m3 INTO v_limite
    FROM licenca
    WHERE id_licenca = p_id_licenca;

    IF v_limite IS NULL THEN
        RAISE EXCEPTION 'Licença % não existe', p_id_licenca;
    END IF;

    SELECT coalesce(sum(volume_extraido_m3), 0) INTO v_extraido
    FROM extracao
    WHERE id_licenca = p_id_licenca
      AND extract(year FROM data_extracao) = p_ano;

    RETURN v_limite - v_extraido;
END;
$$;

CREATE OR REPLACE PROCEDURE sp_registrar_pagamento(
    p_id_parcela INTEGER,
    p_valor      NUMERIC,
    p_forma      VARCHAR,
    p_data       DATE DEFAULT CURRENT_DATE
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_saldo         NUMERIC;
    v_status        VARCHAR;
    v_aceita_cheque BOOLEAN;
BEGIN
    SELECT s.saldo, s.status_pedido, c.aceita_cheque
      INTO v_saldo, v_status, v_aceita_cheque
    FROM vw_parcela_situacao s
    JOIN cliente c ON c.id_cliente = s.id_cliente
    WHERE s.id_parcela = p_id_parcela;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Parcela % não existe', p_id_parcela;
    END IF;
    IF v_status = 'CANCELADO' THEN
        RAISE EXCEPTION 'A parcela % é de um pedido cancelado', p_id_parcela;
    END IF;
    IF p_valor > v_saldo THEN
        RAISE EXCEPTION 'Valor % maior que o saldo da parcela (%)', p_valor, v_saldo;
    END IF;
    IF p_forma = 'CHEQUE' AND NOT v_aceita_cheque THEN
        RAISE EXCEPTION 'Este cliente não paga com cheque';
    END IF;

    INSERT INTO pagamento (id_parcela, data_pagamento, valor_pago, forma_pagamento)
    VALUES (p_id_parcela, p_data, p_valor, p_forma);
END;
$$;

CREATE OR REPLACE FUNCTION fn_trg_movimenta_estoque()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_produto     INTEGER;
    v_volume      NUMERIC;
    v_disponivel  NUMERIC;
BEGIN
    IF TG_TABLE_NAME = 'item_pedido' THEN
        v_produto := NEW.id_produto;
        SELECT -NEW.quantidade * fator_m3 INTO v_volume
        FROM produto_unidade
        WHERE id_produto = NEW.id_produto AND id_unidade = NEW.id_unidade;

        SELECT quantidade_m3 INTO v_disponivel FROM estoque WHERE id_produto = v_produto;
        IF v_disponivel + v_volume < 0 THEN
            RAISE EXCEPTION 'Estoque insuficiente do produto %: há % m³ e o pedido precisa de % m³',
                v_produto, v_disponivel, round(-v_volume, 3);
        END IF;

    ELSIF TG_TABLE_NAME = 'item_compra' THEN
        v_produto := NEW.id_produto;
        v_volume  := NEW.quantidade_m3;

    ELSIF TG_TABLE_NAME = 'extracao' THEN
        v_produto := NEW.id_produto;
        v_volume  := NEW.volume_extraido_m3;

    ELSIF TG_TABLE_NAME = 'pedido' THEN
        UPDATE estoque e
           SET quantidade_m3 = e.quantidade_m3 + d.volume,
               data_atualizacao = now()
          FROM (SELECT ip.id_produto, sum(ip.quantidade * pu.fator_m3) AS volume
                FROM item_pedido ip
                JOIN produto_unidade pu ON pu.id_produto = ip.id_produto AND pu.id_unidade = ip.id_unidade
                WHERE ip.id_pedido = NEW.id_pedido
                GROUP BY ip.id_produto) d
         WHERE e.id_produto = d.id_produto;
        RETURN NEW;
    END IF;

    UPDATE estoque
       SET quantidade_m3 = quantidade_m3 + v_volume,
           data_atualizacao = now()
     WHERE id_produto = v_produto;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER trg_item_pedido_estoque
AFTER INSERT ON item_pedido
FOR EACH ROW EXECUTE FUNCTION fn_trg_movimenta_estoque();

CREATE OR REPLACE TRIGGER trg_item_compra_estoque
AFTER INSERT ON item_compra
FOR EACH ROW EXECUTE FUNCTION fn_trg_movimenta_estoque();

CREATE OR REPLACE TRIGGER trg_extracao_estoque
AFTER INSERT ON extracao
FOR EACH ROW EXECUTE FUNCTION fn_trg_movimenta_estoque();

CREATE OR REPLACE TRIGGER trg_pedido_cancelado_estoque
AFTER UPDATE OF status ON pedido
FOR EACH ROW
WHEN (OLD.status <> 'CANCELADO' AND NEW.status = 'CANCELADO')
EXECUTE FUNCTION fn_trg_movimenta_estoque();

CREATE OR REPLACE FUNCTION fn_trg_valida_extracao()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_lic       licenca%ROWTYPE;
    v_categoria VARCHAR;
    v_saldo     NUMERIC;
BEGIN
    SELECT * INTO v_lic FROM licenca WHERE id_licenca = NEW.id_licenca;
    SELECT categoria INTO v_categoria FROM produto WHERE id_produto = NEW.id_produto;

    IF v_categoria <> 'AREIA' THEN
        RAISE EXCEPTION 'A draga só extrai areia; o produto % é %', NEW.id_produto, v_categoria;
    END IF;
    IF v_lic.status = 'SUSPENSA' THEN
        RAISE EXCEPTION 'A licença % está suspensa', v_lic.numero_licenca;
    END IF;
    IF NEW.data_extracao NOT BETWEEN v_lic.data_emissao AND v_lic.data_validade THEN
        RAISE EXCEPTION 'A licença % não é válida em %', v_lic.numero_licenca, NEW.data_extracao;
    END IF;

    v_saldo := fn_saldo_licenca(NEW.id_licenca, extract(year FROM NEW.data_extracao)::int);
    IF NEW.volume_extraido_m3 > v_saldo THEN
        RAISE EXCEPTION 'Extração de % m³ ultrapassa o limite anual da licença %: restam % m³',
            NEW.volume_extraido_m3, v_lic.numero_licenca, v_saldo;
    END IF;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER trg_valida_extracao
BEFORE INSERT ON extracao
FOR EACH ROW EXECUTE FUNCTION fn_trg_valida_extracao();

CREATE OR REPLACE FUNCTION fn_trg_valida_entrega()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_capacidade NUMERIC;
    v_status     VARCHAR;
    v_obra       INTEGER;
BEGIN
    SELECT capacidade_m3 INTO v_capacidade FROM caminhao WHERE id_caminhao = NEW.id_caminhao;
    SELECT status, id_obra INTO v_status, v_obra FROM pedido WHERE id_pedido = NEW.id_pedido;

    IF NEW.volume_transportado_m3 > v_capacidade THEN
        RAISE EXCEPTION 'Volume de % m³ passa da capacidade do caminhão (% m³)',
            NEW.volume_transportado_m3, v_capacidade;
    END IF;
    IF v_status = 'CANCELADO' THEN
        RAISE EXCEPTION 'O pedido % está cancelado', NEW.id_pedido;
    END IF;
    IF v_obra IS NULL THEN
        RAISE EXCEPTION 'O pedido % é de retirada no depósito e não tem obra para entrega', NEW.id_pedido;
    END IF;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE TRIGGER trg_valida_entrega
BEFORE INSERT ON entrega
FOR EACH ROW EXECUTE FUNCTION fn_trg_valida_entrega();
