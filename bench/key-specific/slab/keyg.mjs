// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
// ML-DSA-65 key slabs for DFQ65G2: two contracts of two slabs (65,536-byte code).
// compiler(level) also gives the key contracts of 44 and 87 under that limit.
import {slabCompiler, layout, forFork} from './key.mjs'

export const {compileKey, bindRoot} = slabCompiler(layout.wide)
export const compiler = forFork('G', {compileKey, bindRoot})
