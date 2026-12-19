#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 - ZKNOX
"""Render the constructor-only parts of the two verifiers."""
from pathlib import Path
from subprocess import run

root = Path(__file__).resolve().parents[1]
for level in (44, 87):
    suffix = "" if level == 44 else str(level)
    path = root / f"src/ZKNOX_dilithium{suffix}.sol"
    body = (root / f"verity/generated/image{level}.yul").read_text().rstrip()
    marker = "// BEGIN VERITY MATRIX CONSTRUCTOR"
    source = path.read_text().split(marker)[0].rstrip()
    source += f"""

{marker}
/// @dev Rebuild the first 56 dot-product blocks using a single template.
/// The intermediate seed and the final runtime each have a pinned digest.
function _matrixImage{level}() pure returns (bytes memory image) {{
    bytes memory seed = _inflate65(MATRIX{level}_SEED, MATRIX{level}_SEED_SIZE, MATRIX{level}_SEED_HASH);
    image = _imageBuffer65(MATRIX{level}_SIZE);
    assembly ("memory-safe") {{
{body}
    }}
    if (keccak256(image) != MATRIX{level}_HASH) revert HelperCallFailed();
}}
"""
    path.write_text(source)
    run(["forge", "fmt", str(path)], cwd=root, check=True)
