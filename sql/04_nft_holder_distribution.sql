-- CarrotFBI: Current NFT Holder Distribution
-- Latest owner per tokenId (last Transfer recipient).
--
-- Contract: 0x16F6fF310D113fe4b5a1C2E251E25530989E4c9c (Arbitrum)
-- Source:   carrotfunding_arbitrum.carrotfbi_* (decoded tables)
-- Window:   considers all transfers since first mint (Oct 2025)
--
-- Validated: 2026-06-24
-- Top holder: 0x1e759f9a... holds 15 NFTs | 299 distinct current holders

WITH ranked_transfers AS (
  SELECT
    tokenId,
    "from"          AS from_addr,
    "to"            AS to_addr,
    evt_block_time,
    ROW_NUMBER() OVER (
      PARTITION BY tokenId
      ORDER BY evt_block_time DESC, evt_index DESC
    ) AS rn
  FROM carrotfunding_arbitrum.carrotfbi_evt_transfer
  WHERE evt_block_time >= TIMESTAMP '2025-10-01'
),

current_holders AS (
  SELECT
    tokenId,
    to_addr   AS holder,
    evt_block_time AS last_transfer_at
  FROM ranked_transfers
  WHERE rn = 1
)

SELECT
  holder,
  COUNT(*)                    AS nfts_held,
  MIN(tokenId)                AS lowest_token_id,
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
--     WHEN n = 1              THEN '1 NFT'
--     WHEN n BETWEEN 2 AND 4  THEN '2-4 NFTs'
--     WHEN n BETWEEN 5 AND 9  THEN '5-9 NFTs'
--     ELSE '10+ NFTs'
--   END AS bucket,
--   COUNT(*) AS holder_count,
--   SUM(n)   AS nfts_in_bucket,
--   ROUND(100.0 * SUM(n) / (SELECT COUNT(*) FROM current_holders), 1) AS pct_supply
-- FROM per_holder
-- GROUP BY 1
-- ORDER BY MIN(n)
