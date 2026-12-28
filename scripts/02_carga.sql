SET search_path TO deposito;

CREATE FUNCTION pg_temp.r(semente TEXT) RETURNS DOUBLE PRECISION
LANGUAGE sql IMMUTABLE AS
$$ SELECT ('x' || substr(md5(semente), 1, 8))::bit(32)::bigint / 4294967296.0 $$;

INSERT INTO unidade_medida (id_unidade, nome) VALUES
    (1, 'lata'),
    (2, 'carrinho de mão'),
    (3, 'metro cúbico'),
    (4, 'tonelada');

INSERT INTO produto (id_produto, nome, categoria, descricao) VALUES
    (1, 'Areia fina',   'AREIA', 'Areia lavada fina, extraída pela draga, para reboco e acabamento'),
    (2, 'Areia média',  'AREIA', 'Areia lavada média, extraída pela draga, para assentamento e concreto'),
    (3, 'Areia grossa', 'AREIA', 'Areia lavada grossa, extraída pela draga, para concreto e contrapiso'),
    (4, 'Brita 0',      'BRITA', 'Pedrisco comprado da pedreira, para concreto fino e pré-moldados'),
    (5, 'Brita 1',      'BRITA', 'Brita comprada da pedreira, para concreto estrutural'),
    (6, 'Pó de brita',  'BRITA', 'Pó de pedra comprado da pedreira, para base e assentamento de piso');

INSERT INTO produto_unidade (id_produto, id_unidade, preco_venda, fator_m3) VALUES
    (1, 1,   4.50, 0.0180), (1, 2,  11.00, 0.0600), (1, 3, 115.00, 1.0000), (1, 4,  81.00, 0.6900),
    (2, 1,   5.00, 0.0180), (2, 2,  12.00, 0.0600), (2, 3, 125.00, 1.0000), (2, 4,  85.00, 0.6670),
    (3, 1,   5.50, 0.0180), (3, 2,  13.00, 0.0600), (3, 3, 135.00, 1.0000), (3, 4,  89.00, 0.6450),
    (4, 1,   6.50, 0.0180), (4, 2,  16.00, 0.0600), (4, 3, 165.00, 1.0000), (4, 4, 116.00, 0.6900),
    (5, 1,   6.00, 0.0180), (5, 2,  15.00, 0.0600), (5, 3, 155.00, 1.0000), (5, 4, 113.00, 0.7140),
    (6, 1,   4.50, 0.0180), (6, 2,  10.50, 0.0600), (6, 3, 110.00, 1.0000), (6, 4,  70.00, 0.6250);

INSERT INTO fornecedor (id_fornecedor, nome, cnpj, telefone, cidade) VALUES
    (1, 'Pedreira Vale do Meia Ponte Ltda', '31245678000110', '6232415500', 'Goiânia'),
    (2, 'Mineradora Serra do Cristal Ltda', '28734561000195', '6235887100', 'Aparecida de Goiânia'),
    (3, 'Pedreira Santa Rita S.A.',         '40987123000162', '6235051200', 'Trindade');

INSERT INTO motorista (id_motorista, nome, cpf, cnh, telefone) VALUES
    (1, 'José Aparecido Ferreira', '10234567801', '04512398761', '62991234501'),
    (2, 'Valdir Gonçalves Rocha',  '10234567802', '04512398762', '62991234502'),
    (3, 'Edson Pereira Lima',      '10234567803', '04512398763', '62991234503'),
    (4, 'Reinaldo Souza Barbosa',  '10234567804', '04512398764', '62991234504');

INSERT INTO caminhao (id_caminhao, id_motorista, placa, modelo, capacidade_m3, ano_fabricacao) VALUES
    (1, 1, 'PQA1B23', 'Caçamba LS',          25, 2015),
    (2, 2, 'PQB4C56', 'Caçamba LS',          25, 2018),
    (3, 3, 'RBC7D89', 'Bicaçamba',           50, 2020),
    (4, 4, 'SDE2F34', 'Rodocaçamba 9 eixos', 50, 2022);

INSERT INTO licenca (id_licenca, numero_licenca, orgao_emissor, data_emissao, data_validade, limite_anual_m3, status) VALUES
    (1, 'LO-0412/2021', 'SEMAD-GO', '2021-01-10', '2025-01-09', 85000, 'ATIVA'),
    (2, 'LO-0057/2025', 'SEMAD-GO', '2025-01-10', '2029-01-09', 85000, 'ATIVA'),
    (3, 'LO-1288/2024', 'SEMAD-GO', '2024-06-01', '2028-05-31', 20000, 'SUSPENSA');

