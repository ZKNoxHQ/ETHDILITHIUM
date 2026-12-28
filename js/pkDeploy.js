import { ethers } from 'ethers';

export function preparePublicKeyForDeployment(A_hat_compact, trHex, t1_compact) {
    if (!trHex.startsWith('0x')) {
        throw new Error('tr must be a hex string starting with 0x');
    }
    
    const trBytes = ethers.getBytes(trHex);
    if (trBytes.length !== 64) {
        throw new Error(`tr must be exactly 64 bytes, got ${trBytes.length} bytes`);
    }
    
    
    // Convert all BigInt values to strings for proper encoding
    const A_hat_stringified = A_hat_compact.map(row => 
        row.map(col => 
            col.map(val => val.toString())
        )
    );
    
    const t1_stringified = t1_compact.map(row => 
        row.map(val => val.toString())
    );
    
    // Encode each component as bytes
    const abiCoder = ethers.AbiCoder.defaultAbiCoder();
    const aHatEncoded = abiCoder.encode(["uint256[][][]"], [A_hat_stringified]);
    const t1Encoded = abiCoder.encode(["uint256[][]"], [t1_stringified]);
    
    // Combine all three into single bytes parameter
    // Pass trBytes directly (not trHex) to avoid double encoding
    const publicKeyData = abiCoder.encode(
        ["bytes", "bytes", "bytes"],
        [aHatEncoded, trBytes, t1Encoded]
    );
    
    return publicKeyData;
}
