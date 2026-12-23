// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
// ML-DSA-65 key slabs for DFQ65G2: two contracts of two slabs (65,536-byte code).
import {slabCompiler, layout} from './key.mjs'

export const {compileKey, bindRoot} = slabCompiler(layout.wide)