INSERT INTO cliente (id_cliente, nome, tipo_pessoa, cpf_cnpj, telefone, email, data_cadastro, aceita_cheque)
WITH listas AS (
    SELECT
        ARRAY['Ana','Maria','Juliana','Fernanda','Patrícia','Aline','Camila','Luciana','Sandra','Adriana',
              'Márcia','Cláudia','Renata','Daniela','Simone','Vanessa','Raquel','Débora','Lívia','Beatriz',
              'José','João','Carlos','Paulo','Marcos','Antônio','Luiz','Pedro','Rafael','Lucas',
              'Rodrigo','Fábio','Marcelo','Eduardo','Gustavo','Ricardo','Sérgio','Wellington','Divino','Leandro'] AS nomes,
        ARRAY['Silva','Santos','Oliveira','Souza','Rodrigues','Ferreira','Alves','Pereira','Lima','Gomes',
              'Costa','Ribeiro','Martins','Carvalho','Almeida','Lopes','Soares','Fernandes','Vieira','Barbosa',
              'Rocha','Dias','Nascimento','Andrade','Moreira','Nunes','Marques','Machado','Mendes','Freitas',
              'Cardoso','Ramos','Gonçalves','Santana','Teixeira','Araújo','Borges','Batista','Rezende','Caldas'] AS sobrenomes,
        ARRAY['Construtora','Engenharia','Incorporadora','Construções','Empreiteira','Obras'] AS prefixos,
        ARRAY['Horizonte','Cerrado','Araguaia','Planalto','Ipê','Buriti','Aliança','Pioneira','Real','Vitória',
              'Progresso','Atlântico','Serra Azul','Vale Verde','Monte Alto','Bandeirantes','Capital','Central','Goiás','Meia Ponte',
              'Primavera','Sol Nascente','Nova Era','Estrela','União','Pequi','Jatobá','Aroeira','Anhanguera','Tocantins'] AS palavras,
        ARRAY['Ltda','Ltda','S.A.','ME'] AS sufixos
), base AS (
    SELECT g AS id,
           CASE WHEN g % 5 = 0 THEN 'PJ' ELSE 'PF' END AS tipo,
           l.*,
           1 + floor(pg_temp.r('cn' || g) * 40)::int AS i_nome,
           1 + floor(pg_temp.r('cs1' || g) * 40)::int AS i_sob1,
           1 + floor(pg_temp.r('cs2' || g) * 40)::int AS i_sob2,
           1 + floor(pg_temp.r('cp' || g) * 6)::int AS i_pre,
           1 + floor(pg_temp.r('cw' || g) * 30)::int AS i_pal,
           1 + floor(pg_temp.r('cx' || g) * 4)::int AS i_suf
    FROM generate_series(1, 3000) AS g
    CROSS JOIN listas l
)
SELECT id,
       CASE WHEN tipo = 'PF' THEN nomes[i_nome] || ' ' || sobrenomes[i_sob1] || ' ' || sobrenomes[i_sob2]
            ELSE prefixos[i_pre] || ' ' || palavras[i_pal] || ' ' || sufixos[i_suf] END,
       tipo,
       CASE WHEN tipo = 'PF' THEN (10000000000 + id * 2971)::text
            ELSE (10000000000000 + id * 7919)::text END,
       '629' || lpad(floor(pg_temp.r('ct' || id) * 100000000)::bigint::text, 8, '0'),
       CASE WHEN pg_temp.r('ce' || id) < 0.10 THEN NULL
            WHEN tipo = 'PF' THEN translate(lower(nomes[i_nome] || '.' || sobrenomes[i_sob1]),
                                            'áàâãéêíóôõúüç ', 'aaaaeeiooouuc') || id || '@email.com'
            ELSE 'compras' || id || '@' || translate(lower(palavras[i_pal]), 'áàâãéêíóôõúüç ', 'aaaaeeiooouuc') || '.com.br' END,
       date '2023-01-02' + floor(power(pg_temp.r('cd' || id), 1.3) * (date '2026-10-15' - date '2023-01-02'))::int,
       CASE WHEN tipo = 'PJ' THEN pg_temp.r('cq' || id) < 0.45 ELSE pg_temp.r('cq' || id) < 0.06 END
FROM base;

CREATE TEMP TABLE tmp_obra AS
SELECT row_number() OVER (ORDER BY c.id_cliente, s.seq)::int AS id_obra,
       c.id_cliente, c.tipo_pessoa, s.seq
