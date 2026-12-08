#!/usr/bin/env node
// Copyright (C) 2026 - ZKNOX
// License: This software is licensed under MIT License
// FILE: js/sign87.js
// Description: command-line front end of js/mldsa87.js (ML-DSA-87).
//
//   node js/sign87.js keygen [seedHex32]
//       -> {"publicKey", "secretKey"} (hex), random seed if none given
//   node js/sign87.js pubkey <secretKey>
//       -> the public key of a secret key
//   node js/sign87.js setkey <publicKeyHex>
//       -> {"setKeyData"} : the expanded key, 67,680 bytes, the `pk` argument
//          of ZKNOX_dilithium87.verify (setKey validates it and returns it)
//   node js/sign87.js sign <secretKey> <messageHex> [ctxHex] [--deterministic]
//       -> {"signature"} : 4627 bytes, hedged (fresh randomness, the FIPS 204
//          default) unless --deterministic (rnd = 0^32)
//   node js/sign87.js sign-hash <secretKey> <hash32Hex> [--deterministic]
//       -> the signature checked by verify(pk, bytes32 hash, signature)
//          (the 32-byte hash is the message, empty context), hedged by default
//   node js/sign87.js verify <publicKeyHex> <messageHex> <signatureHex> [ctxHex]
//       -> {"valid": true|false} (off-chain, FIPS 204 Alg. 3)
//
// <secretKey> is the hex key, or @<file> (a file holding the hex), or
// env:<NAME> (an environment variable holding it), so that the key need not
// appear on the command line, in the shell history or in the process list.
// Every hex argument is checked (an invalid digit is an error, not a zero byte).
import fs from 'fs';
import { keygen, sign, verify, hexToBytes, bytesToHex, expandPublicKey87, encodePublicKey87 } from './mldsa87.js';
import { ml_dsa87 } from '@noble/post-quantum/ml-dsa.js';

function out(o) {
  console.log(JSON.stringify(o, null, 2));
}

/** hex, @file or env:NAME -> bytes */
function secretKey(arg) {
  if (arg === undefined) throw new Error('missing secret key');
  if (arg.startsWith('@')) return hexToBytes(fs.readFileSync(arg.slice(1), 'utf8').trim());
  if (arg.startsWith('env:')) {
    const v = process.env[arg.slice(4)];
    if (v === undefined) throw new Error(`environment variable ${arg.slice(4)} is not set`);
    return hexToBytes(v.trim());
  }
  return hexToBytes(arg);
}

const [cmd, ...rawArgs] = process.argv.slice(2);
const deterministic = rawArgs.includes('--deterministic');
if (rawArgs.includes('--hedged')) throw new Error('--hedged is the default now; use --deterministic for rnd = 0^32');
const args = rawArgs.filter((x) => x !== '--deterministic');
switch (cmd) {
  case 'keygen': {
    const seed = args[0] ? hexToBytes(args[0]) : undefined;
    if (seed && seed.length !== 32) throw new Error('seed must be 32 bytes');
    const { publicKey, secretKey: sk } = keygen(seed);
    out({ publicKey: bytesToHex(publicKey), secretKey: bytesToHex(sk) });
    break;
  }
  case 'pubkey': {
    out({ publicKey: bytesToHex(ml_dsa87.getPublicKey(secretKey(args[0]))) });
    break;
  }
  case 'setkey': {
    out({ setKeyData: encodePublicKey87(expandPublicKey87(hexToBytes(args[0]))) });
    break;
  }
  case 'sign': {
    const sig = sign(hexToBytes(args[1]), secretKey(args[0]), {
      context: args[2] ? hexToBytes(args[2]) : new Uint8Array(0),
      deterministic,
    });
    out({ signature: bytesToHex(sig) });
    break;
  }
  case 'sign-hash': {
    const hash = hexToBytes(args[1]);
    if (hash.length !== 32) throw new Error('hash must be 32 bytes');
    out({ signature: bytesToHex(sign(hash, secretKey(args[0]), { deterministic })) });
    break;
  }
  case 'verify': {
    const ctx = args[3] ? hexToBytes(args[3]) : new Uint8Array(0);
    let valid;
    try {
      valid = verify(hexToBytes(args[2]), hexToBytes(args[1]), hexToBytes(args[0]), ctx);
    } catch (e) {
      valid = false;
    }
    out({ valid });
    break;
  }
  default:
    console.error('usage: node js/sign87.js keygen|pubkey|setkey|sign|sign-hash|verify ... (see the file header)');
    process.exit(1);
}
