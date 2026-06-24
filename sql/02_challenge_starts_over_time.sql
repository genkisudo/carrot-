-- CarrotFBI: Challenge Starts Over Time
-- Weekly and monthly mint counts + cumulative growth curve.
-- Use for a line/bar chart on the dashboard showing platform growth.
--
-- Contract: 0x16F6fF310D113fe4b5a1C2E251E25530989E4c9c (Arbitrum)
-- Source:   arbitrum.logs (raw)
-- Window:   since 2025-10-01
--
-- Validated: 2026-06-24
-- Notable spikes: week of Dec 1 2025 (58 mints), Nov 3 2025 (26), May 11 2026 (20)

-- ── WEEKLY VIEW ──────────────────────────────────────────────────────────────
SELECT
  date_trunc('week', block_time)                             AS week_start,
  COUNT(*)                                                   AS new_challenges,
  COUNT(DISTINCT varbinary_substring(topic2, 13, 20))        AS unique_traders_that_week,
  SUM(COUNT(*)) OVER (ORDER BY date_trunc('week', block_time)) AS cumulative_mints
FROM arbitrum.logs
WHERE contract_address = 0x16f6ff310d113fe4b5a1c2e251e25530989e4c9c
  AND topic0 = 0xddf252ad1be2c89b69c2b068fc378daa952ba7f163c4a11628f55a4df523b3ef  -- Transfer
  AND topic1 = 0x0000000000000000000000000000000000000000000000000000000000000000  -- mint only
  AND block_time >= TIMESTAMP '2025-10-01'
GROUP BY 1
ORDER BY 1

-- ── MONTHLY VIEW (swap in place of the weekly query above) ───────────────────
-- SELECT
--   date_trunc('month', block_time)                              AS month,
--   COUNT(*)                                                     AS new_challenges,
--   COUNT(DISTINCT varbinary_substring(topic2, 13, 20))          AS unique_traders_that_month,
--   SUM(COUNT(*)) OVER (ORDER BY date_trunc('month', block_time)) AS cumulative_mints
-- FROM arbitrum.logs
-- WHERE contract_address = 0x16f6ff310d113fe4b5a1c2e251e25530989e4c9c
--   AND topic0 = 0xddf252ad1be2c89b69c2b068fc378daa952ba7f163c4a11628f55a4df523b3ef
--   AND topic1 = 0x0000000000000000000000000000000000000000000000000000000000000000
--   AND block_time >= TIMESTAMP '2025-10-01'
-- GROUP BY 1
-- ORDER BY 1
