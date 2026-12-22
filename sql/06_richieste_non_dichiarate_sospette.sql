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