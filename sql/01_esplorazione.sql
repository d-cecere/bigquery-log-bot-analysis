-- ============================================================
-- Progetto: analisi del traffico e dei bot su BigQuery
-- File 01: esplorazione della tabella raw_log (log del server)
-- Tabella: `traffico-log.traffico_log.raw_log`
-- Colonne: ip, orario (UTC), metodo, url, protocollo, status,
--          bytes, referrer, user_agent, x_forwarded_for
-- ============================================================


-- Query 0: controllo del caricamento
-- Atteso: 10365077 righe, dal 2019-01-22 00:26 al 2019-01-26 16:59 (UTC)
SELECT
  COUNT(*) AS righe,
  MIN(orario) AS prima,
  MAX(orario) AS ultima
FROM `traffico-log.traffico_log.raw_log`;


-- Query 1: richieste per codice di stato, con quota sul totale
SELECT
  status,
  COUNT(*) AS richieste,
  ROUND(SAFE_DIVIDE(COUNT(*), SUM(COUNT(*)) OVER ()) * 100, 2) AS quota_pct
FROM `traffico-log.traffico_log.raw_log`
GROUP BY status
ORDER BY richieste DESC;


-- Query 2: i 10 user agent con più richieste, con quota sul totale
SELECT
  user_agent,
  COUNT(*) AS richieste,
  ROUND(SAFE_DIVIDE(COUNT(*), SUM(COUNT(*)) OVER ()) * 100, 2) AS quota_pct
FROM `traffico-log.traffico_log.raw_log`
GROUP BY user_agent
ORDER BY richieste DESC
LIMIT 10;


-- Query 3: richieste per ora (113 righe; la prima e l'ultima ora sono parziali)
SELECT
  TIMESTAMP_TRUNC(orario, HOUR) AS ora,
  COUNT(*) AS richieste
FROM `traffico-log.traffico_log.raw_log`
GROUP BY ora
ORDER BY ora;
