-- CarrotFBI: Collection Stats Overview
-- Single-row KPI summary for the dashboard header.
--
-- Contract: 0x16F6fF310D113fe4b5a1C2E251E25530989E4c9c (Arbitrum)
-- Source:   arbitrum.logs (raw — contract not ABI-decoded on Dune)
-- Window:   since 2025-10-01
--
-- Validated: 2026-06-24
-- Results:   434 minted | 124 unique traders | avg 3.5 challenges/trader
--            81 one-time traders | 9 power traders (5+) | 256 secondary transfers

WITH
-- One row per mint (Transfer from address zero)
mints AS (
  SELECT
    bytearray_to_uint256(topic3)          AS token_id,
    varbinary_substring(topic2, 13, 20)   AS minter,
    block_time
  FROM arbitrum.logs
  WHERE contract_address = 0x16f6ff310d113fe4b5a1c2e251e25530989e4c9c
    AND topic0 = 0xddf252ad1be2c89b69c2b068fc378daa952ba7f163c4a11628f55a4df523b3ef  -- Transfer
    AND topic1 = 0x0000000000000000000000000000000000000000000000000000000000000000  -- from=0 means mint
    AND block_time >= TIMESTAMP '2025-10-01'
),

-- Challenge count per trader wallet
per_trader AS (
  SELECT minter, COUNT(*) AS challenges
  FROM mints
  GROUP BY 1
),

-- Secondary (non-mint) transfers — NFT moves between existing holders
secondary AS (
  SELECT COUNT(*) AS cnt
  FROM arbitrum.logs
  WHERE contract_address = 0x16f6ff310d113fe4b5a1c2e251e25530989e4c9c
    AND topic0 = 0xddf252ad1be2c89b69c2b068fc378daa952ba7f163c4a11628f55a4df523b3ef
    AND topic1 != 0x0000000000000000000000000000000000000000000000000000000000000000
    AND block_time >= TIMESTAMP '2025-10-01'
)

SELECT
  SUM(challenges)                                          AS total_nfts_minted,
  COUNT(*)                                                 AS unique_traders,
  (SELECT cnt FROM secondary)                              AS secondary_transfers,
  ROUND(AVG(challenges), 2)                                AS avg_challenges_per_trader,
  MAX(challenges)                                          AS max_challenges_single_trader,
  COUNT(CASE WHEN challenges = 1     THEN 1 END)           AS one_time_traders,
  COUNT(CASE WHEN challenges BETWEEN 2 AND 4 THEN 1 END)   AS regular_traders_2_to_4,
  COUNT(CASE WHEN challenges >= 5    THEN 1 END)           AS power_traders_5plus
FROM per_trader
