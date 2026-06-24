-- CarrotFBI: Challenge Starts Over Time
-- Weekly mint counts + cumulative growth + revenue per week.
-- Joins evt_mint with evt_splitexecuted to get USDC revenue per challenge.
--
-- Contract: 0x16F6fF310D113fe4b5a1C2E251E25530989E4c9c (Arbitrum)
-- Source:   carrotfunding_arbitrum.carrotfbi_* (decoded tables)
-- Window:   since 2025-10-01
--
-- Validated: 2026-06-24

-- ── WEEKLY VIEW ──────────────────────────────────────────────────────────────
SELECT
  date_trunc('week', m.evt_block_time)                                            AS week_start,
  COUNT(*)                                                                        AS new_challenges,
  COUNT(DISTINCT m.receiver)                                                      AS unique_traders_that_week,
  SUM(COUNT(*)) OVER (ORDER BY date_trunc('week', m.evt_block_time))              AS cumulative_mints,
  ROUND(SUM(CAST(s.oivReceived AS double) + CAST(s.opsReceived AS double)) / 1e6, 2) AS revenue_usd
FROM carrotfunding_arbitrum.carrotfbi_evt_mint m
JOIN carrotfunding_arbitrum.carrotfbi_evt_splitexecuted s
  ON m.evt_tx_hash = s.evt_tx_hash
WHERE m.evt_block_time >= TIMESTAMP '2025-10-01'
GROUP BY 1
ORDER BY 1

-- ── MONTHLY VIEW (swap in place of the weekly query above) ───────────────────
-- SELECT
--   date_trunc('month', m.evt_block_time)                                            AS month,
--   COUNT(*)                                                                         AS new_challenges,
--   COUNT(DISTINCT m.receiver)                                                       AS unique_traders_that_month,
--   SUM(COUNT(*)) OVER (ORDER BY date_trunc('month', m.evt_block_time))              AS cumulative_mints,
--   ROUND(SUM(CAST(s.oivReceived AS double) + CAST(s.opsReceived AS double)) / 1e6, 2) AS revenue_usd
-- FROM carrotfunding_arbitrum.carrotfbi_evt_mint m
-- JOIN carrotfunding_arbitrum.carrotfbi_evt_splitexecuted s
--   ON m.evt_tx_hash = s.evt_tx_hash
-- WHERE m.evt_block_time >= TIMESTAMP '2025-10-01'
-- GROUP BY 1
-- ORDER BY 1
