-- Query 7: classificazione del traffico in 6 categorie, con quota sul totale
SELECT
  CASE
    WHEN LOWER(user_agent) LIKE '%googlebot%'
      OR LOWER(user_agent) LIKE '%bingbot%'
      OR LOWER(user_agent) LIKE '%yandex%'
      OR LOWER(user_agent) LIKE '%applebot%'
      OR LOWER(user_agent) LIKE '%parsijoo%' THEN 'motore di ricerca'
    WHEN LOWER(user_agent) LIKE '%ahrefsbot%'
      OR LOWER(user_agent) LIKE '%mj12bot%'
      OR LOWER(user_agent) LIKE '%dotbot%' THEN 'strumento SEO'
    WHEN LOWER(user_agent) LIKE '%uptimerobot%' THEN 'monitoraggio'
    WHEN LOWER(user_agent) LIKE '%bot%'
      OR LOWER(user_agent) LIKE '%crawler%'
      OR LOWER(user_agent) LIKE '%spider%' THEN 'altro bot dichiarato'
    WHEN user_agent IN ('-', '')
      OR LOWER(user_agent) LIKE '%python%'
      OR LOWER(user_agent) LIKE '%curl%'
      OR LOWER(user_agent) LIKE '%wget%' THEN 'automatico non dichiarato'
    ELSE 'non classificato'
  END AS tipo_traffico,
  COUNT(*) AS richieste,
  ROUND(SAFE_DIVIDE(COUNT(*), SUM(COUNT(*)) OVER ()) * 100, 2) AS quota_pct
FROM `traffico-log.traffico_log.raw_log`
GROUP BY tipo_traffico
ORDER BY richieste DESC;