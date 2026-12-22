-- ============================================================
-- Progetto: analisi del traffico e dei bot su BigQuery
-- File 03: vista di staging stg_log sopra raw_log
-- Aggiunge data, ora, percorso senza parametri, referrer pulito,
-- tipo_traffico (6 categorie) e bot_dichiarato.
-- ============================================================

CREATE OR REPLACE VIEW `traffico-log.traffico_log.stg_log` AS
WITH base AS (
  SELECT
    ip,
    orario,
    DATE(orario) AS data,
    TIMESTAMP_TRUNC(orario, HOUR) AS ora,
    metodo,
    url,
    SPLIT(url, '?')[SAFE_OFFSET(0)] AS percorso,
    status,
    bytes,
    NULLIF(referrer, '-') AS referrer,
    user_agent,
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
    END AS tipo_traffico
  FROM `traffico-log.traffico_log.raw_log`
)
SELECT
  *,
  tipo_traffico IN ('motore di ricerca', 'strumento SEO', 'monitoraggio', 'altro bot dichiarato') AS bot_dichiarato
FROM base;


-- Controllo: deve restituire gli stessi valori della Query 7
-- (9232265, 1035049, 66480, 16858, 12442, 1983)
SELECT tipo_traffico, COUNT(*) AS richieste
FROM `traffico-log.traffico_log.stg_log`
GROUP BY tipo_traffico
ORDER BY richieste DESC;