FROM cliente c
CROSS JOIN LATERAL generate_series(1,
    CASE WHEN c.tipo_pessoa = 'PJ' THEN 2 + floor(pg_temp.r('no' || c.id_cliente) * 5)::int
         WHEN pg_temp.r('no' || c.id_cliente) < 0.80 THEN 1
         ELSE 0 END) AS s(seq);

INSERT INTO obra (id_obra, id_cliente, nome_obra, logradouro, numero, complemento, bairro, cidade, uf, cep)
WITH listas AS (
    SELECT
        ARRAY['Setor Bueno','Setor Marista','Jardim Goiás','Setor Oeste','Jardim América','Parque Amazônia',
              'Setor Pedro Ludovico','Vila Nova','Jardim Atlântico','Setor Faiçalville','Residencial Eldorado',
              'Jardim Novo Mundo','Setor Sudoeste','Setor Jaó','Vila Brasília','Cidade Vera Cruz','Jardim Luz',
              'Setor Garavelo','Centro','Jardim das Oliveiras','Setor Maysa','Vila Pai Eterno'] AS bairros,
        ARRAY['Goiânia','Goiânia','Goiânia','Goiânia','Goiânia','Goiânia','Goiânia','Goiânia','Goiânia','Goiânia',
              'Goiânia','Goiânia','Goiânia','Goiânia','Aparecida de Goiânia','Aparecida de Goiânia',
              'Aparecida de Goiânia','Aparecida de Goiânia','Senador Canedo','Senador Canedo','Trindade','Trindade'] AS cidades,
        ARRAY['74210','74150','74805','74120','74255','74835','74820','74645','74343','74350','74367',
              '74705','74303','74674','74905','74936','74915','74930','75250','75264','75380','75390'] AS ceps,
        ARRAY['Residencial','Edifício','Condomínio','Galpão','Loteamento','Comercial'] AS tipos_pj,
        ARRAY['Construção da casa','Reforma da casa','Ampliação','Muro e calçada','Sobrado','Área de lazer'] AS tipos_pf,
        ARRAY['Horizonte','Cerrado','Araguaia','Ipê Amarelo','Buriti','Aurora','Primavera','Jardins','Bela Vista','Parque',
              'Nova Esperança','Flamboyant','Sol','Lago Azul','Portal','Vista Alegre'] AS nomes_obra,
        ARRAY['T','C','R','S','J','B','RB','VN'] AS letras
)
SELECT o.id_obra,
       o.id_cliente,
       CASE WHEN o.tipo_pessoa = 'PJ'
            THEN tipos_pj[1 + floor(pg_temp.r('ot' || o.id_obra) * 6)::int] || ' ' || nomes_obra[1 + floor(pg_temp.r('on' || o.id_obra) * 16)::int]
            ELSE tipos_pf[1 + floor(pg_temp.r('ot' || o.id_obra) * 6)::int] END,
       CASE WHEN pg_temp.r('oa' || o.id_obra) < 0.2 THEN 'Avenida ' ELSE 'Rua ' END
           || letras[1 + floor(pg_temp.r('ol' || o.id_obra) * 8)::int] || '-' || (1 + floor(pg_temp.r('om' || o.id_obra) * 90)::int),
       CASE WHEN pg_temp.r('os' || o.id_obra) < 0.35 THEN 'S/N'
            ELSE (1 + floor(pg_temp.r('ox' || o.id_obra) * 1500)::int)::text END,
       CASE WHEN pg_temp.r('oc' || o.id_obra) < 0.6
            THEN 'Qd. ' || (1 + floor(pg_temp.r('oq' || o.id_obra) * 120)::int) || ' Lt. ' || (1 + floor(pg_temp.r('or' || o.id_obra) * 40)::int)
            ELSE NULL END,
       bairros[b.i], cidades[b.i], 'GO',
       ceps[b.i] || lpad(floor(pg_temp.r('oz' || o.id_obra) * 1000)::int::text, 3, '0')
FROM tmp_obra o
CROSS JOIN listas
CROSS JOIN LATERAL (SELECT 1 + floor(pg_temp.r('ob' || o.id_obra) * 22)::int AS i) b;

