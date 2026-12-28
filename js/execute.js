import { ethers } from 'ethers';
import { ml_dsa44 } from '@noble/post-quantum/ml-dsa.js';
import { expandPublicKey } from './utils_mldsa.js';
import { preparePublicKeyForDeployment } from './pkDeploy.js';
import { deployERC4337Account } from './accountDeploy.js';

function hexToU8(hex) {
  if (hex.startsWith("0x")) hex = hex.slice(2);
  if (hex.length !== 64) {
    throw new Error("Seed must be 32 bytes (64 hex chars)");
  }
  return Uint8Array.from(
    hex.match(/.{2}/g).map(b => parseInt(b, 16))
  );
}

// ML-DSA-44 + ECDSA (secp256k1) account factory of Kohaku on Sepolia, `mldsa_k1` in
// https://github.com/ethereum/kohaku/blob/master/packages/pq-account/deployments/deployments.json
const FACTORY_ADDRESS = "0xF45104FCfBB9233cEa6D516d71ba57F6961B8C2e";
const DEFAULT_RPC_URL = "https://eth-sepolia-testnet.api.pocket.network";

async function main() {
    const privateKey = process.argv[2];
    const providerUrl = process.argv[3] ?? DEFAULT_RPC_URL;
    
    // seeds
    const prequantum_seed = "0xcafecafecafecafecafecafecafecafecafecafecafecafecafecafecafecafe";
    const postquantum_seed = "0xdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeefdeadbeef";
    
    // prequantum pubkey
    const preQuantumPubKey = new ethers.Wallet(prequantum_seed).address;
    
    // postquantum pubkey
    const { publicKey, _ } = ml_dsa44.keygen(hexToU8(postquantum_seed));
    // expanded key as the verifier reads it: A_hat = ExpandA(rho),
    // t1 = NTT(t1 * 2^13), tr = SHAKE256(pk, 64) (see utils_mldsa.js)
    const { aHat: A_hat_compact, t1Hat: t1_compact, tr } = expandPublicKey(publicKey);
    const trHex = "0x" + Buffer.from(tr).toString("hex");

    console.log("🔍 Structure check:");
    console.log("A_hat_compact dimensions:", A_hat_compact.length, "×", A_hat_compact[0]?.length, "×", A_hat_compact[0]?.[0]?.length);
    console.log("t1_compact dimensions:", t1_compact.length, "×", t1_compact[0]?.length);

    console.log("\n🚀 Starting full deployment process...");

    const publicKeyData = preparePublicKeyForDeployment(A_hat_compact, trHex, t1_compact);

    // The account hands the expanded key to setKey of its verifier, which stores
    // it with SSTORE2: no separate key contract to deploy (issue #41)
    console.log("\n" + "=".repeat(60));
    console.log("Deploying ERC4337 Account...");
    const accountResult = await deployERC4337Account(
        FACTORY_ADDRESS,
        preQuantumPubKey,
        publicKeyData,
        providerUrl,
        privateKey
    );
    
    if (accountResult.success) {
        console.log("\n" + "=".repeat(60));
        console.log("🎉 FULL DEPLOYMENT COMPLETE!");
        console.log("=".repeat(60));
        console.log("📍 ERC4337 Account:", accountResult.address);
        console.log("=".repeat(60));
    } else {
        console.error("❌ Account deployment failed");
        process.exit(1);
    }
}

main().catch(console.error);
