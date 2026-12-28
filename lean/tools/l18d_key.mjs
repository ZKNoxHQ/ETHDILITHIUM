// SPDX-License-Identifier: MIT
// L18d: compile the key contracts of the G slab layout of ML-DSA-87 (DFQ87G3 / DFQ87G2) for one public key with
// ZKNOX's compiler slab/key4487.mjs (make('G')(87)). Usage: node tools/l18d_key.mjs <KSROOT> <pk hex>
// Prints a JSON object {programs: [hex, hex, hex], tr: hex}.
import path from 'node:path'
import {pathToFileURL} from 'node:url'
const [root, pk] = process.argv.slice(2)
const {make} = await import(pathToFileURL(path.join(root, 'slab/key4487.mjs')).href)
const c = make('G')(87)
const out = c.compile('0x' + pk)
console.log(JSON.stringify(out))
