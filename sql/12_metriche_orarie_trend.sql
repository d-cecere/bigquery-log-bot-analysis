WITH orario_precedente AS (
  SELECT
    ip,
    user_agent,
    orario,
    ora,
    is_bot,
    LAG(orario) OVER (
      PARTITION BY ip, user_agent
      ORDER BY orario
    ) AS orario_prec
  FROM `traffico-log.traffico_log.stg_log_classificato`
),

con_nuova_sessione AS (
  SELECT
    ip,
    user_agent,
    orario,
    ora,
    is_bot,
    orario_prec,
    CASE
      WHEN orario_prec IS NULL
        OR TIMESTAMP_DIFF(orario, orario_prec, MINUTE) > 30
      THEN 1
      ELSE 0
    END AS nuova_sess
  FROM orario_precedente
),

con_id_sessione AS (
  SELECT
    ip,
    user_agent,
    orario,
    ora,
    is_bot,
    orario_prec,
    nuova_sess,
    SUM(nuova_sess) OVER (
      PARTITION BY ip, user_agent
      ORDER BY orario
    ) AS num_sessione_utente
  FROM con_nuova_sessione
),

sessioni_log AS (
  SELECT
    ip,
    user_agent,
    orario,
    ora,
    is_bot,
    orario_prec,
    nuova_sess,
    num_sessione_utente,
    CONCAT(
      ip,
      '|',
      CAST(num_sessione_utente AS STRING)
    ) AS id_sessione
  FROM con_id_sessione
),

limiti_log AS (
  SELECT
    MIN(ora) AS prima_ora,
    MAX(ora) AS ultima_ora
  FROM sessioni_log
),

metriche_orarie AS (
  SELECT
    s.ora,
    COUNT(DISTINCT s.id_sessione) AS sessioni_totali,
    COUNT(DISTINCT IF(s.is_bot = TRUE, s.id_sessione, NULL)) AS sessioni_bot,
    COUNT(DISTINCT IF(s.is_bot = FALSE, s.id_sessione, NULL)) AS sessioni_pulite
  FROM sessioni_log AS s
  CROSS JOIN limiti_log AS l
  -- Esclude la prima e l'ultima ora (potenzialmente incomplete)
  WHERE s.ora > l.prima_ora
    AND s.ora < l.ultima_ora
  GROUP BY s.ora
)

SELECT
  ora,
  sessioni_totali,
  sessioni_bot,
  sessioni_pulite,
  ROUND(
    SAFE_DIVIDE(sessioni_bot, sessioni_totali) * 100,
    2
  ) AS quota_bot_pct,

  -- Cumulati dall'inizio del periodo completo
  SUM(sessioni_totali) OVER (ORDER BY ora) AS cumulato_totali,
  SUM(sessioni_bot) OVER (ORDER BY ora) AS cumulato_bot,
  SUM(sessioni_pulite) OVER (ORDER BY ora) AS cumulato_pulite,

  -- Media mobile a 6 ore (ora corrente + 5 precedenti)
  ROUND(
    AVG(sessioni_totali) OVER (
      ORDER BY ora
      ROWS BETWEEN 5 PRECEDING AND CURRENT ROW
    ),
    1
  ) AS media_mobile_6h_totali,
  ROUND(
    AVG(sessioni_bot) OVER (
      ORDER BY ora
      ROWS BETWEEN 5 PRECEDING AND CURRENT ROW
    ),
    1
  ) AS media_mobile_6h_bot,
  ROUND(
    AVG(sessioni_pulite) OVER (
      ORDER BY ora
      ROWS BETWEEN 5 PRECEDING AND CURRENT ROW
    ),
    1
  ) AS media_mobile_6h_pulite
FROM metriche_orarie
ORDER BY ora;