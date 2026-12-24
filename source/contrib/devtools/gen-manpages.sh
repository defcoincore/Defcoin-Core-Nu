#!/usr/bin/env bash
# Copyright (c) 2016-2019 The Bitcoin Core developers
# Distributed under the MIT software license, see the accompanying
# file COPYING or http://www.opensource.org/licenses/mit-license.php.

export LC_ALL=C
TOPDIR=${TOPDIR:-$(git rev-parse --show-toplevel)}
if [ -d "$TOPDIR/source/src" ]; then
  BUILDDIR=${BUILDDIR:-$TOPDIR/source}
  MANDIR=${MANDIR:-$TOPDIR/source/doc/man}
else
  BUILDDIR=${BUILDDIR:-$TOPDIR}
  MANDIR=${MANDIR:-$TOPDIR/doc/man}
fi

BINDIR=${BINDIR:-$BUILDDIR/src}

DEFCOIND=${DEFCOIND:-$BINDIR/defcoind}
DEFCOINCLI=${DEFCOINCLI:-$BINDIR/defcoin-cli}
DEFCOINTX=${DEFCOINTX:-$BINDIR/defcoin-tx}
WALLET_TOOL=${WALLET_TOOL:-$BINDIR/defcoin-wallet}
DEFCOINQT=${DEFCOINQT:-$BINDIR/qt/defcoin-qt}

[ ! -x $DEFCOIND ] && echo "$DEFCOIND not found or not executable." && exit 1

# Extract the version token after "version " (works for both "Defcoin Core" and "Defcoin Core Nu").
RAW_VER="$($DEFCOINCLI --version | head -n1 | sed -n 's/.*version //p')"
DTCVER=("${RAW_VER%%-*}" "${RAW_VER#*-}")
[ "${DTCVER[0]}" = "${DTCVER[1]}" ] && DTCVER[1]=""

# Create a footer file with copyright content.
# This gets autodetected fine for defcoind if --version-string is not set,
# but has different outcomes for defcoin-qt and defcoin-cli.
echo "[COPYRIGHT]" > footer.h2m
$DEFCOIND --version | sed -n '1!p' >> footer.h2m

for cmd in $DEFCOIND $DEFCOINCLI $DEFCOINTX $WALLET_TOOL $DEFCOINQT; do
  cmdname="${cmd##*/}"
  help2man -N --version-string="${RAW_VER}" --include=footer.h2m -o "${MANDIR}/${cmdname}.1" "${cmd}"
done

rm -f footer.h2m
