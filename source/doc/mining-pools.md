# Defcoin Mining And Pool Operator Guide

This guide documents the authoritative consensus parameters, softfork states,
`getblocktemplate` rules, payout address guidance, and P2Pool/external miner
considerations for mining on Defcoin Core Nu.

> **Source-of-truth note:** `src/chainparams.cpp` is authoritative for protocol
> parameters. Ignore older public web copy stating a 60-second block time;
> Defcoin mainnet targets **120 seconds (2 minutes)**.

## Scrypt Proof-Of-Work And Chain Parameters

| Parameter | Mainnet Value | Testnet Value |
| --- | --- | --- |
| Proof-of-work algorithm | Scrypt | Scrypt |
| Target block spacing (`nPowTargetSpacing`) | `120` seconds (2 min) | `120` seconds (2 min) |
| Difficulty retarget timespan (`nPowTargetTimespan`) | `86400` seconds (1 day) | `86400` seconds (1 day) |
| Difficulty retarget interval | `720` blocks | `720` blocks |
| Subsidy halving interval (`nSubsidyHalvingInterval`) | `840,000` blocks | `840,000` blocks |
| Initial block subsidy | `50 DFC` | `50 DFC` |
| Coinbase maturity (`COINBASE_MATURITY`) | `100` blocks | `100` blocks |
| Maximum block weight (`MAX_BLOCK_WEIGHT`) | `4,000,000` WU | `4,000,000` WU |
| Maximum serialized block size | `4,000,000` bytes | `4,000,000` bytes |
| Maximum block sigops cost | `80,000` | `80,000` |
| Default P2P port | `1337` (alt `10332`) | `31337` |
| Default RPC port | `9332` | `19332` |

## Active Mainnet Softforks And Inactive Deployments

Defcoin Core Nu preserves Defcoin's historical v1.0.x mainnet consensus
boundaries so mined blocks are valid across both Nu and legacy Defcoin Core
nodes.

| Feature / BIP | Mainnet Activation Height | Status On Mainnet |
| --- | ---: | --- |
| BIP16 (P2SH) | `0` | Active |
| BIP34 (coinbase block height) | `828,326` | Active (`57bae90a3342fac0bae15eb2ac9a8924779984bc301ae67730dfda6df49b203c`) |
| CSV (BIP68 / BIP112 / BIP113) | `903,168` | Active |
| SegWit (BIP141 / BIP143 / BIP147) | `903,168` | Active |
| BIP65 (CLTV) | `1,828,326` | Active |
| BIP66 (strict DER signatures) | `1,828,326` | Active |
| Taproot (BIP340 / BIP341 / BIP342) | — | **Never active (`NEVER_ACTIVE`)** |
| MWEB (LIP-0002 / LIP-0003 / LIP-0004) | — | **Never active (`NEVER_ACTIVE`)** |

Verify active chain parameters and softforks on your local node with:

```sh
defcoin-cli getblockchaininfo
defcoin-cli getmininginfo
```

## `getblocktemplate` (GBT) Rules

> **Critical warning — do NOT pass `"mweb"` in `getblocktemplate` rules:**
> Defcoin Core Nu is derived from Litecoin Core `v0.21.5.5`, so inherited RPC
> help text still mentions `"mweb"`. However, **both MWEB and Taproot are
> `NEVER_ACTIVE` on Defcoin mainnet**. Do **not** pass `"mweb"` in
> `getblocktemplate` `rules`, and do **not** run Litecoin-derived pool
> software configured to expect an `mweb` template field or construct MWEB
> extension blocks on Defcoin mainnet.

### Correct Mainnet `getblocktemplate` Call

Post-SegWit mainnet templates require only the `"segwit"` rule:

```sh
defcoin-cli getblocktemplate '{"rules": ["segwit"]}'
```

Or over JSON-RPC:

```json
{
  "jsonrpc": "1.0",
  "id": "pool",
  "method": "getblocktemplate",
  "params": [{"rules": ["segwit"]}]
}
```

Omitting `"segwit"` on mainnet (above height `903,168`) fails with:

```text
getblocktemplate must be called with the segwit rule set (call with {"rules": ["segwit"]})
```

### Coinbase And Witness Commitment Requirements

1. **BIP34 block height:** Active since height `828,326`. The coinbase
   `scriptSig` must begin with the serialized next block height (CScriptNum
   encoding) matching the `height` field from `getblocktemplate`.
2. **SegWit witness commitment:** Active since height `903,168`. When a block
   contains SegWit transactions (or when following `getblocktemplate`'s
   `default_witness_commitment`), the coinbase transaction must include:
   - An `OP_RETURN` output containing the BIP141 witness commitment
     (`0x6a24aa21a9ed` followed by the 32-byte commitment hash). If your pool
     modifies the transaction list or coinbase beyond `extraNonce`, recompute
     the witness merkle root and commitment; otherwise `default_witness_commitment`
     matches the unmodified template.
   - The 32-byte witness reserved value (`00...00`) as the coinbase input's
     witness stack item.
