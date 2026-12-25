# Defcoin P2P Magic Byte Migration Runbook

This runbook covers Defcoin Core's dual-magic P2P message-start migration and
`/Defcoin` peer User-Agent filtering for node, seed, pool, and exchange
operators.

> **Important:** The magic-byte migration is a **transport-level network
> isolation change**, not a blockchain hard fork. Consensus rules, block
> headers, transaction validation, and on-disk block storage (`blk*.dat`) do
> not change.

## Background And Message-Start Values

Historically, Defcoin mainnet reused Litecoin's P2P message-start bytes
(`fb c0 b6 db`), causing unrelated Litecoin-family peers and crawlers to
consume connection slots, trigger wasted handshakes, and pollute `peers.dat`
address gossip.

Defcoin Core Nu introduces a Defcoin-specific P2P message start while keeping a
compatibility window so upgraded nodes can continue bridging older Defcoin
1.x peers until the network converges.

| Network | Preferred Defcoin Magic | Legacy Compatibility Magic | Default P2P Port |
| --- | --- | --- | ---: |
| Mainnet (`main`) | `de fc 01 4e` (`defc014e`) | `fb c0 b6 db` (`fbc0b6db`) | `1337` (alt `10332`) |
| Testnet (`test`) | `df fd 02 4f` (`dffd024f`) | `fc c1 b7 dc` (`fcc1b7dc`) | `31337` |
| Regtest (`regtest`) | `dd fb 00 4d` (`ddfb004d`) | `fa bf b5 da` (`fabfb5da`) | `19444` |

### How Dual-Magic Negotiation Works

- **Inbound connections:** The transport deserializer inspects the first four
  header bytes (`V1TransportDeserializer::TrySelectMessageStart()`). It always
  accepts `defc014e`; when `-acceptlegacymagic=1`, it also accepts `fbc0b6db`.
  Once the first valid header selects a peer's magic, all outbound replies on
  that connection lock to the same magic value.
- **Outbound connections:** Outbound dials prefer `defc014e`. On mainnet with
  `-acceptlegacymagic=1`, `defcoind` keeps a bounded legacy probe path (every
  fourth `outbound-full-relay` or `manual` connection targeting port `1337` or
  an unspecified port, plus `addr-fetch` connections) so compatibility-mode
  nodes can still discover and bridge legacy-only Defcoin peers.
- **On-disk storage:** Block files (`blk*.dat`) keep the historical message
  start for datadir compatibility across upgrades.

## Startup Options And Defaults

Configure these options on the command line or in `defcoin.conf`:

| Option | Values | `defcoind` Default | Behavior |
| --- | --- | --- | --- |
| `-acceptlegacymagic` | `1` / `0` | `1` (enabled) | `1` enables dual-magic compatibility (`defc014e` preferred, `fbc0b6db` accepted). `0` accepts only `defc014e`. |
| `-onlydefcoinua` | `1` / `0` | `1` (enabled) | `1` accepts only peers whose advertised User-Agent starts with `/Defcoin` (case-insensitive after leading `/`), disconnecting non-Defcoin peers before `addr`/`addrv2` gossip is accepted or rebroadcast. Local loopback/private P2Pool connections advertising `/p2pool...` are also allowed. |

Note the naming difference between the configuration flag and the RPC methods:

- Startup flag / `defcoin.conf` key: `-onlydefcoinua` (`onlydefcoinua=1`)
- Runtime RPCs: `getonlydefcoinuseragents` and `setonlydefcoinuseragents`

### Desktop Nu vs Headless `defcoind` Defaults

- **Standalone `defcoind`:** Defaults to `-acceptlegacymagic=1` so headless
  seed, pool, and exchange operators explicitly choose when to disable legacy
  magic.
- **Defcoin Core Nu desktop app:** Exposes a Defcoin-only magic toggle in
  `Settings > Network` (passing `-acceptlegacymagic=0` when enabled) and
  includes a scheduled switch to Defcoin-only magic starting August 1, 2026
  unless the user disables that preference.

## Runtime RPC Commands

All four migration controls can be inspected and changed at runtime without
restarting `defcoind`. Runtime changes do not rewrite `defcoin.conf`.

```sh
# Check current dual-magic and User-Agent filter states
defcoin-cli getacceptlegacymagic
defcoin-cli getonlydefcoinuseragents

# Switch to Defcoin-only magic (defc014e only) at runtime
defcoin-cli setacceptlegacymagic false

# Re-enable dual-magic compatibility (defc014e + fbc0b6db) at runtime
defcoin-cli setacceptlegacymagic true

# Enforce or relax the /Defcoin User-Agent prefix filter
defcoin-cli setonlydefcoinuseragents true
defcoin-cli setonlydefcoinuseragents false
```

## Verifying Peers Use `defc014e`

`getpeerinfo` reports the actual selected packet-header magic for every
connected peer (never inferred from version or User-Agent text):

- `p2p_magic`: hex string of the selected message-start bytes (e.g. `"defc014e"`
  or `"fbc0b6db"`)