CREATE TEMP TABLE tmp_ped0 AS
WITH qtd AS (
    SELECT c.id_cliente, c.tipo_pessoa,
           greatest(c.data_cadastro, date '2024-11-01') AS ini,
           (SELECT count(*) FROM tmp_obra o WHERE o.id_cliente = c.id_cliente)::int AS n_obras,
           CASE WHEN c.tipo_pessoa = 'PJ'
                THEN greatest(1, round((0.25 + pg_temp.r('np' || c.id_cliente) * 0.6)
                                       * (date '2026-11-20' - greatest(c.data_cadastro, date '2024-11-01')) / 30.4))::int
                WHEN pg_temp.r('nz' || c.id_cliente) < 0.04 THEN 0
                WHEN date '2026-11-20' - greatest(c.data_cadastro, date '2024-11-01') < 180
                THEN 1 + floor(power(pg_temp.r('np' || c.id_cliente), 2) * 2)::int
                ELSE 1 + floor(power(pg_temp.r('np' || c.id_cliente), 2) * 4)::int END AS n_ped
    FROM cliente c
), dia AS (
    SELECT q.id_cliente, q.tipo_pessoa, q.n_obras, q.ini, k,
           q.id_cliente || '-' || k AS sem,
           q.ini + floor(pg_temp.r('pd' || q.id_cliente || '-' || k) * (date '2026-11-20' - q.ini + 1))::int AS d
    FROM qtd q
    CROSS JOIN LATERAL generate_series(1, q.n_ped) AS k
)
SELECT id_cliente, tipo_pessoa, n_obras, k, sem,
       (CASE WHEN extract(dow FROM d) = 0 THEN CASE WHEN d - 1 >= ini THEN d - 1 ELSE d + 1 END ELSE d END)::timestamp
         + make_interval(hours => 7 + floor(pg_temp.r('ph' || sem) * 10)::int,
                         mins => floor(pg_temp.r('pm' || sem) * 60)::int) AS data_pedido,
       CASE WHEN n_obras = 0 THEN FALSE
            WHEN tipo_pessoa = 'PJ' THEN pg_temp.r('pe' || sem) < 0.93
            ELSE pg_temp.r('pe' || sem) < 0.55 END AS tem_entrega
FROM dia;

CREATE TEMP TABLE tmp_ped AS
SELECT row_number() OVER (ORDER BY p.data_pedido, p.id_cliente, p.k)::int AS id_pedido,
       p.*,
       o.id_obra,
       CASE WHEN pg_temp.r('px' || p.sem) < 0.035 THEN 'CANCELADO'
            WHEN p.tem_entrega AND p.data_pedido >= timestamp '2026-11-16' THEN 'ABERTO'
            ELSE 'ENTREGUE' END AS status,
       CASE WHEN p.data_pedido < date '2025-05-01' THEN 0.90
            WHEN p.data_pedido < date '2025-11-01' THEN 0.94
            WHEN p.data_pedido < date '2026-05-01' THEN 0.97
            ELSE 1.00 END AS fator_preco
FROM tmp_ped0 p
LEFT JOIN tmp_obra o
       ON p.tem_entrega
      AND o.id_cliente = p.id_cliente
      AND o.seq = 1 + floor(pg_temp.r('po' || p.sem) * p.n_obras)::int;

INSERT INTO pedido (id_pedido, id_cliente, id_obra, data_pedido, status)
SELECT id_pedido, id_cliente, id_obra, data_pedido, status
FROM tmp_ped
ORDER BY id_pedido;

