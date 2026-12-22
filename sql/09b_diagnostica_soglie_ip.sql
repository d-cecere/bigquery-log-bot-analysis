WITH metriche_ip AS (
  SELECT
    ip,
    COUNT(*) AS richieste,
    COUNT(DISTINCT user_agent) AS user_agent_diversi,
    COUNT(DISTINCT ora) AS ore_attive
  FROM `traffico-log.traffico_log.stg_log`
  GROUP BY ip
)

SELECT
  COUNTIF(SAFE_DIVIDE(richieste, ore_attive) > 200) AS ip_sopra_200_ora,
  COUNTIF(SAFE_DIVIDE(richieste, ore_attive) > 500) AS ip_sopra_500_ora,
  COUNTIF(user_agent_diversi >= 5 AND richieste > 500) AS ip_rotazione_ua,
  COUNTIF(ore_attive >= 72) AS ip_sempre_attivi
FROM metriche_ip;