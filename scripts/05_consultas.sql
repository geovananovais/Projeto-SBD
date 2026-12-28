SET search_path TO deposito;

-- Consulta 1. Quais clientes já compraram todos os seis produtos do depósito?
SELECT c.id_cliente, c.nome, c.tipo_pessoa
FROM cliente c
WHERE NOT EXISTS (
    SELECT 1
    FROM produto pr
    WHERE pr.ativo
      AND NOT EXISTS (
          SELECT 1
          FROM pedido p
          JOIN item_pedido ip ON ip.id_pedido = p.id_pedido
          WHERE p.id_cliente = c.id_cliente
            AND ip.id_produto = pr.id_produto
            AND p.status <> 'CANCELADO'
      )
)
ORDER BY c.nome;

-- Consulta 2. Quanto a draga extraiu, acumulado mês a mês, e quanto falta para atingir o limite da licença?
WITH mensal AS (
    SELECT e.id_licenca,
           date_trunc('month', e.data_extracao)::date AS mes,
           sum(e.volume_extraido_m3) AS volume_mes
    FROM extracao e
    GROUP BY e.id_licenca, date_trunc('month', e.data_extracao)
)
SELECT l.numero_licenca,
       to_char(m.mes, 'YYYY-MM') AS mes,
       m.volume_mes,
       sum(m.volume_mes) OVER w AS acumulado_no_ano,
       l.limite_anual_m3 - sum(m.volume_mes) OVER w AS falta_para_o_limite,
       round(100 * sum(m.volume_mes) OVER w / l.limite_anual_m3, 1) AS pct_do_limite
FROM mensal m
JOIN licenca l ON l.id_licenca = m.id_licenca
WINDOW w AS (PARTITION BY m.id_licenca, extract(year FROM m.mes) ORDER BY m.mes)
ORDER BY m.mes, l.numero_licenca;

-- Consulta 3. Qual foi o faturamento mensal de cada produto e a variação em relação ao mês anterior?
WITH faturamento AS (
    SELECT pr.nome AS produto,
           date_trunc('month', p.data_pedido)::date AS mes,
           round(sum(ip.quantidade * ip.preco_unitario), 2) AS valor
    FROM pedido p
    JOIN item_pedido ip ON ip.id_pedido = p.id_pedido
    JOIN produto pr ON pr.id_produto = ip.id_produto
    WHERE p.status <> 'CANCELADO'
    GROUP BY pr.nome, date_trunc('month', p.data_pedido)
)
SELECT produto,
       to_char(mes, 'YYYY-MM') AS mes,
       valor AS faturamento,
       LAG(valor) OVER (PARTITION BY produto ORDER BY mes) AS mes_anterior,
       round(100 * (valor - LAG(valor) OVER (PARTITION BY produto ORDER BY mes))
                 / LAG(valor) OVER (PARTITION BY produto ORDER BY mes), 1) AS variacao_pct
FROM faturamento
ORDER BY produto, mes;

-- Consulta 4. Quais construtoras têm parcelas vencidas e não pagas, e qual o valor total em atraso de cada uma?
SELECT c.id_cliente,
       c.nome,
       count(*) AS parcelas_em_atraso,
       sum(s.saldo) AS total_em_atraso,
       CURRENT_DATE - min(s.data_vencimento) AS dias_da_mais_antiga
FROM cliente c
JOIN vw_parcela_situacao s ON s.id_cliente = c.id_cliente
WHERE c.tipo_pessoa = 'PJ'
  AND s.status_pedido <> 'CANCELADO'
  AND s.situacao = 'ATRASADA'
GROUP BY c.id_cliente, c.nome
ORDER BY total_em_atraso DESC;

-- Consulta 5. Quais pedidos ficaram acima da média de valor dos pedidos do próprio cliente?
SELECT v.id_pedido,
       v.id_cliente,
       v.cliente,
       v.data_pedido::date AS data_pedido,
       v.valor_total
FROM vw_pedido_resumo v
WHERE v.status <> 'CANCELADO'
  AND v.valor_total > (
      SELECT avg(v2.valor_total)
      FROM vw_pedido_resumo v2
      WHERE v2.id_cliente = v.id_cliente
        AND v2.status <> 'CANCELADO'
  )
ORDER BY v.id_cliente, v.data_pedido;

-- Consulta 6. Qual caminhão transportou mais volume em cada mês e qual o aproveitamento médio da sua capacidade por viagem?
WITH mensal AS (
    SELECT date_trunc('month', e.data_entrega)::date AS mes,
           ca.placa,
           ca.modelo,
           m.nome AS motorista,
           count(*) AS viagens,
           sum(e.volume_transportado_m3) AS volume_m3,
           round(100 * avg(e.volume_transportado_m3 / ca.capacidade_m3), 1) AS aproveitamento_pct
    FROM entrega e
    JOIN caminhao ca ON ca.id_caminhao = e.id_caminhao
    JOIN motorista m ON m.id_motorista = ca.id_motorista
    GROUP BY date_trunc('month', e.data_entrega), ca.placa, ca.modelo, m.nome
), ranking AS (
    SELECT mensal.*,
           RANK() OVER (PARTITION BY mes ORDER BY volume_m3 DESC) AS posicao
    FROM mensal
)
SELECT to_char(mes, 'YYYY-MM') AS mes, placa, modelo, motorista, viagens, volume_m3, aproveitamento_pct
FROM ranking
WHERE posicao = 1
ORDER BY mes;