CREATE TEMP TABLE tmp_item AS
WITH itens AS (
    SELECT p.id_pedido, p.id_cliente, p.tipo_pessoa, p.tem_entrega, p.fator_preco, j,
           p.id_pedido || '-' || j AS sem,
           CASE WHEN x < 0.33 THEN 2 WHEN x < 0.48 THEN 1 WHEN x < 0.60 THEN 3
                WHEN x < 0.78 THEN 5 WHEN x < 0.90 THEN 4 ELSE 6 END AS p1,
           1 + floor(pg_temp.r('io2' || p.id_pedido) * 5)::int AS o2
    FROM tmp_ped p
    CROSS JOIN LATERAL (SELECT pg_temp.r('ip' || p.id_pedido) AS x) sx
    CROSS JOIN LATERAL generate_series(1,
        CASE WHEN p.tipo_pessoa = 'PJ'
             THEN 1 + (pg_temp.r('ni1' || p.id_pedido) < 0.45)::int + (pg_temp.r('ni2' || p.id_pedido) < 0.15)::int
             ELSE 1 + (pg_temp.r('ni1' || p.id_pedido) < 0.25)::int END) AS j
), produtos AS (
    SELECT i.*,
           ((i.p1 - 1 + CASE j WHEN 1 THEN 0
                               WHEN 2 THEN o2
                               ELSE 1 + ((o2 - 1 + 1 + floor(pg_temp.r('io3' || i.id_pedido) * 4)::int) % 5) END) % 6) + 1 AS p0
    FROM itens i
), ajustados AS (
    SELECT p.*,
           CASE WHEN p0 = 6 AND pg_temp.r('sempo' || p.id_cliente) < 0.55 THEN 2
                WHEN p0 = 4 AND pg_temp.r('semb0' || p.id_cliente) < 0.30 THEN 5
                ELSE p0 END AS id_produto,
           pg_temp.r('iu' || p.sem) AS ru,
           pg_temp.r('iq' || p.sem) AS rq
    FROM produtos p
), com_unidade AS (
    SELECT a.*,
           CASE WHEN a.tem_entrega THEN CASE WHEN ru < 0.85 THEN 3 ELSE 4 END
                WHEN a.tipo_pessoa = 'PF' THEN CASE WHEN ru < 0.30 THEN 1 WHEN ru < 0.60 THEN 2 ELSE 3 END
                ELSE CASE WHEN ru < 0.80 THEN 3 ELSE 4 END END AS id_unidade
    FROM ajustados a
), dedup AS (
    SELECT DISTINCT ON (id_pedido, id_produto) *
    FROM com_unidade
    ORDER BY id_pedido, id_produto, j
)
SELECT d.id_pedido, d.id_produto, d.id_unidade,
       q.quantidade,
       round(pu.preco_venda * d.fator_preco
             * CASE WHEN d.tipo_pessoa = 'PJ' AND d.id_unidade = 3 AND q.quantidade >= 30 THEN 0.95 ELSE 1 END, 2) AS preco_unitario,
       pu.fator_m3
FROM dedup d
CROSS JOIN LATERAL (
    SELECT CASE
        WHEN d.id_unidade = 1 THEN 10 + floor(d.rq * 111)
        WHEN d.id_unidade = 2 THEN 5 + floor(d.rq * 46)
        WHEN d.id_unidade = 3 AND d.tipo_pessoa = 'PF' AND d.tem_entrega THEN round((2 + power(d.rq, 1.5) * 13) * 2) / 2
        WHEN d.id_unidade = 3 AND d.tipo_pessoa = 'PF' THEN 1 + floor(d.rq * 4)
        WHEN d.id_unidade = 3 AND d.tem_entrega AND pg_temp.r('big' || d.sem) < 0.05 THEN round((50 + d.rq * 70) * 2) / 2
        WHEN d.id_unidade = 3 AND d.tem_entrega THEN round((4 + power(d.rq, 2) * 40) * 2) / 2
        WHEN d.id_unidade = 3 THEN 2 + floor(d.rq * 9)
        WHEN d.tipo_pessoa = 'PF' THEN 3 + floor(d.rq * 18)
        ELSE round((10 + power(d.rq, 1.5) * 90) * 2) / 2
    END::numeric(10,2) AS quantidade
) q
JOIN produto_unidade pu ON pu.id_produto = d.id_produto AND pu.id_unidade = d.id_unidade;

INSERT INTO item_pedido (id_pedido, id_produto, id_unidade, quantidade, preco_unitario)
SELECT id_pedido, id_produto, id_unidade, quantidade, preco_unitario
FROM tmp_item
ORDER BY id_pedido, id_produto;

CREATE TEMP TABLE tmp_totais AS
SELECT p.id_pedido, p.id_cliente, p.tipo_pessoa, p.data_pedido, p.status, p.tem_entrega,
       sum(i.quantidade * i.preco_unitario) AS valor_total,
       sum(i.quantidade * i.fator_m3) AS volume_m3
FROM tmp_ped p
JOIN tmp_item i ON i.id_pedido = p.id_pedido
GROUP BY p.id_pedido, p.id_cliente, p.tipo_pessoa, p.data_pedido, p.status, p.tem_entrega;

INSERT INTO entrega (id_pedido, id_caminhao, data_entrega, volume_transportado_m3)
WITH escolha AS (
    SELECT t.*,
           CASE WHEN t.volume_m3 > 25 THEN 50
                WHEN pg_temp.r('ec' || t.id_pedido) < 0.10 THEN 50
                ELSE 25 END AS capacidade,
           pg_temp.r('ek' || t.id_pedido) AS rk
    FROM tmp_totais t
    WHERE t.tem_entrega AND t.status = 'ENTREGUE'
), viagens AS (
    SELECT e.*, ceil(e.volume_m3 / e.capacidade)::int AS n_viagens
    FROM escolha e
)
SELECT v.id_pedido,
       CASE WHEN v.capacidade = 25 THEN 1 + (v.rk < 0.5)::int
            ELSE 3 + ((s.n + (v.rk < 0.5)::int) % 2) END,
       v.data_pedido
         + make_interval(mins => floor((2 + power(pg_temp.r('el' || v.id_pedido), 2)
                                        * CASE WHEN v.tipo_pessoa = 'PJ' THEN 70 ELSE 46 END) * 60)::int)
         + (s.n - 1) * interval '2 hours 40 minutes',
       CASE WHEN s.n < v.n_viagens THEN round(v.volume_m3 / v.n_viagens, 2)
            ELSE v.volume_m3 - (v.n_viagens - 1) * round(v.volume_m3 / v.n_viagens, 2) END
