-- ============================================================
-- Progetto: analisi del traffico e dei bot su BigQuery
-- File 02: classificazione del traffico in base allo user agent
-- Tabella: `traffico-log.traffico_log.raw_log`
-- ============================================================


-- Query 4: bot dichiarato o no, con quota sul totale
-- Atteso: non dichiarato 9249123 (89.23%), bot dichiarato 1115954 (10.77%)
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


-- Query 5: i 15 user agent dichiarati come bot con più richieste
SELECT
  user_agent,
  COUNT(*) AS richieste
FROM `traffico-log.traffico_log.raw_log`
WHERE LOWER(user_agent) LIKE '%bot%'
   OR LOWER(user_agent) LIKE '%crawler%'
   OR LOWER(user_agent) LIKE '%spider%'
GROUP BY user_agent
ORDER BY richieste DESC
LIMIT 15;


-- Query 6: automatismi che non si dichiarano come bot
-- (user agent vuoto o '-', oppure python, curl, wget; esclusi i bot dichiarati)
SELECT
  user_agent,
  COUNT(*) AS richieste
FROM `traffico-log.traffico_log.raw_log`
WHERE LOWER(user_agent) NOT LIKE '%bot%'
  AND LOWER(user_agent) NOT LIKE '%crawler%'
  AND LOWER(user_agent) NOT LIKE '%spider%'
  AND (
    user_agent IN ('-', '')
    OR LOWER(user_agent) LIKE '%python%'
    OR LOWER(user_agent) LIKE '%curl%'
    OR LOWER(user_agent) LIKE '%wget%'
  )
GROUP BY user_agent
ORDER BY richieste DESC
LIMIT 15;


-- Query 7: classificazione del traffico in 6 categorie, con quota sul totale
-- L'ordine dei WHEN conta: il CASE si ferma al primo vero, quindi le
-- categorie specifiche vanno prima di quelle generiche.
-- Atteso: somma 10365077; bot dichiarati (prime 4 categorie) 1115954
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