-- Consulta 7. Quais bairros recebem mais entregas e qual o tempo médio entre o pedido e a entrega?
WITH primeira_viagem AS (
    SELECT id_pedido, min(data_entrega) AS data_entrega, count(*) AS viagens
    FROM entrega
    GROUP BY id_pedido
)
SELECT o.bairro,
       o.cidade,
       count(*) AS pedidos_entregues,
       sum(pv.viagens) AS viagens,
       round(avg(extract(epoch FROM pv.data_entrega - p.data_pedido) / 3600), 1) AS horas_ate_entrega
FROM primeira_viagem pv
JOIN pedido p ON p.id_pedido = pv.id_pedido
JOIN obra o ON o.id_obra = p.id_obra
GROUP BY o.bairro, o.cidade
ORDER BY pedidos_entregues DESC;

-- Consulta 8. Qual a margem da brita por tipo, comparando o preço de venda com o custo de compra na pedreira?
WITH venda AS (
    SELECT ip.id_produto,
           sum(ip.quantidade * pu.fator_m3) AS volume_vendido_m3,
           sum(ip.quantidade * ip.preco_unitario) / sum(ip.quantidade * pu.fator_m3) AS preco_medio_m3
    FROM item_pedido ip
    JOIN pedido p ON p.id_pedido = ip.id_pedido
    JOIN produto_unidade pu ON pu.id_produto = ip.id_produto AND pu.id_unidade = ip.id_unidade
    WHERE p.status <> 'CANCELADO'
    GROUP BY ip.id_produto
), custo AS (
    SELECT id_produto,
           sum(quantidade_m3 * custo_m3) / sum(quantidade_m3) AS custo_medio_m3
    FROM item_compra
    GROUP BY id_produto
)
SELECT pr.nome,
       round(v.volume_vendido_m3, 1) AS volume_vendido_m3,
       round(v.preco_medio_m3, 2) AS preco_medio_m3,
       round(c.custo_medio_m3, 2) AS custo_medio_m3,
       round(v.preco_medio_m3 - c.custo_medio_m3, 2) AS margem_m3,
       round(100 * (v.preco_medio_m3 - c.custo_medio_m3) / v.preco_medio_m3, 1) AS margem_pct
FROM produto pr
JOIN venda v ON v.id_produto = pr.id_produto
JOIN custo c ON c.id_produto = pr.id_produto
WHERE pr.categoria = 'BRITA'
ORDER BY margem_pct DESC;

-- Consulta 9. Como pessoas físicas e construtoras diferem em ticket médio, volume comprado e uso de pagamento a prazo?
SELECT tipo_pessoa,
       count(*) AS pedidos,
       round(avg(valor_total), 2) AS ticket_medio,
       round(avg(volume_m3), 2) AS volume_medio_m3,
       round(sum(volume_m3), 1) AS volume_total_m3,
       round(100.0 * count(*) FILTER (WHERE qtd_parcelas > 1) / count(*), 1) AS pct_a_prazo,
       round(avg(qtd_parcelas) FILTER (WHERE qtd_parcelas > 1), 1) AS media_parcelas_a_prazo
FROM vw_pedido_resumo
WHERE status <> 'CANCELADO'
GROUP BY tipo_pessoa;

-- Consulta 10. Quais produtos estão com estoque abaixo do consumo médio de uma semana?
SELECT pr.nome,
       e.quantidade_m3 AS estoque_m3,
       round(cs.consumo_semanal_m3, 1) AS consumo_semanal_m3,
       round(7 * e.quantidade_m3 / cs.consumo_semanal_m3, 1) AS dias_de_cobertura
FROM estoque e
JOIN produto pr ON pr.id_produto = e.id_produto
CROSS JOIN LATERAL (
    SELECT sum(ip.quantidade * pu.fator_m3) / 8 AS consumo_semanal_m3
    FROM item_pedido ip
    JOIN pedido p ON p.id_pedido = ip.id_pedido
    JOIN produto_unidade pu ON pu.id_produto = ip.id_produto AND pu.id_unidade = ip.id_unidade
    WHERE ip.id_produto = e.id_produto
      AND p.status <> 'CANCELADO'
      AND p.data_pedido > (SELECT max(data_pedido) FROM pedido) - INTERVAL '8 weeks'
) cs
WHERE e.quantidade_m3 < cs.consumo_semanal_m3
ORDER BY dias_de_cobertura;

-- Consulta 11. Quem são os 10 clientes que mais faturaram nos últimos 12 meses e quanto cada um representa do total?
WITH ultimos_12_meses AS (
    SELECT id_cliente, cliente, tipo_pessoa, sum(valor_total) AS faturamento
    FROM vw_pedido_resumo
    WHERE status <> 'CANCELADO'
      AND data_pedido > (SELECT max(data_pedido) FROM pedido) - INTERVAL '12 months'
    GROUP BY id_cliente, cliente, tipo_pessoa
)
SELECT id_cliente,
       cliente,
       tipo_pessoa,
       faturamento,
       round(100 * faturamento / sum(faturamento) OVER (), 2) AS pct_do_total,
       RANK() OVER (ORDER BY faturamento DESC) AS posicao
