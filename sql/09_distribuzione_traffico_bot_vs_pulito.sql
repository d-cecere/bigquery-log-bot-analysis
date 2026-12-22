WITH metriche_ip AS (
  SELECT
    ip,
    COUNT(*) AS richieste,
    COUNT(DISTINCT user_agent) AS user_agent_diversi,
    COUNT(DISTINCT ora) AS ore_attive
  FROM `traffico-log.traffico_log.stg_log`
  GROUP BY ip
),

ip_sospetti AS (
  SELECT
    ip,
    (
      SAFE_DIVIDE(richieste, ore_attive) > 200
      OR (user_agent_diversi >= 5 AND richieste > 500)
      OR ore_attive >= 72
    ) AS bot_comportamentale
  FROM metriche_ip
)

SELECT
  (
    s.bot_dichiarato = TRUE
    OR s.tipo_traffico = 'automatico non dichiarato'
    OR i.bot_comportamentale = TRUE
  ) AS is_bot,
  COUNT(*) AS richieste,
  ROUND(SAFE_DIVIDE(COUNT(*), SUM(COUNT(*)) OVER ()) * 100, 2) AS quota_pct
FROM `traffico-log.traffico_log.stg_log` AS s
LEFT JOIN ip_sospetti AS i
  ON s.ip = i.ip
GROUP BY is_bot;