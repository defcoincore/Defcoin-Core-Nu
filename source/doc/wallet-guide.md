# Defcoin Core Wallet Guide

This guide covers everyday wallet custody and maintenance across **Defcoin Core
Nu** (Qt Quick desktop app), classic **`defcoin-qt`**, and headless
**`defcoind` / `defcoin-cli`**.

All private keys, signing, encryption, and transaction construction remain
inside the Core backend (`defcoind` / `defcoin-qt`). The Nu QML layer acts as
an interface over local backend RPC and does not write wallet databases
directly or persist passphrases or recovery phrases.

## Data Directory And Wallet Files

| Platform | Default Data Directory |
| --- | --- |
| Linux / Unix | `~/.defcoin/` |
| macOS | `~/Library/Application Support/Defcoin/` |
| Windows | `%APPDATA%\Defcoin\` |

Multi-wallet layout inside the data directory:

- Named wallets live in `wallets/<wallet_name>/wallet.dat` (or a custom path
  passed via `-walletdir`).
- The default unnamed wallet lives in `wallets/wallet.dat`, or directly in
  `wallet.dat` at the data directory root for older installations.
- Never share or mount the same live `wallet.dat` across two running node
  instances; concurrent access can corrupt the database or cause key reuse.

## Backups (`backupwallet` And `wallet.dat`)

Back up every wallet before receiving significant funds, before upgrading
software, and immediately after encrypting a legacy wallet or setting a new HD
seed.

### Recommended Method: `backupwallet` (Safe While Running)

- **Defcoin Core Nu:** Open the **Wallet** view and run **Backup Wallet**.
- **Classic `defcoin-qt`:** Open **File > Backup Wallet...**.
- **CLI:**
  ```sh
  defcoin-cli -rpcwallet="<wallet_name>" backupwallet "/secure/path/wallet-backup.dat"
  ```
  (Omit `-rpcwallet` if only one wallet is loaded.)

`backupwallet` flushes and safely locks the wallet database before writing a
clean copy, avoiding corruption from in-progress writes.

### Offline Copy Method

If copying `wallet.dat` directly from disk, stop Defcoin Core completely first
(`defcoin-cli stop` or quit the desktop app) and verify no `defcoind` process
remains running before copying.

> **Custody reminder:** Quick Clone / DCOL copies public chain data only. It
> **never** backs up or transfers wallets, private keys, or address books.

## Encryption And Passphrase Safety

Encrypting a wallet protects private keys at rest inside `wallet.dat`. It does
not hide balances or transaction history from someone who can read the file,
and **a forgotten passphrase cannot be recovered**.

### Encrypt A Wallet

- **Defcoin Core Nu / `defcoin-qt`:** Use the **Encrypt Wallet** action in the
  Wallet/Settings menu.
- **CLI:**
  ```sh
  defcoin-cli encryptwallet "<strong-passphrase>"
  ```

After encrypting a **legacy BDB wallet**, immediately take a fresh backup:
pre-encryption keypool keys are discarded and replaced with newly generated
encrypted keys.

### Unlock, Lock, And Change Passphrase (CLI)

```sh
# Temporarily unlock for 60 seconds to send or sign
defcoin-cli walletpassphrase "<strong-passphrase>" 60

# Lock immediately when finished
defcoin-cli walletlock

# Change an existing passphrase
defcoin-cli walletpassphrasechange "<old-passphrase>" "<new-passphrase>"
```

Avoid leaving passphrases in shell history (use an interactive prompt, Nu's
GUI dialogs, or `defcoin-cli -stdin`).

## Legacy BDB vs SQLite Descriptor Wallets

Defcoin Core Nu supports both wallet database engines:

| Engine | Default In Nu 26.5+ | Storage & Keys | Notes |
| --- | --- | --- | --- |
| **SQLite Descriptor (`sqlite`)** | **Yes** (new wallets) | SQLite `wallet.dat`, explicit output descriptors (`pkh(...)` receive & change) | Modern Core storage path; uses `listdescriptors` / `importdescriptors`. |
| **Legacy Berkeley DB (`bdb`)** | No (compatibility) | BDB 4.8 `wallet.dat` + runtime `database/` logs | Existing 1.x wallets remain loadable; supports `dumpprivkey` / `importprivkey` / `dumpwallet` / `importwallet`. |

### Inspect And Create Wallets (CLI)

```sh
# Check format ("sqlite" or "bdb") and descriptor mode of the loaded wallet
defcoin-cli getwalletinfo