3. **No MWEB / HogEx output:** Never append a Litecoin HogEx transaction or
   MWEB extension block to Defcoin mainnet blocks.
4. **Block proposal and submission:**
   - Validate a candidate block layout against local consensus rules without
     mining it:
     ```sh
     defcoin-cli getblocktemplate '{"mode": "proposal", "data": "<hexblock>"}'
     ```
     A valid proposal returns `null`.
   - Submit a solved block:
     ```sh
     defcoin-cli submitblock "<hexblock>"
     ```
     `submitblock` returns `null` on acceptance or a BIP22 rejection string.

## Payout Address Guidance

| Address Format | Example Prefix | Pool Payout Guidance |
| --- | --- | --- |
| Legacy Base58 P2PKH | `D...` | **Recommended safest default.** Universally supported across Defcoin Core Nu, Defcoin 1.x, P2Pool, UNOMP/stratum frontends, explorers, and legacy wallets. |
| P2SH (`SCRIPT_ADDRESS2`) | `M...` | Valid on mainnet (also decodes legacy `3...`), but older pool frontends may not validate `M...` usernames. |
| Native SegWit Bech32 | `dfc1q...` | Valid at consensus (SegWit active since `903,168`) and supported by Defcoin Core Nu. Use only on pools explicitly tested for Bech32 payout script construction. |
| Taproot / MWEB | `dfc1p...` / `dfcmweb1...` | **Do not use.** Inactive on Defcoin mainnet. |

Always validate miner payout addresses against your local `defcoind` before
accepting them into pool payout scripts:

```sh
defcoin-cli validateaddress "<address>"
```

See [address-types.md](address-types.md) for full mainnet and testnet encoding
tables.

## Pool Node Configuration Checklist

Recommended baseline settings in `defcoin.conf` for a dedicated pool backend:

```ini
server=1
listen=1
rpcbind=127.0.0.1
rpcallowip=127.0.0.1
onlydefcoinua=1
acceptlegacymagic=1
```

Operational notes:

- **RPC security:** Bind RPC strictly to localhost or a private management
  network and use cookie auth or `rpcauth` credentials (never expose port
  `9332` publicly).
- **Magic migration:** Keep `acceptlegacymagic=1` while bridging legacy 1.x
  peers, or follow [magic-migration.md](magic-migration.md) to test and tighten
  to `acceptlegacymagic=0` once your peer set uses `defc014e`.
- **Block notification:** Use `-blocknotify=<cmd>` or ZMQ (`-zmqpubhashblock`)
  to push new tip updates to your stratum server with minimal stale shares.
- **No wallet required on the template node:** Pools that handle payouts from a
  separate treasury system can run `-disablewallet` on the GBT node to reduce
  attack surface.
- **Verify clean witness storage:** If upgrading an older datadir from a
  pre-Nu node, confirm post-SegWit blocks (`>= 903,168`) include full witness
  data; see [faq.md](faq.md) for `-repairwitnessfromheight`.

## P2Pool And External Miner Notes

- **P2Pool:** P2Pool lets miners participate in block discovery and share
  payouts without trusting a centralized pool balance sheet. P2Pool connects
  to local `defcoind` over RPC and P2P. `defcoind` automatically allows local
  loopback/private connections advertising a `/p2pool...` User-Agent even when
  `-onlydefcoinua=1` is active.
- **External miners in Defcoin Core Nu:** Nu's **Mining** view does not bundle
  miner binaries. Instead, it configures and monitors external Scrypt miners
  (such as `cpuminer-opt`) against Stratum endpoints and displays live miner
  logs.
- **Verified Stratum presets configured in Nu** (see [community.md](community.md)
  for links):
  - DC903 (P2Pool): `stratum+tcp://defcoin.dc903.org:13372`
  - `pool.defcoin.fun` (UNOMP): `stratum+tcp://pool.defcoin.fun:3333`
  - `usb.defcoin.host:13371` (P2Pool): `stratum+tcp://135.148.43.188:13371`
  - `asic.defcoin.host:13372` (P2Pool): `stratum+tcp://135.148.43.189:13372`
  - Defcoin.io Solo Mining: `stratum+tcp://pool.defcoin.io:4044`
- **External `cpuminer-opt` example (Scrypt):**
  ```sh
  cpuminer -a scrypt -o stratum+tcp://defcoin.dc903.org:13372 -u <YOUR_D_ADDRESS> -p x
  ```
- **Local development / integration testing:** Use `-regtest` with
  `generatetoaddress` for instant block generation or `-testnet` for real
  Scrypt PoW testing (see [TESTNET_GUIDE.md](TESTNET_GUIDE.md)).