FROM viagens v
CROSS JOIN LATERAL generate_series(1, v.n_viagens) AS s(n)
ORDER BY 3, 1;

CREATE TEMP TABLE tmp_parcela AS
WITH plano AS (
    SELECT t.*,
           CASE WHEN t.tipo_pessoa = 'PF' AND pg_temp.r('na' || t.id_pedido) < 0.60 THEN 1
                WHEN t.tipo_pessoa = 'PF' THEN 2 + floor(power(pg_temp.r('nn' || t.id_pedido), 2) * 11)::int
                WHEN pg_temp.r('na' || t.id_pedido) < 0.30 THEN 1
                ELSE 2 + floor(power(pg_temp.r('nn' || t.id_pedido), 1.5) * 11)::int END AS n_parc
    FROM tmp_totais t
), com_juros AS (
    SELECT p.*,
           round(p.valor_total * CASE WHEN p.n_parc = 1 THEN 1 ELSE 1 + 0.0149 * p.n_parc END, 2) AS total_final
    FROM plano p
)
SELECT row_number() OVER (ORDER BY c.data_pedido, c.id_pedido, k)::int AS id_parcela,
       c.id_pedido, c.id_cliente, c.status, c.n_parc, k AS numero_parcela,
       CASE WHEN k < c.n_parc THEN round(c.total_final / c.n_parc, 2)
            ELSE c.total_final - (c.n_parc - 1) * round(c.total_final / c.n_parc, 2) END AS valor,
       CASE WHEN c.n_parc = 1 THEN c.data_pedido::date ELSE c.data_pedido::date + 30 * k END AS data_vencimento
FROM com_juros c
CROSS JOIN LATERAL generate_series(1, c.n_parc) AS k;

INSERT INTO parcela (id_parcela, id_pedido, numero_parcela, valor, data_vencimento)
SELECT id_parcela, id_pedido, numero_parcela, valor, data_vencimento
FROM tmp_parcela
ORDER BY id_parcela;

INSERT INTO pagamento (id_parcela, data_pagamento, valor_pago, forma_pagamento)
WITH situacao AS (
    SELECT p.*, c.tipo_pessoa, c.aceita_cheque,
           pg_temp.r('inad' || c.id_cliente) < CASE WHEN c.tipo_pessoa = 'PJ' THEN 0.08 ELSE 0.03 END AS inadimplente,
           pg_temp.r('gp' || p.id_parcela) AS rp,
           pg_temp.r('gd' || p.id_parcela) AS rd,
           pg_temp.r('gf' || p.id_parcela) AS rf
    FROM tmp_parcela p
    JOIN cliente c ON c.id_cliente = p.id_cliente
    WHERE p.status <> 'CANCELADO'
      AND p.data_vencimento <= date '2026-11-20'
), decisao AS (
    SELECT s.*,
           CASE WHEN s.n_parc = 1 THEN 'TOTAL'
                WHEN s.inadimplente AND s.data_vencimento >= date '2026-03-01' AND s.rp < 0.50 THEN 'NADA'
                WHEN s.inadimplente AND s.data_vencimento >= date '2026-03-01' AND s.rp < 0.75 THEN 'PARCIAL'
                WHEN s.rp < 0.06 THEN 'DIVIDIDO'
                ELSE 'TOTAL' END AS tipo,
           s.data_vencimento + CASE WHEN s.n_parc = 1 THEN 0
                                    WHEN s.rd < 0.75 THEN -floor(s.rd / 0.75 * 5)::int
                                    WHEN s.rd < 0.93 THEN 1 + floor((s.rd - 0.75) / 0.18 * 10)::int
                                    ELSE 11 + floor((s.rd - 0.93) / 0.07 * 50)::int END AS data_pag,
           CASE WHEN s.n_parc = 1 THEN
                     CASE WHEN s.rf < 0.45 THEN 'PIX' WHEN s.rf < 0.75 THEN 'CARTAO'
                          WHEN s.rf < 0.95 OR NOT s.aceita_cheque THEN 'DINHEIRO' ELSE 'CHEQUE' END
                ELSE CASE WHEN s.rf < 0.50 THEN 'PIX' WHEN s.rf < 0.70 THEN 'CARTAO'
                          WHEN s.rf < 0.85 OR NOT s.aceita_cheque THEN 'DINHEIRO' ELSE 'CHEQUE' END
           END AS forma
    FROM situacao s
), linhas AS (
    SELECT id_parcela, data_pag AS data_pagamento, valor AS valor_pago, forma
    FROM decisao WHERE tipo = 'TOTAL'
    UNION ALL
    SELECT id_parcela, data_pag, round(valor * 0.4, 2), forma
    FROM decisao WHERE tipo = 'PARCIAL'
    UNION ALL
    SELECT id_parcela, data_pag, round(valor * 0.5, 2), forma
    FROM decisao WHERE tipo = 'DIVIDIDO'
    UNION ALL
    SELECT id_parcela, data_pag + 1 + floor(pg_temp.r('g2' || id_parcela) * 12)::int,
           valor - round(valor * 0.5, 2), CASE WHEN forma = 'PIX' THEN 'DINHEIRO' ELSE 'PIX' END
    FROM decisao WHERE tipo = 'DIVIDIDO'
)
SELECT id_parcela, data_pagamento, valor_pago, forma
FROM linhas
WHERE data_pagamento <= date '2026-11-20'
ORDER BY data_pagamento, id_parcela;

