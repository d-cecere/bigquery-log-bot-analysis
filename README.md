# 🤖 Web Traffic & Bot Detection Analysis (BigQuery SQL)

## 📌 Project Overview
Pipeline SQL end-to-end su **10.365.077 log HTTP** (dal `2019-01-22 00:26` al `2019-01-26 16:59 UTC`) per esplorare il traffico del server, distinguere bot dichiarati, automatismi non dichiarati e traffico comportamentale sospetto, ricostruire le sessioni con timeout di 30 minuti e analizzare i trend orari.

* **Dataset:** Server HTTP access logs (`traffico-log.traffico_log.raw_log`, 10.365.077 righe)
* **Environment:** Google BigQuery (Sandbox)

### 📊 Executive Summary (KPI)
| Metrica | Valore | Contesto |
|---|---:|---|
| Log HTTP analizzati | 10.365.077 | Finestra 22–26 gen 2019 (UTC) |
| Bot dichiarati (user-agent) | ~10,77% | Motori di ricerca, SEO, monitoraggio, altri bot |
| Sessioni totali ricostruite | ~162.082 | Timeout 30 min su `(ip, user_agent)`, 50 ore complete |
| Quota media sessioni bot | ~14,7% | Picchi notturni fino a ~50–53% (`00:00–02:00 UTC`) |

---

## 🛠️ Tech Stack & Concepts
* **Database Engine:** Google BigQuery
* **SQL Core Concepts:**
  * Aggregazioni e quote percentuali con funzioni finestra (`COUNT`, `SUM`, `AVG`, `SAFE_DIVIDE`, `ROUND`)
  * Classificazione condizionale (`CASE WHEN`) e pulizia campi (`SPLIT`, `NULLIF`, `TIMESTAMP_TRUNC`, `LOWER`)
  * Percentili su grandi volumi con `APPROX_QUANTILES`
  * Viste `CREATE OR REPLACE VIEW` (`stg_log`, `stg_log_classificato`)
  * CTE (`WITH`), `LEFT JOIN`, sessionizzazione con `LAG()` e medie mobili a 6 ore

---

## 📂 Struttura della Repository
* [sql/01_esplorazione.sql](sql/01_esplorazione.sql) — Controllo caricamento, status HTTP, top user agent e volumi orari
* [sql/02_classificazione_user_agent.sql](sql/02_classificazione_user_agent.sql) — Bot dichiarati vs non dichiarati
* [sql/03_staging.sql](sql/03_staging.sql) — Vista di staging `stg_log`
* [sql/04_classificazione_comportamentale.sql](sql/04_classificazione_comportamentale.sql) — Classificazione comportamentale
* [sql/05_quali_bot_ci_sono.sql](sql/05_quali_bot_ci_sono.sql) — Top 15 bot dichiarati
* [sql/06_richieste_non_dichiarate_sospette.sql](sql/06_richieste_non_dichiarate_sospette.sql) — Automatismi non dichiarati
* [sql/07_classificazione_6_categorie.sql](sql/07_classificazione_6_categorie.sql) — Tassonomia in 6 categorie
* [sql/08_top_15_ip_volume_comportamento.sql](sql/08_top_15_ip_volume_comportamento.sql) — Top 15 IP per volume e comportamento
* [sql/09_distribuzione_traffico_bot_vs_pulito.sql](sql/09_distribuzione_traffico_bot_vs_pulito.sql) — Percentili `APPROX_QUANTILES` per IP/ora
* [sql/09b_diagnostica_soglie_ip.sql](sql/09b_diagnostica_soglie_ip.sql) — Diagnostica soglie IP
* [sql/10_vista_stg_log_classificato.sql](sql/10_vista_stg_log_classificato.sql) — Vista finale `stg_log_classificato`
* [sql/11_sessionizzazione_lag.sql](sql/11_sessionizzazione_lag.sql) — Sessionizzazione con `LAG()` (30 min)
* [sql/12_metriche_orarie_trend.sql](sql/12_metriche_orarie_trend.sql) — Quota % bot, cumulati e media mobile 6h

---

## 🔍 Key Business Queries, Outputs & Insights

<details>
<summary><b>1. Esplorazione & Qualità del Log</b></summary>

<br>

```sql
SELECT
  status,
  COUNT(*) AS richieste,
  ROUND(SAFE_DIVIDE(COUNT(*), SUM(COUNT(*)) OVER ()) * 100, 2) AS quota_pct
FROM `traffico-log.traffico_log.raw_log`
GROUP BY status
ORDER BY richieste DESC;
```