# Create a default SQLite descriptor wallet
defcoin-cli createwallet "main-sql"

# Explicitly create a legacy BDB wallet (descriptors=false)
defcoin-cli createwallet "legacy-bdb" false false "" false false

# List and load wallets
defcoin-cli listwallets
defcoin-cli loadwallet "main-sql"
```

Nu does **not** silently convert existing legacy BDB `wallet.dat` files to
SQLite. Legacy wallets can contain labels, imported keys, watch-only entries,
encryption state, and transaction metadata, so keep a verified backup before
performing any manual migration between wallet types.

See [address-types.md](address-types.md) and [descriptors.md](descriptors.md)
for address and descriptor details.

## BIP39 Recovery Phrases And Paper Wallets In Nu

Defcoin Core Nu adds English BIP39 recovery and paper-wallet workflows under
the **Wallet** view:

### Creating A Wallet With A Recovery Phrase

- **Create Wallet with Recovery Phrase...** generates a 12-word English BIP39
  phrase, requires word confirmation, creates a blank wallet, and initializes
  a Core HD seed from the derived key material.
- Write the phrase down offline and verify it before funding. Nu holds the
  phrase only in active dialog state and never writes it to settings, debug
  logs, or disk.

### Restoring From A Recovery Phrase

- **Restore Wallet from Recovery Phrase...** accepts standard 12, 15, 18, 21,
  or 24-word English BIP39 phrases and validates word membership and checksum
  before enabling restore.
- **`Nu/Core HD` mode:** Restores phrases created by Defcoin Core Nu.
- **`Advanced external scan` mode:** Derives preview addresses from selected
  BIP39/BIP32 paths — including the Coinomi / Ian Coleman Defcoin BIP44 preset
  (`m/44'/1337'/0'/0/*`) — and imports a bounded range into a new wallet only
  after user review.
- **WIF prefix note (`Q...` vs `T...`):** Defcoin v1.0.0+ uses WIF prefix
  `0xb0` (`T...` compressed), whereas Defcoin v0.22 and Ian Coleman's Defcoin
  entry use `0x9e` (`Q...` compressed). Both derive the same `D...` address;
  Nu's recovery UI displays this distinction when comparing legacy keys.

### Paper Wallets In Nu

- Nu's Paper Wallet tab generates printable keypairs in memory only while the
  tab remains open.
- Leaving the Paper Wallet tab clears the generated private keys from memory;
  Nu prompts for confirmation before discarding unprinted keys.
- Print and store paper wallets securely before funding them, and never paste
  private keys into public issues or logs.

## Upgrading From Defcoin 1.x (`mspicer/defcoin`)

Defcoin Core Nu preserves compatibility with the historical Defcoin chain,
default data directory, and legacy BDB `wallet.dat` files. Follow this
checklist when upgrading from Defcoin 1.0.x:

1. **Shut down the old client cleanly** (`defcoin-cli stop` or quit the old
   GUI) and verify the process has exited.
2. **Back up your existing files** to a separate drive or archive before
   launching the new version:
   - `wallet.dat` (and any files in `wallets/`)
   - `defcoin.conf`
3. **Review `defcoin.conf`:** Remove obsolete flags if present, and confirm
   whether you want `acceptlegacymagic=1` (default in `defcoind`) and
   `onlydefcoinua=1` (default).
4. **Launch Defcoin Core Nu or `defcoind`** against the existing data
   directory. Verify the wallet loads and check `getwalletinfo` and
   `getblockchaininfo`.
5. **Repair stripped post-SegWit blocks if needed:** If the upgraded datadir
   previously downloaded post-SegWit blocks (height `>= 903,168`) from
   non-witness peers, run a one-time witness block repair:
   - **Nu GUI:** **Settings > Network > Blockchain repair**
   - **Live RPC:** `defcoin-cli repairwitnessblockdata 903168`
   - **One-time startup flag:** `defcoind -repairwitnessfromheight=903168`
     (remove the flag after the repair startup finishes)
6. **Rescan if historical transactions are missing:** Witness repair fixes
   block data on disk and does not rescan wallet transactions. Once synced on
   an unpruned node, run:
   ```sh
   defcoin-cli rescanblockchain
   ```
   (or pass a starting block height if you know when the wallet was first used).
