-- CarrotFBI: Unique Traders & Repeat Challengers
-- Per-wallet challenge count, activity span, and first/last mint dates.
--
-- Contract: 0x16F6fF310D113fe4b5a1C2E251E25530989E4c9c (Arbitrum)
-- Source:   carrotfunding_arbitrum.carrotfbi_* (decoded tables)
-- Window:   since 2025-10-01
--
-- Validated: 2026-06-24
-- Top minter: 0x6478a3... with 186 challenges over 171 days

-- ── PER-TRADER LEADERBOARD ───────────────────────────────────────────────────
SELECT
  receiver                                                     AS trader,
  COUNT(*)                                                     AS challenges_started,
  MIN(evt_block_time)                                          AS first_mint,
  MAX(evt_block_time)                                          AS last_mint,
  DATE_DIFF('day', MIN(evt_block_time), MAX(evt_block_time))   AS days_active
FROM carrotfunding_arbitrum.carrotfbi_evt_mint
WHERE evt_block_time >= TIMESTAMP '2025-10-01'
GROUP BY 1
ORDER BY 2 DESC

-- ── TRADER SEGMENTATION (challenges bucket distribution) ─────────────────────
-- WITH per_trader AS (
--   SELECT receiver AS trader, COUNT(*) AS n
--   FROM carrotfunding_arbitrum.carrotfbi_evt_mint
--   WHERE evt_block_time >= TIMESTAMP '2025-10-01'
--   GROUP BY 1
-- )
-- SELECT
--   CASE
--     WHEN n = 1                  THEN '1 (one-time)'
--     WHEN n BETWEEN 2 AND 4     THEN '2-4 (regular)'
--     WHEN n BETWEEN 5 AND 19    THEN '5-19 (active)'
--     ELSE '20+ (power)'
--   END AS segment,
--   COUNT(*) AS trader_count,
--   SUM(n)   AS total_challenges
-- FROM per_trader
-- GROUP BY 1
-- ORDER BY MIN(n)
