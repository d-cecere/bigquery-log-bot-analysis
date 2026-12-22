SELECT
  CASE
    WHEN LOWER(user_agent) LIKE '%bot%'
      OR LOWER(user_agent) LIKE '%crawler%'
      OR LOWER(user_agent) LIKE '%spider%' THEN 'bot dichiarato'
    ELSE 'non dichiarato'
  END AS tipo_agente,
  COUNT(*) AS richieste,
  ROUND(SAFE_DIVIDE(COUNT(*), SUM(COUNT(*)) OVER ()) * 100, 2) AS quota_pct
FROM `traffico-log.traffico_log.raw_log`
GROUP BY tipo_agente
ORDER BY richieste DESC;