CREATE TEMP TABLE tmp_vendas_mes AS
SELECT date_trunc('month', p.data_pedido)::date AS mes, i.id_produto,
       sum(i.quantidade * i.fator_m3) AS vendido_m3
FROM tmp_ped p
JOIN tmp_item i ON i.id_pedido = p.id_pedido
WHERE p.status <> 'CANCELADO'
GROUP BY 1, 2;

CREATE TEMP TABLE tmp_necessidade AS
SELECT m.mes::date AS mes, pr.id_produto,
       round(coalesce(v.vendido_m3, 0) * (ARRAY[1.060, 1.000, 1.080, 1.050, 0.988, 1.100])[pr.id_produto] + 15, 2) AS necessario,
       least((m.mes + interval '1 month - 1 day')::date, date '2026-11-20') AS fim
FROM generate_series(date '2024-11-01', date '2026-11-01', interval '1 month') AS m(mes)
CROSS JOIN produto pr
LEFT JOIN tmp_vendas_mes v ON v.mes = m.mes AND v.id_produto = pr.id_produto;

CREATE TEMP TABLE tmp_carga AS
WITH cargas AS (
    SELECT n.*, ceil(n.necessario / 45)::int AS n_cargas
    FROM tmp_necessidade n
    WHERE n.id_produto IN (4, 5, 6)
)
SELECT c.mes, c.id_produto, s.j,
       c.mes + floor((s.j - 0.5) / c.n_cargas * (c.fim - c.mes + 1))::int AS data_compra,
       CASE WHEN pg_temp.r('cf' || c.mes || c.id_produto || s.j) < 0.45 THEN 1
            WHEN pg_temp.r('cf' || c.mes || c.id_produto || s.j) < 0.80 THEN 2
            ELSE 3 END AS id_fornecedor,
       round(c.necessario / c.n_cargas, 2) AS quantidade_m3,
       pg_temp.r('cv' || c.mes || c.id_produto || s.j) AS rv,
       pg_temp.r('cm' || c.mes || c.id_produto || s.j) AS rm
FROM cargas c
CROSS JOIN LATERAL generate_series(1, c.n_cargas) AS s(j);

CREATE TEMP TABLE tmp_compra AS
SELECT row_number() OVER (ORDER BY data_compra, id_produto, j)::int AS id_compra, t.*
FROM tmp_carga t;

INSERT INTO compra (id_compra, id_fornecedor, data_compra)
SELECT id_compra, id_fornecedor, data_compra
FROM tmp_compra
ORDER BY id_compra;

