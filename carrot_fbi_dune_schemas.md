# CarrotFBI — Dune Schema Reference & Analytics Brainstorm

**Contract:** `0x16F6fF310D113fe4b5a1C2E251E25530989E4c9c` (Arbitrum)
**Dashboard:** https://dune.com/genkisudo123/carrot-fbi-nft-arbitrum-2026 (ID: 214284)
**Data available since:** 2025-10-08 (first mint)
**Analysis window:** since 2025-10-01

---

## Status: Not ABI-Decoded on Dune

The CarrotFBI contract has **no decoded tables** on Dune. All data must be queried
via `arbitrum.logs` (raw event logs) with manual hex parsing.

---

## 1. CarrotFBI NFT Contract — Raw Event Schemas

All queries filter: `WHERE contract_address = 0x16f6ff310d113fe4b5a1c2e251e25530989e4c9c`

### 1.1 `Transfer` — ERC-721 Standard
**topic0:** `0xddf252ad1be2c89b69c2b068fc378daa952ba7f163c4a11628f55a4df523b3ef`
```
Transfer(address indexed from, address indexed to, uint256 indexed tokenId)
  topic1 → from    (address, 32-byte padded)  — zero addr = mint
  topic2 → to      (address, 32-byte padded)
  topic3 → tokenId (uint256)
  data   → 0x (empty)
```
- **434 mints** (topic1 = address(0)) since Oct 1 2025
- **690 total transfers** (incl. secondary market)
- **201 unique recipient addresses**
- Token IDs are sequential; highest seen: 0x1B1 (433 decimal)

DuneSQL extraction:
```sql
FROM_UNIXTIME is not needed; block_time is already timestamp
bytearray_to_uint256(topic3)                    → tokenId
from_hex(substr(to_hex(topic1), 27, 40))        → from_address
from_hex(substr(to_hex(topic2), 27, 40))        → to_address
topic1 = 0x00..00                               → is_mint
```

---

### 1.2 `Mint` — Custom platform event (co-emitted with every mint)
**topic0:** `0x0f6798a560793a54c3bcfe86a93cde1e73087d944c0ea20544137d4121396885`
```
Mint(address minter, uint256 propertyType)
  data[0:32]  → minter address (address padded to 32 bytes)
  data[32:64] → propertyType (uint256) — always 1 in dataset
                1 = Normal, 2 = Aggressive (per docs)
  topic1/2/3  → null (no indexed params)
```
- Co-occurs in the same tx as every ERC-721 Transfer from address(0)
- 434 events total, all `propertyType = 1` (Normal) in current dataset

DuneSQL extraction:
```sql
CAST(bytearray_substring(data, 13, 20) AS varchar)  → minter_address
bytearray_to_uint256(bytearray_substring(data, 33, 32)) → property_type
```

---

### 1.3 `MetadataUpdate` — Custom platform event (co-emitted with every mint)
**topic0:** `0x45ea62cc28374066b8fbc70bce25c83b45495028f4b759baec3f347c099d2d85`
```
MetadataUpdate(uint256 val1, uint256 val2)
  data[0:32]  → val1 (uint256)
  data[32:64] → val2 (uint256)
  topic1/2/3  → null
```
- Co-occurs in the same tx as every ERC-721 mint
- `val1` always equals `val2` in all 434 observations
- `val1 = 0` for the newest mints (just-started challenge, zero PnL)
- Non-zero values (e.g. 26,000,000 / 117,707,500 / 245,757,500) appear at some mints
  — likely a snapshot of a trader's realized metric at challenge start
  — with 4 implicit decimals, values map to $2,600 → $24,576 range (plausible PnL)
- **Note:** ABI not yet confirmed — full decode requires contract ABI or Etherscan verification

DuneSQL extraction:
```sql
bytearray_to_uint256(bytearray_substring(data, 1, 32)) / 1e4 AS metric_usd_estimate
```

---