FROM ultimos_12_meses
ORDER BY faturamento DESC
LIMIT 10;

-- Consulta 12. Quais clientes compraram mais de R$ 50 mil em 2025, e em quantos pedidos?
SELECT c.id_cliente,
       c.nome,
       count(DISTINCT p.id_pedido) AS pedidos,
       round(sum(ip.quantidade * ip.preco_unitario), 2) AS total_2025
FROM cliente c
JOIN pedido p ON p.id_cliente = c.id_cliente
JOIN item_pedido ip ON ip.id_pedido = p.id_pedido
WHERE p.status <> 'CANCELADO'
  AND p.data_pedido >= DATE '2025-01-01'
  AND p.data_pedido <  DATE '2026-01-01'
GROUP BY c.id_cliente, c.nome
HAVING sum(ip.quantidade * ip.preco_unitario) > 50000
ORDER BY total_2025 DESC;

-- Consulta 13. Quais clientes foram cadastrados e nunca fizeram nenhum pedido?
SELECT c.id_cliente, c.nome, c.tipo_pessoa, c.data_cadastro
FROM cliente c
WHERE NOT EXISTS (SELECT 1 FROM pedido p WHERE p.id_cliente = c.id_cliente)
ORDER BY c.data_cadastro;

-- Consulta 14. Quais pedidos precisaram de mais de uma viagem, com quantos caminhões e qual o volume total?
SELECT p.id_pedido,
       c.nome AS cliente,
       o.nome_obra,
       count(*) AS viagens,
       count(DISTINCT e.id_caminhao) AS caminhoes_diferentes,
       sum(e.volume_transportado_m3) AS volume_total_m3
FROM pedido p
JOIN cliente c ON c.id_cliente = p.id_cliente
JOIN obra o ON o.id_obra = p.id_obra
JOIN entrega e ON e.id_pedido = p.id_pedido
GROUP BY p.id_pedido, c.nome, o.nome_obra
HAVING count(*) > 1
ORDER BY viagens DESC, volume_total_m3 DESC;

-- Consulta 15. Quanto o depósito recebeu por forma de pagamento em cada ano, e qual a participação de cada forma no ano?
SELECT extract(year FROM data_pagamento)::int AS ano,
       forma_pagamento,
       count(*) AS pagamentos,
       sum(valor_pago) AS total_recebido,
       round(100 * sum(valor_pago) / sum(sum(valor_pago)) OVER (PARTITION BY extract(year FROM data_pagamento)), 1) AS pct_no_ano
FROM pagamento
GROUP BY extract(year FROM data_pagamento), forma_pagamento
ORDER BY ano, total_recebido DESC;

-- Consulta 16. Quais clientes já pagaram alguma parcela com mais de 30 dias de atraso?
SELECT c.id_cliente, c.nome, c.tipo_pessoa
FROM cliente c
WHERE EXISTS (
    SELECT 1
    FROM pedido p
    JOIN parcela pa ON pa.id_pedido = p.id_pedido
    JOIN pagamento pg ON pg.id_parcela = pa.id_parcela
    WHERE p.id_cliente = c.id_cliente
      AND pg.data_pagamento - pa.data_vencimento > 30
)
ORDER BY c.nome;

-- Consulta 17. Qual pedreira oferece o menor custo médio para cada tipo de brita?
WITH custo_fornecedor AS (
    SELECT pr.nome AS produto,
           f.nome AS fornecedor,
           count(*) AS compras,
           round(sum(ic.quantidade_m3 * ic.custo_m3) / sum(ic.quantidade_m3), 2) AS custo_medio_m3
    FROM item_compra ic
    JOIN compra co ON co.id_compra = ic.id_compra
    JOIN fornecedor f ON f.id_fornecedor = co.id_fornecedor
    JOIN produto pr ON pr.id_produto = ic.id_produto
    GROUP BY pr.nome, f.nome
), ranking AS (
    SELECT custo_fornecedor.*,
           RANK() OVER (PARTITION BY produto ORDER BY custo_medio_m3) AS posicao
    FROM custo_fornecedor
)
SELECT produto, fornecedor, compras, custo_medio_m3
FROM ranking
WHERE posicao = 1
ORDER BY produto;

-- Consulta 18. Qual o faturamento total de cada mês e a média móvel dos últimos três meses?
WITH mensal AS (
    SELECT date_trunc('month', data_pedido)::date AS mes,
           sum(valor_total) AS faturamento
    FROM vw_pedido_resumo
    WHERE status <> 'CANCELADO'
    GROUP BY date_trunc('month', data_pedido)
)
SELECT to_char(mes, 'YYYY-MM') AS mes,
       faturamento,
       round(avg(faturamento) OVER (ORDER BY mes ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2) AS media_movel_3_meses
FROM mensal
ORDER BY mes;
