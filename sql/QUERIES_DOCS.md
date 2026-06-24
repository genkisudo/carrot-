# CarrotFBI — Dune SQL Queries

**Contract:** `0x16F6fF310D113fe4b5a1C2E251E25530989E4c9c` (Arbitrum)
**Dune schema:** `carrotfunding_arbitrum.carrotfbi_*` (decoded)
**Dashboard:** https://dune.com/genkisudo123/carrot-fbi-nft-arbitrum-2026
**Window:** all queries filter `evt_block_time >= TIMESTAMP '2025-10-01'`

---

## Query Index

| File | Purpose | Viz type |
|------|---------|----------|
| `01_collection_stats_overview.sql` | Single-row KPI header + revenue | Counter widgets |
| `02_challenge_starts_over_time.sql` | Weekly/monthly mint growth + revenue | Line + bar chart |
| `03_unique_traders_and_repeats.sql` | Per-wallet challenge leaderboard | Table |
| `04_nft_holder_distribution.sql` | Current holders ranked by balance | Table |
| `05_holder_turnover.sql` | Mint-to-first-transfer timing stats | Counter + histogram |

---

## Key Numbers (validated 2026-06-24)

| Metric | Value |
|--------|-------|
| Total NFTs minted | **434** |
| Unique trader wallets (minters) | **124** |
| Current distinct holders | **299** |
| Avg challenges per trader | **3.5** |
| Max challenges (one wallet) | **186** |
| One-time traders | **81** (65%) |
| Power traders (5+ challenges) | **9** |
| Total ERC-721 transfers | **690** |
| Secondary (non-mint) transfers | **256** |
| NFTs never transferred | **198** (46%) |
| NFTs transferred at some point | **236** (54%) |
| Avg days mint -> first transfer | **7.9 days** |
| Total challenge revenue | **$26,663** |
| Vault (OIV) received | **$13,332** (50%) |
| Ops wallet received | **$13,332** (50%) |
| Collection active since | **2025-10-08** |

---

## Decoded Tables Used

| Table | Key Columns | Rows |
|-------|-------------|-----:|
| `carrotfbi_evt_transfer` | `"from"`, `"to"`, `tokenId` | 690 |
| `carrotfbi_evt_mint` | `receiver`, `nftAmount` | 434 |
| `carrotfbi_evt_splitexecuted` | `oivReceived`, `opsReceived` (USDC, 6 dec) | 434 |
| `carrotfbi_call_mintnft` | `receiver`, `nb_nft`, `amount` | 434 |

Full schema reference: `../carrot_fbi_dune_schemas.md`

---

## 01 -- Collection Stats Overview

**File:** `01_collection_stats_overview.sql`

Single-row summary with revenue breakdown from `evt_splitexecuted`.

**Columns:**

| Column | Description |
|--------|-------------|
| `total_nfts_minted` | All ERC-721 mints (from evt_mint) |
| `unique_traders` | Distinct receiver addresses |
| `secondary_transfers` | Transfers where from != 0x0 |
| `avg_challenges_per_trader` | Mean mints per trader (3.5) |
| `max_challenges_single_trader` | Most active single wallet (186) |
| `one_time_traders` | Wallets with exactly 1 mint |
| `regular_traders_2_to_4` | Wallets with 2-4 mints |
| `power_traders_5plus` | Wallets with 5+ mints |
| `total_revenue_usd` | Sum of (oivReceived + opsReceived) / 1e6 |
| `vault_received_usd` | 50% to OIV vault |
| `ops_received_usd` | 50% to ops wallet |

---

## 02 -- Challenge Starts Over Time

**File:** `02_challenge_starts_over_time.sql`

Weekly mint count with cumulative growth, unique traders, and revenue. Joins `evt_mint` with `evt_splitexecuted` on `evt_tx_hash`. Monthly variant commented out.

**Columns:**

| Column | Description |
|--------|-------------|
| `week_start` | Monday of the ISO week |
| `new_challenges` | NFTs minted that week |
| `unique_traders_that_week` | Distinct minter addresses |
| `cumulative_mints` | Running total since Oct 1 2025 |
| `revenue_usd` | Challenge revenue that week |

**Notable weeks:**
- `2025-12-01`: 58 mints (largest single week)
- `2025-11-03`: 26 mints
- `2026-05-11`: 20 mints, 16 unique traders

**Viz:** Bar chart on `new_challenges` (left axis) + line on `cumulative_mints` (right axis), x-axis = `week_start`.

---

## 03 -- Unique Traders & Repeat Challengers

**File:** `03_unique_traders_and_repeats.sql`

Per-wallet leaderboard from `evt_mint`, sorted by challenge count. Segmentation buckets commented out.

**Columns:**

| Column | Description |
|--------|-------------|
| `trader` | Wallet address (receiver from evt_mint) |
| `challenges_started` | Total mints by this wallet |
| `first_mint` | Earliest mint timestamp |
| `last_mint` | Most recent mint timestamp |
| `days_active` | Span from first to last mint |

**Top 3 traders:**
1. `0x6478a3...` -- 186 challenges, 171 days active
2. `0xd92d70...` -- 32 challenges, 172 days active
3. `0xa34c4b...` -- 11 challenges, 73 days active

---

## 04 -- NFT Holder Distribution

**File:** `04_nft_holder_distribution.sql`

Current owner of each token from `evt_transfer`. Uses `ROW_NUMBER() OVER (PARTITION BY tokenId ORDER BY evt_block_time DESC, evt_index DESC)` for same-block tiebreaks. Concentration buckets commented out.

**Columns:**

| Column | Description |
|--------|-------------|
| `holder` | Current owner wallet |
| `nfts_held` | Number of tokens currently owned |
| `lowest_token_id` | Smallest tokenId in wallet |
| `most_recent_acquisition` | Latest incoming transfer timestamp |

**Top holders:**
1. `0x1e759f9a...` -- 15 NFTs
2. `0xd92d70...` -- 9 NFTs
3. `0x8958d9...` -- 8 NFTs

---

## 05 -- Holder Turnover

**File:** `05_holder_turnover.sql`

Per-token time from mint to first secondary transfer, using `evt_transfer`. Summary mode by default; per-token detail commented out.

**Columns (summary mode):**

| Column | Description |
|--------|-------------|
| `total_nfts` | All minted tokens (434) |
| `nfts_ever_transferred` | Moved at least once (236) |
| `nfts_never_transferred` | Still with original minter (198) |
| `transfer_rate_pct` | 54.4% |
| `avg_days_to_first_transfer` | 7.9 days |
| `min_days_to_transfer` | 0 (same day) |
| `max_days_to_transfer` | 193 days |

---

## Adding to Dune Dashboard

1. For each `.sql` file: go to https://dune.com/queries -> New Query -> paste SQL
2. Save with name pattern `Carrot FBI - <Description> 2026`
3. Create a visualization on each saved query
4. Add to dashboard ID `214284` via `dune dashboard update`

```bash
dune dashboard update 214284 \
  --visualization-widgets '[{"visualization_id": <ID1>}, {"visualization_id": <ID2>}, ...]' \
  --api-key $DUNE_API_KEY -o json
```