### 1.4 `ApprovalForAll` — ERC-721 Standard
**topic0:** `0x17307eab39ab6107e8899845ad3d59bd9653f200f220920489ca2b5937696c31`
```
ApprovalForAll(address indexed owner, address indexed operator, bool approved)
  topic1 → owner    (address)
  topic2 → operator (address, e.g. OpenSea)
  data   → approved (bool, uint256 padded)
```
- 7 events — marketplace approvals (OpenSea etc.)

---

### 1.5 Access Control & Proxy Events (low frequency)
| topic0 | Event | Count |
|--------|-------|-------|
| `0x2f8788...` | `RoleGranted(bytes32,address,address)` | 5 |
| `0xbc7cd7...` | `Upgraded(address)` — UUPS proxy upgrade | 2 |
| `0xf6391f...` | `RoleRevoked(bytes32,address,address)` | 1 |
| `0x7e644d...` | `AdminChanged(address,address)` | 1 |
| `0xc7f505...` | `Initialized(uint64)` | 1 |

---

## 2. CARROT Rebase Token — Decoded Tables (`rabbit_hole_carrot_arbitrum`)

These are **separate** from the FBI NFT — this is the CARROT ERC-20 rebase token.
All tables live in schema `rabbit_hole_carrot_arbitrum`.

### Event Tables
| Table | Key Columns | Description |
|-------|-------------|-------------|
| `carrot_evt_transfer` | `from`, `to`, `value`, `evt_block_time` | Token transfers |
| `carrot_evt_approval` | `owner`, `spender`, `value` | ERC-20 approvals |
| `carrot_evt_rebase` | `epoch`, `newCARROTsScalingFactor`, `prevCARROTsScalingFactor` | Rebase events |
| `carrot_evt_burn` | `from`, `amount` | Token burns |
| `carrot_evt_rolegranted` | `role`, `account`, `sender` | Access control |
| `carrot_evt_rolerevoked` | `role`, `account`, `sender` | Access control |
| `carrot_evt_ownershiptransferred` | `previousOwner`, `newOwner` | Ownership |

### Call Tables
| Table | Key Input Columns | Description |
|-------|-------------------|-------------|
| `carrot_call_transfer` | `to`, `value`, `output_0` | Transfer calls |
| `carrot_call_transferfrom` | `from`, `to`, `value`, `output_0` | TransferFrom |
| `carrot_call_approve` | `spender`, `value` | Approve |
| `carrot_call_allowance` | `owner_`, `spender`, `output_0` | Allowance read |
| `carrot_call_balanceof` | `who`, `output_0` | Balance read |
| `carrot_call_rebase` | `epoch`, `indexDelta`, `positive`, `output_0` | Rebase call |
| `carrot_call_setrebaseex` | `_who`, `_value` | Set rebase exclusion |
| `carrot_call_burn` | `amount` | Burn call |
| `carrot_call_grantrole` | `role`, `account` | Grant role |
| `carrot_call_revokerole` | `role`, `account` | Revoke role |
| `carrot_call_renouncerole` | `role`, `account` | Renounce role |
| `carrot_call_renounceownership` | (none) | Renounce ownership |
| `carrot_call_carrotsscalingfactor` | `output_0` | Read scaling factor |

Common columns on all tables:
`contract_address`, `evt_tx_hash` / `call_tx_hash`, `evt_tx_from` / `call_tx_from`,
`evt_block_time` / `call_block_time`, `evt_block_number` / `call_block_number`, `evt_block_date` / `call_block_date`

---

## 3. On-Chain Data Architecture — What Lives Where

