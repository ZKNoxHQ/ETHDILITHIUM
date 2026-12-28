// Copyright (C) 2026 - ZKNOX
// License: This software is licensed under MIT License
// FILE: js/test_execute_fork.js
// Description: end-to-end check of js/execute.js on a local fork of Sepolia
// (issue #41). Runs execute.js, then asks the account it created to validate a
// user operation signed with both keys, as the EntryPoint does.
//   anvil --fork-url <sepolia_rpc_url>
//   node js/test_execute_fork.js [http://127.0.0.1:8545]
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { ethers } from 'ethers';
import { ml_dsa44 } from '@noble/post-quantum/ml-dsa.js';

const rpcUrl = process.argv[2] ?? 'http://127.0.0.1:8545';
// first default account of anvil, public and funded on the fork only
const ANVIL_KEY = '0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80';
// the two seeds of execute.js
const PRE_QUANTUM_SEED = '0x' + 'cafe'.repeat(16);
const POST_QUANTUM_SEED = '0x' + 'deadbeef'.repeat(8);
const ACCOUNT_ABI = [
  'function validateUserOp((address sender, uint256 nonce, bytes initCode, bytes callData, bytes32 accountGasLimits, uint256 preVerificationGas, bytes32 gasFees, bytes paymasterAndData, bytes signature) userOp, bytes32 userOpHash, uint256 missingAccountFunds) returns (uint256)',
];
const ENTRY_POINT = '0x0000000071727De22E5E9d8BAf0edAc6f37da032';

const provider = new ethers.JsonRpcProvider(rpcUrl);
// Refuse a live network: the transaction below must stay on the fork.
assert.match(await provider.send('web3_clientVersion', []), /^anvil/i, 'the RPC endpoint is not anvil');

const script = fileURLToPath(new URL('./execute.js', import.meta.url));
const output = execFileSync(process.execPath, [script, ANVIL_KEY, rpcUrl], { encoding: 'utf8' });
const address = output.match(/📍 ERC4337 Account: (0x[0-9a-fA-F]{40})/)?.[1];
assert.ok(address, `execute.js reported no account:\n${output}`);
assert.notEqual(await provider.getCode(address), '0x', 'no code at the reported address');

const hash = ethers.keccak256(ethers.toUtf8Bytes('ZKNOX execute.js user operation'));
const otherHash = ethers.keccak256(ethers.toUtf8Bytes('another user operation'));
const { secretKey } = ml_dsa44.keygen(ethers.getBytes(POST_QUANTUM_SEED));
const ecdsa = new ethers.SigningKey(PRE_QUANTUM_SEED).sign(hash).serialized;
const mldsa = (h) => ethers.hexlify(ml_dsa44.sign(ethers.getBytes(h), secretKey, { extraEntropy: false }));

const account = new ethers.Contract(address, ACCOUNT_ABI, provider);
async function validate(mldsaSignature) {
  const signature = ethers.AbiCoder.defaultAbiCoder().encode(['bytes', 'bytes'], [ecdsa, mldsaSignature]);
  const op = [address, 0, '0x', '0x', ethers.ZeroHash, 0, ethers.ZeroHash, '0x', signature];
  return account.validateUserOp.staticCall(op, hash, 0, { from: ENTRY_POINT });
}

assert.equal(await validate(mldsa(hash)), 0n, 'valid signatures rejected');
assert.equal(await validate(mldsa(otherHash)), 1n, 'ML-DSA signature of another hash accepted');
console.log(`account ${address}: valid signatures accepted, wrong ML-DSA signature rejected`);
process.exit(0);
