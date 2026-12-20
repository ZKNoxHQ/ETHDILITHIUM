#!/usr/bin/env bash
# Fast integration checks for the three verifier levels. Run from the repo root.
set -euo pipefail

export FOUNDRY_PROFILE=default
forge fmt --check
forge test --match-contract '^(KATDilithium(65|87)?Test|ArithmeticKernels(44|65|87)Test|CalldataHint(44|65|87)Test|ZDecoderDiffTest|NobleChallenge(44|65|87)Test|Oracle(W1Boundary|ZDecoder|Hints|SampleInBall|SampleInBallStream|E2E|ChallengeStream|HintFrame|ResponseRows)(44|65|87)Test|HelperMatrix(E2E(44|65|87)|Shake)Test|VerifyInternalDirty(44|65|87)Test)$' -vv
