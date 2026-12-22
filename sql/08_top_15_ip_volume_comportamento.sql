WITH diversi AS (
  SELECT 
    ip,
    COUNT(*) AS richieste,
    COUNT(DISTINCT user_agent) AS user_agent_diversi,
    COUNT(DISTINCT ora) AS ore_attive,
    MAX(bot_dichiarato) AS ha_bot_dichiarato
  FROM `traffico-log.traffico_log.stg_log`
  GROUP BY ip
)

SELECT
  ip,
  richieste,
  user_agent_diversi,
  ore_attive,
  ROUND(SAFE_DIVIDE(richieste, ore_attive), 1) AS richieste_per_ora_attiva,
  ha_bot_dichiarato
FROM diversi
ORDER BY richieste DESC
LIMIT 15;