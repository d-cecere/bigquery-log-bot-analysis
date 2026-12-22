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
)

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
FROM con_id_sessione;