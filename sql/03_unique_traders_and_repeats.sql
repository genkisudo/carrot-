-- CarrotFBI: Unique Traders & Repeat Challengers
-- Per-wallet challenge count, activity span, and first/last mint dates.
-- Use for leaderboard table or trader segmentation analysis.
--
-- Contract: 0x16F6fF310D113fe4b5a1C2E251E25530989E4c9c (Arbitrum)
-- Source:   arbitrum.logs (raw)
-- Window:   since 2025-10-01
--
-- Validated: 2026-06-24
-- Top minter: 0x6478a3... with 186 challenges over 171 days
-- 124 unique traders total; 81 minted only once; 9 minted 5+

-- ── PER-TRADER LEADERBOARD ───────────────────────────────────────────────────
SELECT
  varbinary_substring(topic2, 13, 20)                          AS trader,
  COUNT(*)                                                     AS challenges_started,
  MIN(block_time)                                              AS first_mint,
  MAX(block_time)                                              AS last_mint,
  DATE_DIFF('day', MIN(block_time), MAX(block_time))           AS days_active
FROM arbitrum.logs
WHERE contract_address = 0x16f6ff310d113fe4b5a1c2e251e25530989e4c9c
  AND topic0 = 0xddf252ad1be2c89b69c2b068fc378daa952ba7f163c4a11628f55a4df523b3ef  -- Transfer
  AND topic1 = 0x0000000000000000000000000000000000000000000000000000000000000000  -- mint only
  AND block_time >= TIMESTAMP '2025-10-01'
GROUP BY 1
ORDER BY 2 DESC

-- ── TRADER SEGMENTATION (challenges bucket distribution) ─────────────────────
-- Swap in below to see how many traders fall into each bucket.
--
-- WITH per_trader AS (
--   SELECT varbinary_substring(topic2, 13, 20) AS trader, COUNT(*) AS n
--   FROM arbitrum.logs
--   WHERE contract_address = 0x16f6ff310d113fe4b5a1c2e251e25530989e4c9c
--     AND topic0 = 0xddf252ad1be2c89b69c2b068fc378daa952ba7f163c4a11628f55a4df523b3ef
--     AND topic1 = 0x0000000000000000000000000000000000000000000000000000000000000000
--     AND block_time >= TIMESTAMP '2025-10-01'
--   GROUP BY 1
-- )
-- SELECT
--   CASE
--     WHEN n = 1       THEN '1 (one-time)'
--     WHEN n BETWEEN 2 AND 4  THEN '2–4 (regular)'
--     WHEN n BETWEEN 5 AND 19 THEN '5–19 (active)'
--     ELSE '20+ (power)'
--   END AS segment,
--   COUNT(*) AS trader_count,
--   SUM(n)   AS total_challenges
-- FROM per_trader
-- GROUP BY 1
-- ORDER BY MIN(n)