```
CarrotFBI Platform
├── Simulated trading terminal (OFF-CHAIN)
│   ├── All challenge/verification trades
│   ├── Trader PnL per session
│   ├── Trade count, volume, leverage, pairs
│   └── → Only milestone snapshots written on-chain at NFT mint
│
├── FBI NFT contract (ON-CHAIN) ← this doc
│   ├── Mint per challenge start (1 NFT = 1 challenge slot)
│   ├── Transfer for secondary market / stage graduation
│   └── MetadataUpdate: PnL snapshot at mint (val1 = val2)
│
├── Vault contract (ON-CHAIN): 0xa6287941fD8f70194ec253722dff1519946F368F
│   ├── Real capital backing funded traders
│   └── Hedging positions mirrored from funded-trader activity
│
├── Risk Management EOA: 0x77f252b5a4c1192efe09fcd7f9934a39c62ec85e
├── Manual Hedging EOA: 0x930739ab33e3a2b27a0b286cf15093bee21ef5cc
│   └── 52 on-chain hedging trades (real positions, likely gTrade)
└── Team Multisig: 0xa9742e8798432831E4E198F0AeDd1f625C8a06b6
```

---

## 4. Analytics Brainstorm (since Oct 1, 2025)

### 4A. NFT / Challenge Analytics — FULLY ON-CHAIN ✅

These can be built today with `arbitrum.logs` queries.

| Metric | Query Source | Notes |
|--------|-------------|-------|
| Total challenges started | `Transfer` (from=0x0) | 434 mints |
| Challenges per week / month | `Transfer` grouped by `date_trunc` | Growth trend |
| Unique traders (minters) | Distinct `to` in mint Transfers | 201 unique |
| Total NFT secondary transfers | `Transfer` (from≠0x0) | 256 transfers |
| Average holding time before transfer | Time between mint and first secondary transfer | Engagement signal |
| Traders with multiple NFTs | Group mint `to` by count | Repeat challengers |
| Property type breakdown | `Mint` event, `propertyType` field | Normal vs Aggressive |
| NFT holder distribution (current) | Last Transfer `to` per tokenId | Who holds what |
| Challenge start volume by month | Monthly count of mints | Growth curve |
| Minting velocity trend | 7-day rolling average of mints | Acceleration/deceleration |

---

### 4B. PnL / Graduation Analytics — PARTIALLY ON-CHAIN ⚡

The `MetadataUpdate` event captures a metric (likely cumulative PnL) at mint time.
**Interpretation caveat:** ABI not confirmed; treat these as proxy metrics until verified.

| Metric | Query Source | Notes |
|--------|-------------|-------|
| Distribution of PnL metric at mint | `MetadataUpdate.val1 / 1e4` histogram | Snapshot, not live PnL |
| Traders with non-zero PnL at mint | `val1 > 0` filter | Experienced re-challengers? |
| Max / avg metric at mint | Aggregates on val1 | Top performers at entry |
| Metric over time | val1 by mint date | Does entry PnL improve over time? |

---

### 4C. Vault & Hedging Analytics — ON-CHAIN ✅ (needs vault ABI)

The manual hedging EOA (`0x930739...`) has 52 on-chain trades. The vault contract
is a rethink.finance OIV and its interactions are on-chain.

| Metric | Query Source | Notes |
|--------|-------------|-------|
| Hedging trade count over time | EOA txs with topic0 mapping | 52 trades total |
| Hedging volume (notional) | Decode trade data from hedge EOA | Needs contract ABI |
| Vault NAV over time | Vault contract state changes | On rethink.finance |
| Capital deployed vs. idle | Vault balance vs. hedged notional | Risk exposure |
| Payout events to funded traders | Vault outflows to trader wallets | On-chain verifiability |

---

### 4D. What Requires Off-Chain Data Integration ❌

These can NOT be built from on-chain data alone:

| Metric | Why off-chain | Path to add |
|--------|---------------|-------------|
| Total simulated trades | Trading terminal is private/centralized | Export to Dune via upload |
| Total simulated volume (notional) | Same | Upload CSV or use Dune upload API |
| Average leverage used | Same | |
| Top trading pairs | Same | |
| Win rate per trader | Same | |
| Drawdown per account | Same | |
| Challenge pass rate | Same (need pass/fail status) | Could derive from MetadataUpdate val1>0? |
| Time to complete challenge | Same | Could proxy via mint→next-mint gap |
| Live trader PnL | Same | Only snapshots on-chain at mint |

