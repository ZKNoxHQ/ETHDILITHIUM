#!/usr/bin/env bash
# Full packed rows against the retained Solidity implementation on all three levels.
set -euo pipefail
cd "$(dirname "$0")/../.."
forge test --match-contract '^(ArithmeticKernels(44|65|87)Test|CalldataHint(44|65|87)Test|ZDecoderDiffTest|RefillTest65|PhaseHintTest|Oracle(W1Boundary|ZDecoder|Hints|SampleInBall|E2E)(44|65|87)Test|NobleChallenge(44|65|87)Test)$' \
   --fuzz-runs 2048 --fuzz-seed 0x364ea66045d4f9aa6cbbcc0b415f25476f0ff628d6267b0e8c52190c928f51f4 -vv
