# Defcoin Core FAQ And Troubleshooting

This FAQ covers common mainnet, testnet, and desktop Nu troubleshooting topics.
For testnet and regtest setup walkthroughs, see
[TESTNET_GUIDE.md](TESTNET_GUIDE.md).

## Networking And Sync

### Why does my node say "No block source available" or stay at 0 peers?

1. **Check active connections and peers:**
   ```sh
   defcoin-cli getconnectioncount
   defcoin-cli getpeerinfo
   ```
2. **Verify DNS resolution and outbound connectivity** to mainnet P2P port
   `1337` (or alternate port `10332`). Mainnet DNS seeds configured in
   `src/chainparams.cpp` are:
   - `seed.defcoin.io`
   - `seed.defcoin.mikej.tech`
   - `seed.defcoin.dc903.org`
   - `seed.defcoincore.org`
   - `seed.defcoin-ng.org`
3. **Check magic and User-Agent filtering:**
   - If you enabled Defcoin-only magic (`acceptlegacymagic=0`) and are trying
     to reach older 1.x peers that only speak legacy `fbc0b6db` magic, test
     re-enabling dual-magic compatibility:
     ```sh
     defcoin-cli getacceptlegacymagic
     defcoin-cli setacceptlegacymagic true
     ```
   - If you are connecting to a local or custom peer whose User-Agent does not
     begin with `/Defcoin`, check `defcoin-cli getonlydefcoinuseragents`. See
     [magic-migration.md](magic-migration.md) for full details.
4. **On testnet (`-testnet`):** No Defcoin testnet DNS seeds are configured
   yet. You must supply at least one peer manually:
   ```sh
   defcoin-cli -testnet addnode <peer-ip>:31337 onetry
   ```
   Or add `addnode=<peer-ip>:31337` to `defcoin.conf`.
5. **Inspect `debug.log`:**
   - Mainnet: `<datadir>/debug.log`
   - Testnet: `<datadir>/testnet4/debug.log`
   - Run with `-debug=net` temporarily to see peer handshakes and magic-header
     rejections.

### Why do I get "Cannot obtain lock on data directory"?

Another instance of `defcoind`, `defcoin-qt`, or the Defcoin Core Nu bundled
backend is already using that data directory (indicated by `.lock`).

Stop the existing instance cleanly before starting another process, rebuilding,
or running maintenance flags:

```sh
defcoin-cli stop
# Or for testnet:
defcoin-cli -testnet stop
```

If running Defcoin Core Nu, quit the desktop application and confirm `defcoind`
has exited before relaunching. Never delete `.lock` while a node process is
still running.

### How do I repair post-SegWit blocks stored without witness data (`-repairwitnessfromheight`)?

Older datadirs that previously synced post-SegWit blocks (height `>= 903,168`)
from non-witness peers can hold stripped block bodies on disk. Defcoin Core Nu
provides three ways to rewind the first affected post-SegWit block and
redownload clean witness blocks from witness-capable peers:

1. **In Defcoin Core Nu (GUI):** Open **Settings > Network > Blockchain
   repair**. Nu pauses P2P networking, rewinds from the first affected block
   starting at the chosen height, and resumes normal sync.
2. **Live RPC (running `defcoind`):**
   ```sh
   defcoin-cli repairwitnessblockdata 903168
   ```
3. **One-time headless startup flag:**
   ```sh
   defcoind -repairwitnessfromheight=903168
   ```
   Remove `-repairwitnessfromheight` after the repair startup completes so you
   do not repeat the startup scan on every launch.

> **Note:** Witness block repair fixes local block-body storage only. It is
> **not** a wallet rescan. If wallet balances or history need re-indexing after
> sync completes, run `defcoin-cli rescanblockchain` separately (requires an
> unpruned node over the scanned range).

### Why is initial block download (IBD) slow, and how can I speed it up safely?

Defcoin mainnet intentionally leaves `defaultAssumeValid` empty so every full
node validates historical scripts locally rather than trusting an upstream
Litecoin anchor. To improve IBD throughput without weakening validation:

- **Increase database cache (`-dbcache`):** 64-bit builds support up to `32768`
  MiB. For example, on a machine with 8-16 GiB RAM, setting `dbcache=2048` or
  `dbcache=4096` in `defcoin.conf` significantly reduces UTXO disk flushes.
  (Defcoin Core Nu sizes `-dbcache` automatically from available RAM unless you
  set `dbcache` explicitly in `defcoin.conf`.)
