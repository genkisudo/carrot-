-- CarrotFBI: Current NFT Holder Distribution
-- Latest owner per tokenId (last Transfer recipient).
-- Use for holder concentration table and Gini/whale analysis.
--
-- Contract: 0x16F6fF310D113fe4b5a1C2E251E25530989E4c9c (Arbitrum)
-- Source:   arbitrum.logs (raw)
-- Window:   considers all transfers since first mint (Oct 2025)
--
-- Validated: 2026-06-24
-- Top holder: 0x1e759f9a... holds 15 NFTs

-- ── CURRENT HOLDERS — top holders by NFT count ───────────────────────────────
WITH ranked_transfers AS (
  SELECT
    bytearray_to_uint256(topic3)                              AS token_id,
    varbinary_substring(topic1, 13, 20)                       AS from_addr,
    varbinary_substring(topic2, 13, 20)                       AS to_addr,
    block_time,
    -- Rank transfers per tokenId newest-first; rank 1 = current owner
    ROW_NUMBER() OVER (
      PARTITION BY topic3
      ORDER BY block_time DESC, "index" DESC
    ) AS rn
  FROM arbitrum.logs
  WHERE contract_address = 0x16f6ff310d113fe4b5a1c2e251e25530989e4c9c
    AND topic0 = 0xddf252ad1be2c89b69c2b068fc378daa952ba7f163c4a11628f55a4df523b3ef  -- Transfer
    AND block_time >= TIMESTAMP '2025-10-01'
),

current_holders AS (
  SELECT
    token_id,
    to_addr   AS holder,
    block_time AS last_transfer_at
  FROM ranked_transfers
  WHERE rn = 1
)

SELECT
  holder,
  COUNT(*)                    AS nfts_held,
  MIN(token_id)               AS lowest_token_id,
  MAX(last_transfer_at)       AS most_recent_acquisition
FROM current_holders
GROUP BY 1
ORDER BY 2 DESC

-- ── HOLDER CONCENTRATION BUCKETS (swap in) ───────────────────────────────────
-- WITH ranked_transfers AS ( ... same CTE as above ... ),
-- current_holders AS ( ... same CTE as above ... ),
-- per_holder AS (
--   SELECT holder, COUNT(*) AS n FROM current_holders GROUP BY 1
-- )
-- SELECT
--   CASE
--     WHEN n = 1      THEN '1 NFT'
--     WHEN n BETWEEN 2 AND 4 THEN '2–4 NFTs'
--     WHEN n BETWEEN 5 AND 9 THEN '5–9 NFTs'
--     ELSE '10+ NFTs'
--   END AS bucket,
--   COUNT(*) AS holder_count,
--   SUM(n)   AS nfts_in_bucket,
--   ROUND(100.0 * SUM(n) / (SELECT COUNT(*) FROM current_holders), 1) AS pct_supply
-- FROM per_holder
-- GROUP BY 1
-- ORDER BY MIN(n)
