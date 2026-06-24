-- CarrotFBI: Collection Stats Overview
-- Single-row KPI summary for the dashboard header.
-- Now includes revenue from SplitExecuted (50/50 vault/ops split).
--
-- Contract: 0x16F6fF310D113fe4b5a1C2E251E25530989E4c9c (Arbitrum)
-- Source:   carrotfunding_arbitrum.carrotfbi_* (decoded tables)
-- Window:   since 2025-10-01
--
-- Validated: 2026-06-24
-- Results:   434 minted | 124 unique traders | avg 3.5 challenges/trader
--            $26,663 total revenue | $13,332 to vault | $13,332 to ops

WITH per_trader AS (
  SELECT receiver, COUNT(*) AS challenges
  FROM carrotfunding_arbitrum.carrotfbi_evt_mint
  WHERE evt_block_time >= TIMESTAMP '2025-10-01'
  GROUP BY 1
),

secondary AS (
  SELECT COUNT(*) AS cnt
  FROM carrotfunding_arbitrum.carrotfbi_evt_transfer
  WHERE evt_block_time >= TIMESTAMP '2025-10-01'
    AND "from" != 0x0000000000000000000000000000000000000000
),

revenue AS (
  SELECT
    SUM(CAST(oivReceived AS double) + CAST(opsReceived AS double)) / 1e6 AS total_revenue_usd,
    SUM(CAST(oivReceived AS double)) / 1e6                               AS vault_received_usd,
    SUM(CAST(opsReceived AS double)) / 1e6                               AS ops_received_usd
  FROM carrotfunding_arbitrum.carrotfbi_evt_splitexecuted
  WHERE evt_block_time >= TIMESTAMP '2025-10-01'
)

SELECT
  SUM(challenges)                                            AS total_nfts_minted,
  COUNT(*)                                                   AS unique_traders,
  (SELECT cnt FROM secondary)                                AS secondary_transfers,
  ROUND(AVG(challenges), 2)                                  AS avg_challenges_per_trader,
  MAX(challenges)                                            AS max_challenges_single_trader,
  COUNT(CASE WHEN challenges = 1     THEN 1 END)             AS one_time_traders,
  COUNT(CASE WHEN challenges BETWEEN 2 AND 4 THEN 1 END)    AS regular_traders_2_to_4,
  COUNT(CASE WHEN challenges >= 5    THEN 1 END)             AS power_traders_5plus,
  (SELECT total_revenue_usd FROM revenue)                    AS total_revenue_usd,
  (SELECT vault_received_usd FROM revenue)                   AS vault_received_usd,
  (SELECT ops_received_usd FROM revenue)                     AS ops_received_usd
FROM per_trader