- **Use an SSD** for the data directory (`blocks/` and `chainstate/`).
- **Verify system clock accuracy** and check peer latency/progress in
  `defcoin-cli getpeerinfo`.
- **On Apple Silicon:** Release builds use ARM SHA256 and CRC32C intrinsics
  for validation hot paths.

### What is the difference between Fast Sync and Quick Clone (DCOL)?

They are intentionally separate features with different trust models:

- **Fast Sync (UDP port `10334`, service bit 29 `NODE_DEFCOIN_FASTSYNC`):**
  An optional, **validation-preserving** transport optimization. Core still
  selects and reserves each block for a connected peer, and every block
  received over UDP is checksum-verified and submitted through Core's normal
  `submitblock` validation path. Ordinary TCP block sync remains the automatic
  fallback. See [fast-sync-protocol.md](../src/qt/nu/docs/fast-sync-protocol.md).
- **Quick Clone / DCOL (Direct Copy Over LAN):** A **trusted-LAN** snapshot
  workflow for seeding public chain state between machines you control,
  intentionally bypassing historical validation during snapshot transfer. Quick
  Clone copies **public chain data only** — it never copies wallets, private
  keys, `defcoin.conf`, peers, ban lists, RPC cookies, or address books. See
  [quick-clone-status-language.md](../src/qt/nu/docs/quick-clone-status-language.md).

## Wallets And Storage

### Why won't my existing `wallet.dat` open?

Common causes and checks:

1. **Berkeley DB (BDB) support missing in a custom build:** Existing
   `wallet.dat` files from Defcoin 1.x use Berkeley DB 4.8. If you compiled
   from source without BDB support (`--without-bdb` or missing BDB 4.8
   headers/libraries), legacy BDB wallets cannot be loaded even if SQLite
   descriptor wallets work.
2. **File locked by another process:** Check for another running `defcoind`,
   `defcoin-qt`, or Nu instance holding `.walletlock`.
3. **Database environment error:** Check `debug.log` and `db.log` in the wallet
   directory. Always back up `wallet.dat` (and any `database/` files while the
   node is stopped) before attempting recovery.
4. **BDB vs SQLite:** Nu does not silently convert existing BDB wallets to
   SQLite. Check `defcoin-cli getwalletinfo` to confirm whether a loaded wallet
   is `"bdb"` or `"sqlite"`. See [wallet-guide.md](wallet-guide.md).

### What are the trade-offs of running a pruned node (`-prune`)?

Setting `prune=<MiB>` (minimum automatic target `550` MiB; `1` enables manual
`pruneblockchain`) deletes old block files after validating them. Mainnet
pruning begins after height `100,000`.

- **Benefits:** Keeps full consensus validation and UTXO security while sharply
  reducing disk usage.
- **Trade-offs:**
  - Incompatible with `-txindex=1`.
  - Incompatible with `-rescan` or `rescanblockchain` across heights that have
    already been pruned.
  - Importing old private keys or restoring a recovery phrase with historical
    transactions requires unpruned blocks (or disabling pruning and
    redownloading the chain).
  - Disabling `-prune` later requires redownloading the entire blockchain.

## Networks, Ports, And Paths

### Where is the Defcoin data directory located?

| Platform | Default Mainnet Data Directory |
| --- | --- |
| Linux / Unix | `~/.defcoin/` |
| macOS | `~/Library/Application Support/Defcoin/` |
| Windows | `%APPDATA%\Defcoin\` |

Chain subdirectories inside the data directory:

- Mainnet (`-chain=main`, default): data directory root
- Testnet (`-testnet` / `-chain=test`): `testnet4/`
- Regtest (`-regtest` / `-chain=regtest`): `regtest/`

### What are the default ports, and is `-signet` supported?

| Network | P2P Port | RPC Port | Notes |
| --- | ---: | ---: | --- |
| Mainnet | `1337` | `9332` | Alternate P2P port `10332` is also seen on some public Defcoin nodes; Nu Fast Sync uses UDP `10334`. |
| Testnet | `31337` | `19332` | Uses real Scrypt PoW; add peers with `-addnode`. |
| Regtest | `19444` | `19443` | Local private chain; instant block generation. |

`-signet` is **not** currently supported on this branch. Use `-testnet` for
shared-network testing or `-regtest` for local development.

### Why do some websites say 60-second blocks while Defcoin Core targets 2 minutes?

Some older web copy states a 60-second block target, but `src/chainparams.cpp`
defines `consensus.nPowTargetSpacing = 2 * 60` (120 seconds) with a 1-day
(`720`-block) retarget window. Defcoin Core Nu treats the source code as
authoritative.
