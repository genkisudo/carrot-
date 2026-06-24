# CarrotFBI — Dune SQL Queries

**Contract:** `0x16F6fF310D113fe4b5a1C2E251E25530989E4c9c` (Arbitrum)
**Dashboard:** https://dune.com/genkisudo123/carrot-fbi-nft-arbitrum-2026
**Window:** all queries filter `block_time >= TIMESTAMP '2025-10-01'`
**Note:** Contract is not ABI-decoded on Dune — all queries hit `arbitrum.logs` raw.

---

## Query Index

| File | Purpose | Viz type |
|------|---------|----------|
| `01_collection_stats_overview.sql` | Single-row KPI header | Counter widgets |
| `02_challenge_starts_over_time.sql` | Weekly/monthly mint growth | Line + bar chart |
| `03_unique_traders_and_repeats.sql` | Per-wallet challenge leaderboard | Table |
| `04_nft_holder_distribution.sql` | Current holders ranked by balance | Table |
| `05_holder_turnover.sql` | Mint-to-first-transfer timing stats | Counter + histogram |

---

## Key Numbers (validated 2026-06-24)

| Metric | Value |
|--------|-------|
| Total NFTs minted | **434** |
| Unique trader wallets | **124** |
| Avg challenges per trader | **3.5** |
| Max challenges (one wallet) | **186** |
| One-time traders | **81** (65%) |
| Power traders (5+ challenges) | **9** |
| Current distinct holders | **299** |
| Total ERC-721 transfers | **690** |
| Secondary (non-mint) transfers | **256** |
| NFTs never transferred | **198** (46%) |
| NFTs transferred at some point | **236** (54%) |
| Avg days mint → first transfer | **7.9 days** |
| Collection active since | **2025-10-08** |

---

## 01 — Collection Stats Overview

**File:** `01_collection_stats_overview.sql`

Single-row summary suitable for dashboard counter widgets.

**Columns:**

| Column | Description |
|--------|-------------|
| `total_nfts_minted` | All ERC-721 mints from address(0) |
| `unique_traders` | Distinct wallet addresses that minted |
| `secondary_transfers` | Transfers between non-zero wallets |
| `avg_challenges_per_trader` | Mean mints per trader (3.5) |
| `max_challenges_single_trader` | Most active single wallet (186) |
| `one_time_traders` | Wallets with exactly 1 mint |
| `regular_traders_2_to_4` | Wallets with 2–4 mints |
| `power_traders_5plus` | Wallets with 5+ mints |

**How to use:** Add as a Dune Counter widget per column. Pin to top of dashboard.

---

## 02 — Challenge Starts Over Time

**File:** `02_challenge_starts_over_time.sql`

Weekly mint count with cumulative growth and unique trader count per period. A monthly variant is commented out in the file — swap the two SELECT blocks to toggle.

**Columns:**

| Column | Description |
|--------|-------------|
| `week_start` | Monday of the ISO week |
| `new_challenges` | NFTs minted that week |
| `unique_traders_that_week` | Distinct minter addresses |
| `cumulative_mints` | Running total since Oct 1 2025 |

**Notable weeks:**
- `2025-12-01`: 58 mints (largest single week)
- `2025-11-03`: 26 mints
- `2026-05-11`: 20 mints, 16 unique traders (high acquisition week)

**Viz:** Bar chart on `new_challenges` (left axis) + line on `cumulative_mints` (right axis), x-axis = `week_start`.

---

## 03 — Unique Traders & Repeat Challengers

**File:** `03_unique_traders_and_repeats.sql`

Per-wallet leaderboard sorted by total challenges started. A segmentation bucketing variant is commented out at the bottom.

**Columns:**

| Column | Description |
|--------|-------------|
| `trader` | Wallet address (20 bytes, hex) |
| `challenges_started` | Total NFTs minted by this wallet |
| `first_mint` | Timestamp of earliest mint |
| `last_mint` | Timestamp of most recent mint |
| `days_active` | Span from first to last mint |

**Top 3 traders:**
1. `0x6478a3...` — 186 challenges, 171 days active
2. `0xd92d70...` — 32 challenges, 172 days active
3. `0xa34c4b...` — 11 challenges, 73 days active

**Viz:** Table widget, sortable. The segmentation variant (commented) works as a bar chart showing trader distribution by bucket.

---

## 04 — NFT Holder Distribution

**File:** `04_nft_holder_distribution.sql`

Current owner of each token (latest `to` in Transfer history), aggregated by holder. A holder-concentration bucket variant is commented out at the bottom.

**Columns:**

| Column | Description |
|--------|-------------|
| `holder` | Current owner wallet (20 bytes, hex) |
| `nfts_held` | Number of tokens currently owned |
| `lowest_token_id` | Smallest tokenId in their wallet |
| `most_recent_acquisition` | Timestamp of their latest incoming transfer |

**Implementation detail:** Uses `ROW_NUMBER() OVER (PARTITION BY topic3 ORDER BY block_time DESC, index DESC)` to handle same-block edge cases correctly. `index` is the log index within the block.

**Top holders:**
1. `0x1e759f9a...` — 15 NFTs
2. `0xd92d70...` — 9 NFTs
3. `0x8958d9...` — 8 NFTs

**Viz:** Table widget. The bucket variant (commented) works as a bar chart of supply concentration.

---

## 05 — Holder Turnover

**File:** `05_holder_turnover.sql`

For each minted NFT, finds the first secondary transfer after mint and computes the days held. Returns a one-row summary by default; a per-token detail view is commented out.

**Columns (summary mode):**

| Column | Description |
|--------|-------------|
| `total_nfts` | All minted tokens |
| `nfts_ever_transferred` | Tokens that moved at least once (236) |
| `nfts_never_transferred` | Tokens still with original minter (198) |
| `transfer_rate_pct` | 54.4% have been transferred |
| `avg_days_to_first_transfer` | 7.9 days on average |
| `min_days_to_transfer` | 0 (same day) |
| `max_days_to_transfer` | 193 days |

**Interpretation:** ~46% of traders keep their NFT (still in active challenge or completed and holding). ~54% transferred quickly (avg 7.9 days) — likely challenge failures (NFT sold/traded) or stage completions.

**Viz:** Counter widgets for summary mode. Switch to per-token detail for a histogram of `days_held_before_transfer`.

---

## DuneSQL Patterns Used

```sql
-- Extract 20-byte address from 32-byte padded topic
varbinary_substring(topic2, 13, 20)   -- bytes 13-32 = address

-- Decode tokenId from topic3
bytearray_to_uint256(topic3)

-- Filter for mints only (Transfer from address zero)
topic1 = 0x0000000000000000000000000000000000000000000000000000000000000000

-- Filter for secondary transfers only
topic1 != 0x0000000000000000000000000000000000000000000000000000000000000000

-- Window function: latest transfer per token
ROW_NUMBER() OVER (PARTITION BY topic3 ORDER BY block_time DESC, index DESC)

-- Running total
SUM(COUNT(*)) OVER (ORDER BY date_trunc('week', block_time))
```

---

## Adding to Dune Dashboard

1. For each `.sql` file: go to https://dune.com/queries → New Query → paste SQL
2. Save with name pattern `Carrot FBI - <Description> 2026`
3. Create a visualization on each saved query
4. Add to dashboard ID `214284` via `dune dashboard update`

To add via CLI (after saving queries and noting their IDs):
```bash
dune dashboard update 214284 \
  --visualization-widgets '[{"visualization_id": <ID1>}, {"visualization_id": <ID2>}, ...]' \
  --api-key $DUNE_API_KEY -o json
```