INSERT INTO item_compra (id_compra, id_produto, quantidade_m3, custo_m3)
WITH itens AS (
    SELECT id_compra, id_fornecedor, data_compra, id_produto, quantidade_m3, rv
    FROM tmp_compra
    UNION ALL
    SELECT id_compra, id_fornecedor, data_compra,
           CASE id_produto WHEN 4 THEN 5 WHEN 5 THEN 6 ELSE 4 END,
           5 + floor(rm * 100) / 10,
           pg_temp.r('cv2' || id_compra)
    FROM tmp_compra
    WHERE rm < 0.12
)
SELECT i.id_compra, i.id_produto, i.quantidade_m3,
       round((ARRAY[0, 0, 0, 105.00, 98.00, 68.00])[i.id_produto]
             * CASE WHEN i.data_compra < date '2025-05-01' THEN 0.91
                    WHEN i.data_compra < date '2025-11-01' THEN 0.95
                    WHEN i.data_compra < date '2026-05-01' THEN 0.98
                    ELSE 1.00 END
             * (ARRAY[1.00, 0.96, 1.05])[i.id_fornecedor]
             * (0.98 + i.rv * 0.04)::numeric, 2)
FROM itens i
ORDER BY 1, 2;

INSERT INTO extracao (id_licenca, id_produto, data_extracao, volume_extraido_m3)
WITH dias AS (
    SELECT n.mes, n.id_produto, n.necessario, d::date AS dia,
           (0.7 + 0.6 * pg_temp.r('xd' || d::date || n.id_produto))::numeric AS peso
    FROM tmp_necessidade n
    CROSS JOIN LATERAL generate_series(n.mes, n.fim, interval '1 day') AS d
    WHERE n.id_produto IN (1, 2, 3)
      AND extract(dow FROM d) <> 0
)
SELECT CASE WHEN dia < date '2025-01-10' THEN 1 ELSE 2 END,
       id_produto, dia,
       round(necessario * peso / sum(peso) OVER (PARTITION BY mes, id_produto), 2)
FROM dias
ORDER BY dia, id_produto;

INSERT INTO estoque (id_produto, quantidade_m3, data_atualizacao)
SELECT pr.id_produto,
       coalesce((SELECT sum(quantidade_m3) FROM item_compra ic WHERE ic.id_produto = pr.id_produto), 0)
     + coalesce((SELECT sum(volume_extraido_m3) FROM extracao e WHERE e.id_produto = pr.id_produto), 0)
     - coalesce((SELECT sum(ip.quantidade * pu.fator_m3)
                 FROM item_pedido ip
                 JOIN pedido p ON p.id_pedido = ip.id_pedido
                 JOIN produto_unidade pu ON pu.id_produto = ip.id_produto AND pu.id_unidade = ip.id_unidade
                 WHERE ip.id_produto = pr.id_produto AND p.status <> 'CANCELADO'), 0),
       timestamp '2026-11-20 18:00'
FROM produto pr
ORDER BY pr.id_produto;

SELECT setval(pg_get_serial_sequence('cliente', 'id_cliente'), (SELECT max(id_cliente) FROM cliente));
SELECT setval(pg_get_serial_sequence('obra', 'id_obra'), (SELECT max(id_obra) FROM obra));
SELECT setval(pg_get_serial_sequence('produto', 'id_produto'), (SELECT max(id_produto) FROM produto));
SELECT setval(pg_get_serial_sequence('unidade_medida', 'id_unidade'), (SELECT max(id_unidade) FROM unidade_medida));
SELECT setval(pg_get_serial_sequence('pedido', 'id_pedido'), (SELECT max(id_pedido) FROM pedido));
SELECT setval(pg_get_serial_sequence('fornecedor', 'id_fornecedor'), (SELECT max(id_fornecedor) FROM fornecedor));
SELECT setval(pg_get_serial_sequence('compra', 'id_compra'), (SELECT max(id_compra) FROM compra));
SELECT setval(pg_get_serial_sequence('parcela', 'id_parcela'), (SELECT max(id_parcela) FROM parcela));
SELECT setval(pg_get_serial_sequence('pagamento', 'id_pagamento'), (SELECT max(id_pagamento) FROM pagamento));
SELECT setval(pg_get_serial_sequence('estoque', 'id_estoque'), (SELECT max(id_estoque) FROM estoque));
SELECT setval(pg_get_serial_sequence('motorista', 'id_motorista'), (SELECT max(id_motorista) FROM motorista));
SELECT setval(pg_get_serial_sequence('caminhao', 'id_caminhao'), (SELECT max(id_caminhao) FROM caminhao));
SELECT setval(pg_get_serial_sequence('entrega', 'id_entrega'), (SELECT max(id_entrega) FROM entrega));
SELECT setval(pg_get_serial_sequence('licenca', 'id_licenca'), (SELECT max(id_licenca) FROM licenca));
SELECT setval(pg_get_serial_sequence('extracao', 'id_extracao'), (SELECT max(id_extracao) FROM extracao));

ANALYZE;
