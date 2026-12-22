WITH classificate AS (
  SELECT
    user_agent,
    CASE
      WHEN LOWER(user_agent) LIKE '%bot%'
        OR LOWER(user_agent) LIKE '%crawler%'
        OR LOWER(user_agent) LIKE '%spider%' THEN 'bot dichiarato'
      ELSE 'non dichiarato'
    END AS tipo_agente
  FROM `traffico-log.traffico_log.raw_log`
)

SELECT 
user_agent,
COUNT(*) AS richieste

FROM classificate

WHERE tipo_agente = 'bot dichiarato'
GROUP BY user_agent
ORDER BY richieste DESC
LIMIT 15  