- `p2p_magic_legacy`: boolean (`false` for `defc014e`, `true` for legacy magic)
- `magic`: hex string of the selected magic, or `"pending"` before the first
  valid header is received

Inspect connected peers with `defcoin-cli` and `jq`:

```sh
# List every connected peer with its selected magic, direction, and User-Agent
defcoin-cli getpeerinfo | jq -r '.[] | [.id, .addr, (if .inbound then "in" else "out" end), .magic, .p2p_magic_legacy, .subver, .synced_blocks] | @tsv'

# Count peers by selected magic value
defcoin-cli getpeerinfo | jq -r '.[].magic' | sort | uniq -c
```

Healthy upgraded Defcoin peers show:

- `magic`: `"defc014e"`
- `p2p_magic_legacy`: `false`
- `subver`: beginning with `/Defcoin` (for example `/DefcoinCoreNu:26.5.5w/`)

## Expected `debug.log` Behavior

Normal operation and cutover testing produce the following log entries in
`debug.log`:

### With `-debug=net` Enabled

- Inbound legacy peer accepted in compatibility mode:
  ```text
  Using legacy Litecoin-compatible message start for peer=<id>
  ```
- Outbound legacy probe initiated in compatibility mode:
  ```text
  Using legacy Litecoin-compatible message start for outbound peer=<id>
  ```
- Peer sending non-matching magic (for example, a legacy `fbc0b6db` peer or
  unrelated Litecoin-family traffic after setting `acceptlegacymagic=0`):
  ```text
  HEADER ERROR - MESSAGESTART prefix, peer=<id>
  ```
  Seeing `HEADER ERROR - MESSAGESTART prefix` in `debug.log` after tightening
  to `acceptlegacymagic=0` is expected whenever legacy-only or non-Defcoin
  scanners attempt to connect.

### Always Logged (Default Log Level)

- Non-Defcoin User-Agent rejected during handshake when `-onlydefcoinua=1`:
  ```text
  peer=<id> user agent '<subver>' is not Defcoin-prefixed on <connection_type> connection; disconnecting before address relay
  ```
- Non-Defcoin peer attempting `addr`/`addrv2` gossip:
  ```text
  peer=<id> user agent '<subver>' is not Defcoin-prefixed; ignoring <addr|addrv2> addresses
  ```

## Operator Cutover Procedure (Pools, Seeds, And Exchanges)

### Recommended Role Policy

- **Public seed nodes and mining pools:** Run upgraded Defcoin Core Nu
  `defcoind` with `onlydefcoinua=1` and keep `acceptlegacymagic=1` during the
  migration window if you still bridge legacy Defcoin 1.x peers. Once
  downstream peers have upgraded, switch to `acceptlegacymagic=0`.
- **Exchanges, services, and wallet nodes:** Confirm healthy `defc014e`
  outbound connectivity, then tighten to `acceptlegacymagic=0` and
  `onlydefcoinua=1` to eliminate legacy Litecoin-family peer noise.

### Step-By-Step Cutover

1. **Verify baseline connectivity:**
   ```sh
   defcoin-cli getblockchaininfo
   defcoin-cli getpeerinfo | jq -r '.[].magic' | sort | uniq -c
   ```
   Confirm you have multiple synced outbound peers using `defc014e` (and
   matching the current chain tip) before tightening.
2. **Test Defcoin-only magic without restarting:**
   ```sh
   defcoin-cli setacceptlegacymagic false
   ```
3. **Monitor for 15-30 minutes:**
   - Check `defcoin-cli getconnectioncount` and `defcoin-cli getpeerinfo`.
   - Confirm new blocks continue arriving promptly (`getblockcount`,
     `getblockchaininfo`).
   - Confirm existing legacy peers (if any) are not required for your pool or
     internal topology.
4. **Persist in `defcoin.conf`:**
   ```ini
   acceptlegacymagic=0
   onlydefcoinua=1
   ```
   Reload or schedule your next maintenance restart so the setting survives
   reboots.

## Rollback Notes

If tightening magic or User-Agent filtering drops your node below usable peer
count, stalls block propagation, or disconnects an older internal peer:

1. **Immediate runtime rollback (no restart needed):**
   ```sh
   defcoin-cli setacceptlegacymagic true
   ```
2. **Revert persistent config in `defcoin.conf`:**
   ```ini
   acceptlegacymagic=1
   ```
3. **Manual peer recovery if needed:**
   ```sh
   defcoin-cli addnode <peer-ip>:1337 onetry
   ```
4. **Internal pool / P2Pool User-Agent note:**
   - Local loopback/private P2Pool connections advertising `/p2pool...` are
     automatically exempted from `-onlydefcoinua=1`.
   - If a remote pool backend or custom daemon connects over a routable IP with
     a non-`/Defcoin` User-Agent, update that client's User-Agent to start with
     `/Defcoin` rather than disabling `onlydefcoinua` globally. Only run
     `defcoin-cli setonlydefcoinuseragents false` temporarily on an isolated
     host while troubleshooting, as disabling it re-exposes `peers.dat` to
     non-Defcoin address gossip.
