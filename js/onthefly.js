#!/usr/bin/env node
// Copyright (C) 2026 - ZKNOX
// License: This software is licensed under MIT License
// FILE: js/onthefly.js
// Description: one fresh ML-DSA key pair and signature per call, for the
// on-the-fly Solidity tests (test/onthefly.t.sol, through vm.ffi):
//
//   node js/onthefly.js <44|65|87> [--seed hex32] [--msg hex] [--ctx hex]
//
// Key generation and signing are @noble/post-quantum's (js/mldsa{44,65,87}.js).
// The seed and the message are drawn at random when they are not given, the
// context is empty by default, and signing is hedged (fresh randomness), so
// two calls never return the same vector. The signature is checked off-chain
// before it is printed.
//
// Output, on stdout: the ABI encoding, in hex, of
//   (bytes key, bytes message, bytes context, bytes signature)
// where `key` is the expanded public key the verifier takes in its calldata.
import { randomBytes } from 'crypto';
import { ethers } from 'ethers';
import * as m44 from './mldsa44.js';
import * as m65 from './mldsa65.js';
import * as m87 from './mldsa87.js';

const SETS = {
  44: { lib: m44, blob: m44.publicKeyToBlob44 },
  65: { lib: m65, blob: m65.publicKeyToBlob65 },
  87: { lib: m87, blob: m87.publicKeyToBlob87 },
};

const [set, ...rest] = process.argv.slice(2);
const entry = SETS[set];
const opt = {};
for (let i = 0; i < rest.length; i += 2) {
  if (!['--seed', '--msg', '--ctx'].includes(rest[i]) || rest[i + 1] === undefined) opt.bad = true;
  opt[rest[i].slice(2)] = rest[i + 1];
}
if (!entry || opt.bad) {
  console.error('usage: node js/onthefly.js <44|65|87> [--seed hex32] [--msg hex] [--ctx hex]');
  process.exit(1);
}
const { lib, blob } = entry;

const seed = opt.seed !== undefined ? lib.hexToBytes(opt.seed) : new Uint8Array(randomBytes(32));
if (seed.length !== 32) throw new Error('seed must be 32 bytes');
// a random message of 1 to 256 bytes
const msg = opt.msg !== undefined ? lib.hexToBytes(opt.msg) : new Uint8Array(randomBytes(1 + randomBytes(1)[0]));
const ctx = opt.ctx !== undefined ? lib.hexToBytes(opt.ctx) : new Uint8Array(0);

const { publicKey, secretKey } = lib.keygen(seed);
const sig = lib.sign(msg, secretKey, { context: ctx, deterministic: false });
if (!lib.verify(sig, msg, publicKey, ctx)) throw new Error('off-chain verification of the fresh signature failed');

process.stdout.write(
  ethers.AbiCoder.defaultAbiCoder().encode(['bytes', 'bytes', 'bytes', 'bytes'], [blob(publicKey), msg, ctx, sig])
);