**Output atteso (struttura e lettura):**
* Verifica della tenuta del caricamento su 10.365.077 righe e individuazione del peso relativo di risposte `200` (ok), redirect (`301`/`302`), errori lato client (`404`/`4xx`) e server (`5xx`).
* **Conclusione:** un'alta quota di `404` o scansioni ripetute su percorsi inesistenti è un primo segnale di crawling aggressivo o vulnerability scanning prima ancora di guardare l'IP.

</details>

<details>
<summary><b>2. Classificazione in 6 Categorie</b></summary>

<br>

```sql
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
```

**Output (sintesi categorie):**
| tipo_traffico | Lettura operativa |
|---|---|
| `non classificato` | Include sia traffico umano reale sia eventuali bot/script che non espongono firme note |
| `motore di ricerca` / `strumento SEO` / `monitoraggio` / `altro bot dichiarato` | ~10,77% totale di bot dichiarati (indicizzazione e health-check legittimi) |
| `automatico non dichiarato` | Client `python`/`curl`/`wget` o UA vuoto/`-`: da trattare con cautela per scraping o abuse |

**Conclusione:** il solo filtro su `user_agent` sottostima il traffico automatizzato perché ignora scraper che imitano browser standard.

</details>

<details>
<summary><b>3. Vista stg_log_classificato (Regole Ibride)</b></summary>

<br>

```sql
CREATE OR REPLACE VIEW `traffico-log.traffico_log.stg_log_classificato` AS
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
      SAFE_DIVIDE(richieste, ore_attive) > 500
      OR (user_agent_diversi >= 5 AND richieste > 500)
      OR ore_attive >= 72
    ) AS bot_comportamentale
  FROM metriche_ip
)
SELECT
  s.*,
  COALESCE(i.bot_comportamentale, FALSE) AS bot_comportamentale,
  (
    s.bot_dichiarato = TRUE
    OR s.tipo_traffico = 'automatico non dichiarato'
    OR COALESCE(i.bot_comportamentale, FALSE) = TRUE
  ) AS is_bot
FROM `traffico-log.traffico_log.stg_log` AS s
LEFT JOIN ip_sospetti AS i
  ON s.ip = i.ip;
```

**Conclusione:** combinare identità dichiarata (`bot_dichiarato`, `automatico non dichiarato`) e comportamento (`> 500` req/ora attiva, `>= 5` UA con `> 500` req, oppure `>= 72` ore attive) riduce i falsi negativi senza dover bloccare a priori interi ASN.

</details>

<details>
<summary><b>4. Sessionizzazione (LAG 30 min) & Trend Orari</b></summary>

<br>

**Estratto output (`12_metriche_orarie_trend.sql` su 50 ore complete, ~162.082 sessioni):**

| ora (UTC) | sessioni_totali | sessioni_bot | sessioni_pulite | quota_bot_pct |
|---|---:|---:|---:|---:|
| 2019-01-22 00:00:00 | 538 | 285 | 254 | 53.0% |
| 2019-01-22 19:00:00 | 5.091 | 481 | 4.610 | 9.4% |
| 2019-01-23 10:00:00 | 4.401 | 588 | 3.814 | 13.4% |
| 2019-01-24 01:00:00 | 491 | 94 | 397 | 19.1% |

**Conclusione:** il volume assoluto dei bot resta relativamente stabile (`~410–588` sessioni/ora), mentre il traffico pulito crolla di notte: il picco percentuale notturno (~50%) è un effetto denominatore, non necessariamente un attacco più forte.

</details>

---

## 📈 Key Insights & Business Recommendations
* **Alerting anti-falso positivo:** non triggerare blocchi o alert solo su `quota_bot_pct` oraria; richiedere contemporaneamente una soglia minima di `sessioni_bot` o di media mobile a 6 ore.
* **Rate limiting mirato:** applicare throttling o challenge (CAPTCHA/WAF) prima agli IP con alta intensità per ora attiva o rotazione anomala di user-agent.
* **Separazione KPI di prodotto:** escludere `is_bot = TRUE` (o monitorarlo su corsia separata) per non falsare conversioni, bounce rate e durata media delle sessioni.

---

## ⚠️ Limiti Noti & Privacy
* Esclusione della prima e ultima ora parziale nelle serie orarie.
* Lievi scarti (`±1–3` sessioni) per sessioni a cavallo di due fasce orarie.
* Verifica DNS inversa (`client_hostname.csv`) non eseguita per assenza del file sorgente.
* Nessun dato grezzo o IP in chiaro è incluso nel repository.