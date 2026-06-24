# CarrotFBI — Dune Decoded Table Reference

**Contract:** `0x16F6fF310D113fe4b5a1C2E251E25530989E4c9c` (Arbitrum)
**Dune schema:** `carrotfunding_arbitrum.carrotfbi_*`
**Dashboard:** https://dune.com/genkisudo123/carrot-fbi-nft-arbitrum-2026 (ID: 214284)
**Data available since:** 2025-10-08 (first mint)

---

## Table Summary

The contract is ABI-decoded on Dune under schema `carrotfunding_arbitrum`.

| Table | Type | Rows (since Oct '25) | Description |
|-------|------|-----:|-------------|
| `carrotfbi_evt_transfer` | event | 690 | ERC-721 Transfer (mint + secondary) |
| `carrotfbi_evt_mint` | event | 434 | Challenge NFT minted to a trader |
| `carrotfbi_evt_splitexecuted` | event | 434 | Revenue split: 50% vault (OIV), 50% ops |
| `carrotfbi_call_mintnft` | call | 434 | mintNFT function call (receiver, nb_nft) |
| `carrotfbi_call_safetransferfrom` | call | 250 | safeTransferFrom calls |
| `carrotfbi_call_transferfrom` | call | — | transferFrom calls |
| `carrotfbi_evt_approvalforall` | event | 7 | Marketplace approval (OpenSea etc.) |
| `carrotfbi_evt_rolegranted` | event | 5 | Access control: role granted |
| `carrotfbi_evt_rolerevoked` | event | 1 | Access control: role revoked |
| `carrotfbi_call_grantrole` | call | — | grantRole function call |
| `carrotfbi_call_revokerole` | call | — | revokeRole function call |
| `carrotfbi_call_setapprovalforall` | call | — | setApprovalForAll call |
| `carrotfbi_call_changeuri` | call | — | changeURI (metadata URI update) |
| `carrotfbi_evt_initialized` | event | 1 | Proxy initialization |

---

## Key Tables — Full Schemas

All tables share common Dune columns listed at the bottom.

### `carrotfbi_evt_transfer` — ERC-721 Transfer

Every NFT movement: mints (from = 0x0), secondary sales, wallet-to-wallet transfers.

| Column | Type | Description |
|--------|------|-------------|
| `"from"` | varbinary | Sender address. `0x0...0` = mint |
| `"to"` | varbinary | Recipient address |
| `tokenId` | uint256 | NFT token ID (sequential, 0-based) |

**Note:** `from` and `to` are reserved words in SQL — always quote as `"from"`, `"to"`.

**Partition/filter column:** `evt_block_time`

```sql
-- All mints
SELECT * FROM carrotfunding_arbitrum.carrotfbi_evt_transfer
WHERE "from" = 0x0000000000000000000000000000000000000000
  AND evt_block_time >= TIMESTAMP '2025-10-01'

-- Secondary transfers only
SELECT * FROM carrotfunding_arbitrum.carrotfbi_evt_transfer
WHERE "from" != 0x0000000000000000000000000000000000000000
  AND evt_block_time >= TIMESTAMP '2025-10-01'
```

---

### `carrotfbi_evt_mint` — Challenge Mint

Emitted alongside Transfer(from=0x0). One per NFT minted.

| Column | Type | Description |
|--------|------|-------------|
| `receiver` | varbinary | Trader wallet receiving the NFT |
| `nftAmount` | uint256 | Number of NFTs in this mint (always 1) |

**Partition/filter column:** `evt_block_time`

```sql
-- Unique traders who minted
SELECT receiver, COUNT(*) AS challenges
FROM carrotfunding_arbitrum.carrotfbi_evt_mint
WHERE evt_block_time >= TIMESTAMP '2025-10-01'
GROUP BY 1
ORDER BY 2 DESC
```

---

### `carrotfbi_evt_splitexecuted` — Revenue Split

Emitted with every mint. Shows how the challenge fee is split between the OIV vault (50%) and operational wallet (50%). Values are in USDC raw units (6 decimals).

| Column | Type | Description |
|--------|------|-------------|
| `oivReceived` | uint256 | USDC sent to the vault (OIV). Divide by 1e6 for USD. |
| `opsReceived` | uint256 | USDC sent to ops wallet. Divide by 1e6 for USD. |

**Key facts:**
- `oivReceived` always equals `opsReceived` (50/50 split per docs)
- Total challenge fee = `(oivReceived + opsReceived) / 1e6` in USD
- Some mints have both values = 0 (free/promo mints)
- Total revenue since Oct 2025: ~$26,663 ($13,332 per side)

**Partition/filter column:** `evt_block_time`

```sql
-- Total revenue and breakdown
SELECT
  SUM(CAST(oivReceived AS double) + CAST(opsReceived AS double)) / 1e6 AS total_revenue_usd,
  SUM(CAST(oivReceived AS double)) / 1e6 AS vault_usd,
  SUM(CAST(opsReceived AS double)) / 1e6 AS ops_usd
FROM carrotfunding_arbitrum.carrotfbi_evt_splitexecuted
WHERE evt_block_time >= TIMESTAMP '2025-10-01'

-- Join with evt_mint to get revenue per trader
SELECT
  m.receiver,
  COUNT(*) AS challenges,
  SUM(CAST(s.oivReceived AS double) + CAST(s.opsReceived AS double)) / 1e6 AS total_paid_usd
FROM carrotfunding_arbitrum.carrotfbi_evt_mint m
JOIN carrotfunding_arbitrum.carrotfbi_evt_splitexecuted s
  ON m.evt_tx_hash = s.evt_tx_hash
WHERE m.evt_block_time >= TIMESTAMP '2025-10-01'
GROUP BY 1
ORDER BY 3 DESC
```

---

### `carrotfbi_call_mintnft` — Mint Function Call

The contract function that triggers the mint. Contains the input parameters.

| Column | Type | Description |
|--------|------|-------------|
| `receiver` | varbinary | Trader wallet to receive the NFT |
| `nb_nft` | uint256 | Number of NFTs to mint (always 1) |
| `amount` | uint256 (nullable) | Payment amount (often NULL — payment handled separately) |
| `call_success` | boolean | Whether the call succeeded |

**Partition/filter column:** `call_block_time`

---

### `carrotfbi_call_safetransferfrom` — NFT Transfer Call

ERC-721 safeTransferFrom function calls.

| Column | Type | Description |
|--------|------|-------------|
| `"from"` | varbinary | Sender |
| `"to"` | varbinary | Recipient |
| `tokenId` | uint256 | Token ID being transferred |
| `data` | varbinary (nullable) | Optional calldata |

**Partition/filter column:** `call_block_time`

---

## Access Control Tables

### `carrotfbi_evt_rolegranted` / `carrotfbi_evt_rolerevoked`

| Column | Type | Description |
|--------|------|-------------|
| `role` | varbinary | Role identifier (bytes32 hash) |
| `account` | varbinary | Account granted/revoked the role |
| `sender` | varbinary | Admin who executed the change |

### `carrotfbi_call_grantrole` / `carrotfbi_call_revokerole`

| Column | Type | Description |
|--------|------|-------------|
| `role` | varbinary | Role identifier |
| `account` | varbinary | Target account |

---

## Other Tables

### `carrotfbi_evt_approvalforall`

| Column | Type | Description |
|--------|------|-------------|
| `owner` | varbinary | NFT owner |
| `operator` | varbinary | Approved operator (e.g. OpenSea) |
| `approved` | boolean | Approval status |

### `carrotfbi_call_changeuri`

| Column | Type | Description |
|--------|------|-------------|
| `newUri` | varchar | New metadata base URI |

### `carrotfbi_evt_initialized`

| Column | Type | Description |
|--------|------|-------------|
| `version` | uint256 | Initialization version |

---

## Common Columns (all tables)

### Event tables (`_evt_`)

| Column | Type | Description |
|--------|------|-------------|
| `contract_address` | varbinary | CarrotFBI contract address |
| `evt_tx_hash` | varbinary | Transaction hash |
| `evt_tx_from` | varbinary (nullable) | Transaction sender |
| `evt_tx_to` | varbinary (nullable) | Transaction recipient |
| `evt_tx_index` | integer | Transaction index in block |
| `evt_index` | bigint | Log index (for ordering within same block) |
| `evt_block_time` | timestamp | **Partition column** — always filter on this |
| `evt_block_number` | bigint | Block number |
| `evt_block_date` | date | Block date |

### Call tables (`_call_`)

| Column | Type | Description |
|--------|------|-------------|
| `contract_address` | varbinary | CarrotFBI contract address |
| `call_success` | boolean | Whether the call succeeded |
| `call_tx_hash` | varbinary | Transaction hash |
| `call_tx_from` | varbinary (nullable) | Transaction sender |
| `call_tx_to` | varbinary (nullable) | Transaction recipient |
| `call_tx_index` | integer | Transaction index in block |
| `call_trace_address` | array(bigint) | Trace path in call tree |
| `call_block_time` | timestamp | **Partition column** — always filter on this |
| `call_block_number` | bigint | Block number |
| `call_block_date` | date | Block date |

---

## Event Co-occurrence at Mint

Every NFT mint produces these events in the same transaction:
1. `evt_transfer` — Transfer(from=0x0, to=trader, tokenId)
2. `evt_mint` — Mint(receiver=trader, nftAmount=1)
3. `evt_splitexecuted` — SplitExecuted(oivReceived, opsReceived)

Join on `evt_tx_hash` to combine data from all three.

---

## Related Schemas

### `rabbit_hole_carrot_arbitrum.carrot_*`
Decoded tables for the CARROT **ERC-20 rebase token** (separate contract, not the FBI NFT).
Key tables: `carrot_evt_transfer`, `carrot_evt_rebase`, `carrot_evt_burn`

---

*Generated: 2026-06-24 | Source: Dune MCP + CLI, decoded tables*
