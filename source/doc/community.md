# Defcoin Community And Verified Project Links

This directory lists verified Defcoin Core Nu project resources, DNS seeds,
block explorers, mining pools, and reference repositories confirmed in this
codebase.

## Official Repository, Releases, And Support

- **GitHub organization:** https://github.com/DefcoinCore
- **Defcoin Core Nu source repository:** https://github.com/DefcoinCore/Defcoin-Core-Nu
- **Releases and checksums:** https://github.com/DefcoinCore/Defcoin-Core-Nu/releases
- **Issue tracker (bugs, support, and discussion):** https://github.com/DefcoinCore/Defcoin-Core-Nu/issues
- **Security vulnerability reporting:** See [SECURITY.md](../../.github/SECURITY.md).
  Report suspected security vulnerabilities privately to the project
  maintainers before opening a public issue. Never post private keys, recovery
  phrases, wallet passphrases, RPC cookies, or wallet files in GitHub issues.

## Active Community And Project Websites

- **Defcoin.io (home page and faucet):** https://defcoin.io/
  - Block explorer: https://explorer.defcoin.io/
  - Network monitor: https://network.defcoin.io/
  - Wiki: https://wiki.defcoin.io/
  - Solo mining pool: https://pool.defcoin.io/
- **DC903 Defcoin portal (explorer, P2Pool, history, tools):** https://defcoin.dc903.org/
- **Defcoin.fun (DC206 / Black Lodge Research):** https://defcoin.fun/
- **Defcoin.host (P2Pool hub):** https://defcoin.host/
- **Reddit community:** https://www.reddit.com/r/defcoin/

> **Offline / historical domains (verified inactive as of December 2026):**
> `defcoin.org` is parked; `defcoin-ng.org` web hosting is unreachable (though
> `seed.defcoin-ng.org` DNS still resolves); `defcoinstats.com` serves archival
> stats only. For consensus parameters such as the 120-second target block
> spacing, `source/src/chainparams.cpp` in this repository is authoritative.

## Mainnet DNS Seeds

Configured in `source/src/chainparams.cpp` (with fixed-seed fallbacks in
`source/src/chainparamsseeds.h`):

- **Live resolving seeds (verified December 2026):**
  - `seed.defcoin.mikej.tech`
  - `seed.defcoin.dc903.org`
  - `seed.defcoin-ng.org`
- **Configured but currently `NXDOMAIN` (as of December 2026):**
  - `seed.defcoin.io`
  - `seed.defcoincore.org`

Testnet currently has no configured DNS seeds; connect to testnet peers
manually with `-addnode=<ip>:31337` (see [TESTNET_GUIDE.md](TESTNET_GUIDE.md)).

## Block Explorers Configured In Nu

Defcoin Core Nu ships external block-explorer presets in **Settings** (links
open in the system browser) and also supports custom `http://` or `https://`
URL templates containing `%s`:

| Explorer | Transaction URL Template | Address URL Template |
| --- | --- | --- |
| DC903 Explorer | `https://defcoin.dc903.org/explorer/tx/%s` | `https://defcoin.dc903.org/explorer/address/%s` |
| `explorer.defcoin.fun` | `https://explorer.defcoin.fun/tx/%s` | `https://explorer.defcoin.fun/address/%s` |

## Mining Pools And Miner References Configured In Nu

Defcoin Core Nu's **Mining** view configures external Scrypt miners (miners are
not bundled) with the following verified community presets:

| Preset Name | Pool Software | Stratum Endpoint | Web Reference |
| --- | --- | --- | --- |
| DC903 | P2Pool | `stratum+tcp://defcoin.dc903.org:13372` | https://defcoin.dc903.org/pool |
| `pool.defcoin.fun` | UNOMP | `stratum+tcp://pool.defcoin.fun:3333` | https://pool.defcoin.fun/ |
| `usb.defcoin.host:13371` | P2Pool | `stratum+tcp://135.148.43.188:13371` | https://defcoin.host/ |
| `asic.defcoin.host:13372` | P2Pool | `stratum+tcp://135.148.43.189:13372` | https://defcoin.host/ |
| Defcoin.io Solo Mining | Stratum | `stratum+tcp://pool.defcoin.io:4044` | https://pool.defcoin.io/ |

External Scrypt CPU miner referenced by Nu's Mining view:

- `cpuminer-opt` (upstream): https://github.com/JayDDee/cpuminer-opt

See [mining-pools.md](mining-pools.md) for pool operator consensus and
`getblocktemplate` requirements.

## Ecosystem And Historical Reference Repositories

- **Historical Defcoin v0.8.6.2 / v1.0.x reference tree:** https://github.com/mspicer/Defcoin
- **Defcoin Core v1.0.2 reference tree:** https://github.com/packetloss404/Defcoin
- **Defcoin Node Docker:** https://github.com/defcoin-ng/defcoin-node-docker
- **Defcoin P2Pool references:** https://github.com/charlesrocket/p2pool-defcoin and https://github.com/hellbyte/p2pool-defcoin
- **Historical mobile wallets:** https://github.com/jjculber/defcoin-wallet (Android) and https://github.com/mperklin/beerwallet (iOS)
- **Upstream base projects:** https://github.com/litecoin-project/litecoin (Litecoin Core) and https://github.com/bitcoin/bitcoin (Bitcoin Core)

## Contributing

Practical ways to help maintain the Defcoin network and Defcoin Core Nu:

- Run a synced full node (port `1337`) or help maintain a seed or P2Pool node.
- Test release candidates on mainnet, `-testnet`, and `-regtest`, and report
  reproducible issues on GitHub.
- Improve operator, wallet, and developer documentation or submit focused code
  pull requests.

See [defcoin-core-nu-goals.md](../src/qt/nu/docs/defcoin-core-nu-goals.md) and
[license-and-attribution-notices.md](license-and-attribution-notices.md) for
project goals, license boundaries, and attribution notices.
