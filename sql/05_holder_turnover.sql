-- CarrotFBI: NFT Holder Turnover
-- For each minted NFT: time from mint to first secondary transfer.
--
-- Contract: 0x16F6fF310D113fe4b5a1C2E251E25530989E4c9c (Arbitrum)
-- Source:   carrotfunding_arbitrum.carrotfbi_* (decoded tables)
-- Window:   since 2025-10-01
--
-- Validated: 2026-06-24
-- 54.4% of NFTs ever transferred | avg 7.9 days mint->first transfer

WITH mints AS (
  SELECT
    tokenId,
    "to"             AS original_minter,
    evt_block_time   AS mint_time
  FROM carrotfunding_arbitrum.carrotfbi_evt_transfer
  WHERE evt_block_time >= TIMESTAMP '2025-10-01'
    AND "from" = 0x0000000000000000000000000000000000000000
),

first_secondary AS (
  SELECT
    tokenId,
    MIN(evt_block_time) AS first_transfer_at
  FROM carrotfunding_arbitrum.carrotfbi_evt_transfer
  WHERE evt_block_time >= TIMESTAMP '2025-10-01'
    AND "from" != 0x0000000000000000000000000000000000000000
  GROUP BY 1
)

SELECT
  COUNT(*)                                                                    AS total_nfts,
  COUNT(fs.tokenId)                                                           AS nfts_ever_transferred,
  COUNT(*) - COUNT(fs.tokenId)                                                AS nfts_never_transferred,
  ROUND(100.0 * COUNT(fs.tokenId) / COUNT(*), 1)                             AS transfer_rate_pct,
  ROUND(AVG(DATE_DIFF('day', m.mint_time, fs.first_transfer_at)), 1)         AS avg_days_to_first_transfer,
  MIN(DATE_DIFF('day', m.mint_time, fs.first_transfer_at))                   AS min_days_to_transfer,
  MAX(DATE_DIFF('day', m.mint_time, fs.first_transfer_at))                   AS max_days_to_transfer
FROM mints m
LEFT JOIN first_secondary fs ON m.tokenId = fs.tokenId

-- ── PER-TOKEN DETAIL (swap in) ───────────────────────────────────────────────
-- SELECT
--   m.tokenId,
--   m.original_minter,
--   m.mint_time,
--   fs.first_transfer_at,
--   DATE_DIFF('day', m.mint_time, fs.first_transfer_at) AS days_held,
--   CASE WHEN fs.tokenId IS NULL THEN 'never transferred' ELSE 'transferred' END AS status
-- FROM mints m
-- LEFT JOIN first_secondary fs ON m.tokenId = fs.tokenId
-- ORDER BY m.tokenId
