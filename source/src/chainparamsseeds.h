#ifndef BITCOIN_CHAINPARAMSSEEDS_H
#define BITCOIN_CHAINPARAMSSEEDS_H
/**
 * List of fixed seed nodes for the Defcoin network.
 *
 * Each line contains a BIP155 serialized (networkID, addr, port) tuple.
 * These are used as a small-network fallback when DNS seeds and peers.dat do
 * not provide enough usable Defcoin peers.
 */
static const uint8_t chainparams_seed_main[] = {
    // seed.defcoin.mikej.tech
    // 50.116.19.40:1337
    0x01,0x04,0x32,0x74,0x13,0x28,0x05,0x39,

    // seed.defcoin.io
    // 23.155.40.115:1337
    0x01,0x04,0x17,0x9b,0x28,0x73,0x05,0x39,
};

static const uint8_t chainparams_seed_test[] = {
};
#endif // BITCOIN_CHAINPARAMSSEEDS_H
