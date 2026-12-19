#!/bin/bash

# Configuration
CONTRACT_NAME="DeployDilithium65.s.sol"

PRIVATE_KEY=$1
PUB_KEY="0x9140286CDA95d59fa5f29ecb11dDe1F817999F9E"

API_KEY=$2
RPC="wss://ethereum-sepolia-rpc.publicnode.com"
# RPC="https://api.zan.top/arb-sepolia"

# Use DeployF1600Helper65.s.sol with --ffi for the packed helper.
# The shared legacy helper from DeployF1600Helper.s.sol is also supported.
#   export F1600_HELPER=0x...
# ZKNOX_dilithium65 pins the selected code hash at construction.
# The on-chain KAT check uses test/KAT/mldsa65_kat0.json.
# Export KAT_CHECK=false to skip it.
#
# Nothing is installed per key: the expanded key travels in the calldata of
# every verification (38,112 bytes), so the deployment is the verifier alone.
: "${F1600_HELPER:?set F1600_HELPER to the deployed Keccak-f[1600] helper address}"

# Deploy to network
echo "Deploying $CONTRACT_NAME with Forge..."
echo "RPC used: "$RPC
echo "balance:"

cast balance $PUB_KEY --rpc-url $RPC

forge script $CONTRACT_NAME \
--rpc-url $RPC \
--private-key $PRIVATE_KEY \
--broadcast \
--tc Script_Deploy_Dilithium65 \
--etherscan-api-key $API_KEY \
--verify \
--resume
