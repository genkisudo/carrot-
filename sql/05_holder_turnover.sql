-- CarrotFBI: NFT Holder Turnover
-- For each minted NFT: time from mint to first secondary transfer.
-- Also aggregates to summary stats.
-- Use to gauge how quickly traders flip vs. hold their challenge NFTs.
--
-- Contract: 0x16F6fF310D113fe4b5a1C2E251E25530989E4c9c (Arbitrum)
-- Source:   arbitrum.logs (raw)
-- Window:   since 2025-10-01
--
-- Validated: 2026-06-24
-- 54.4% of NFTs ever transferred | avg 7.9 days mint→first transfer
-- 198 NFTs never transferred (still with original minter)

-- ── SUMMARY STATS ────────────────────────────────────────────────────────────
WITH mints AS (
  SELECT
    topic3                                                  AS token_id_raw,
    varbinary_substring(topic2, 13, 20)                     AS original_minter,
    block_time                                              AS mint_time
  FROM arbitrum.logs
  WHERE contract_address = 0x16f6ff310d113fe4b5a1c2e251e25530989e4c9c
    AND topic0 = 0xddf252ad1be2c89b69c2b068fc378daa952ba7f163c4a11628f55a4df523b3ef
    AND topic1 = 0x0000000000000000000000000000000000000000000000000000000000000000  -- mint
    AND block_time >= TIMESTAMP '2025-10-01'
),

-- First time each token moved out of its original minter's wallet
first_secondary AS (
  SELECT
    topic3                     AS token_id_raw,
    MIN(block_time)            AS first_transfer_at
  FROM arbitrum.logs
  WHERE contract_address = 0x16f6ff310d113fe4b5a1c2e251e25530989e4c9c
    AND topic0 = 0xddf252ad1be2c89b69c2b068fc378daa952ba7f163c4a11628f55a4df523b3ef
    AND topic1 != 0x0000000000000000000000000000000000000000000000000000000000000000  -- not a mint
    AND block_time >= TIMESTAMP '2025-10-01'
  GROUP BY 1
)

SELECT
  COUNT(*)                                                                   AS total_nfts,
  COUNT(fs.token_id_raw)                                                     AS nfts_ever_transferred,
  COUNT(*) - COUNT(fs.token_id_raw)                                          AS nfts_never_transferred,
  ROUND(100.0 * COUNT(fs.token_id_raw) / COUNT(*), 1)                        AS transfer_rate_pct,
  ROUND(AVG(DATE_DIFF('day', m.mint_time, fs.first_transfer_at)), 1)         AS avg_days_to_first_transfer,
  MIN(DATE_DIFF('day', m.mint_time, fs.first_transfer_at))                   AS min_days_to_transfer,
  MAX(DATE_DIFF('day', m.mint_time, fs.first_transfer_at))                   AS max_days_to_transfer
FROM mints m
LEFT JOIN first_secondary fs ON m.token_id_raw = fs.token_id_raw

-- ── PER-TOKEN DETAIL (swap in for token-level breakdown) ─────────────────────
-- SELECT
--   bytearray_to_uint256(m.token_id_raw)                             AS token_id,
--   m.original_minter,
--   m.mint_time,
--   fs.first_transfer_at,
--   DATE_DIFF('day', m.mint_time, fs.first_transfer_at)              AS days_held_before_transfer,
--   CASE WHEN fs.token_id_raw IS NULL THEN 'never transferred' ELSE 'transferred' END AS status
-- FROM mints m
-- LEFT JOIN first_secondary fs ON m.token_id_raw = fs.token_id_raw
-- ORDER BY token_id
