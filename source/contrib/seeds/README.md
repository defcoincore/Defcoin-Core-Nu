# Defcoin fixed seeds

Core uses the fixed endpoints in [chainparamsseeds.h](../../src/chainparamsseeds.h)
when DNS seeds and the saved peer list provide too few peers. The mainnet DNS
hostnames live in [chainparams.cpp](../../src/chainparams.cpp). Updating those
names does not require regenerating the fixed endpoints.

The bundled `nodes_main.txt`, `nodes_test.txt` and `makeseeds.py` are legacy
Litecoin inputs. The filter selects Litecoin clients and the sample lists use
Litecoin ports. Use a fresh directory with verified Defcoin endpoints instead.

## Review a fixed-seed update

1. Create an empty directory outside the checkout. In it, create
   `nodes_main.txt` with one confirmed Defcoin mainnet endpoint per line.
   Use `address:1337` for IPv4 and `[address]:1337` for IPv6. Check that each
   peer serves Defcoin mainnet on that port before including it. A DNS answer
   alone does not establish that a peer is reachable.
2. Create an empty `nodes_test.txt` in the same directory. Defcoin currently
   has no fixed testnet seeds.
3. From `source/contrib/seeds`, run the following with Python 3. Replace
   `/path/to/verified-seeds` with your directory.

   ```sh
   seed_dir=/path/to/verified-seeds
   python3 generate-seeds.py "$seed_dir" > "$seed_dir/candidate.h"
   diff -u ../../src/chainparamsseeds.h "$seed_dir/candidate.h"
   ```

4. Review the generated `chainparams_seed_main` entries against the verified
   endpoints. Copy only the approved byte rows into `chainparamsseeds.h`,
   retaining its Defcoin comments and empty testnet array. Check the diff
   and build Core before publishing the change.

The generator serializes addresses and ports as BIP155 records. It does not
verify the network, service flags or reachability of a peer.