---

### 4E. Composite / Derived Metrics — FEASIBLE COMBINATIONS 🔧

| Metric | Approach |
|--------|---------- |
| Challenge completion rate | (Transfers from holder back to 0x0 or to new holder) ÷ total mints — proxy only |
| Active vs. churned traders | Minters who never transferred = still in challenge; who transferred = graduated or sold |
| Trader cohort retention | Cohort by mint month, track if they minted again later |
| NFT market velocity | Gap between mint and first transfer — quick flip = failed fast |
| Protocol revenue proxy | Number of mints × avg NFT floor price (from OpenSea API or nft.trades) |
| Top minting addresses | Count distinct tokenIds minted per wallet |

---

### 4F. Sample DuneSQL Starter Queries

#### Monthly challenge starts:
```sql
SELECT
  date_trunc('month', block_time) AS month,
  COUNT(*) AS new_challenges,
  COUNT(DISTINCT bytearray_trim_leading(topic2, CAST(x'00' AS varbinary))) AS unique_traders
FROM arbitrum.logs
WHERE contract_address = 0x16f6ff310d113fe4b5a1c2e251e25530989e4c9c
  AND topic0 = 0xddf252ad1be2c89b69c2b068fc378daa952ba7f163c4a11628f55a4df523b3ef
  AND topic1 = 0x0000000000000000000000000000000000000000000000000000000000000000
  AND block_time >= TIMESTAMP '2025-10-01'
GROUP BY 1
ORDER BY 1
```

#### Current NFT holders (latest owner per tokenId):
```sql
WITH ranked AS (
  SELECT
    bytearray_to_uint256(topic3) AS token_id,
    topic2 AS owner_raw,
    block_time,
    ROW_NUMBER() OVER (PARTITION BY topic3 ORDER BY block_time DESC, index DESC) AS rn
  FROM arbitrum.logs
  WHERE contract_address = 0x16f6ff310d113fe4b5a1c2e251e25530989e4c9c
    AND topic0 = 0xddf252ad1be2c89b69c2b068fc378daa952ba7f163c4a11628f55a4df523b3ef
    AND block_time >= TIMESTAMP '2025-10-01'
)
SELECT token_id, owner_raw, block_time
FROM ranked WHERE rn = 1
ORDER BY token_id
```

#### PnL metric distribution at mint:
```sql
SELECT
  bytearray_to_uint256(bytearray_substring(data, 1, 32)) / 1e4 AS pnl_usd_estimate,
  COUNT(*) AS nft_count
FROM arbitrum.logs
WHERE contract_address = 0x16f6ff310d113fe4b5a1c2e251e25530989e4c9c
  AND topic0 = 0x45ea62cc28374066b8fbc70bce25c83b45495028f4b759baec3f347c099d2d85
  AND block_time >= TIMESTAMP '2025-10-01'
GROUP BY 1
ORDER BY 1
```

---

## 5. Next Steps to Unlock Full Analytics

1. **Submit ABI to Dune** — decode the contract at https://dune.com/spellbook (or decode via Etherscan ABI), which will create a `carrot_fbi_arbitrum.*` schema with named columns and save raw-log hacks.

2. **Export simulated trade data** — use the Dune Upload API to push trade-level CSV from the backend. This unlocks total trades, volume, leverage, pairs, and win rates.

3. **Decode vault contract** — submit the rethink.finance vault ABI to Dune to track real capital flows, payout events, and NAV over time.

4. **Integrate nft.trades spell** — Dune's `nft.trades` table (Arbitrum) will capture secondary market prices for the FBI collection automatically once the contract is active there.

---

*Generated: 2026-06-24 | Source: Dune CLI + MCP, raw arbitrum.logs*
