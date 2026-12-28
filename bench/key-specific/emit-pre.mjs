// SPDX-License-Identifier: MIT
// node emit-pre.mjs public.hex OUTPUT_DIR [address1 address2 address3 address4 address5]
import fs from 'node:fs'
import {getBytes,getAddress,keccak256,toBeHex} from 'ethers'
import {compileKey,bindRoot} from './pre-key.mjs'
const [input,directory,...children]=process.argv.slice(2)
if(!input||!directory||![0,5].includes(children.length))throw Error('Usage: node emit-pre.mjs public.hex OUTPUT_DIR [address1 address2 address3 address4 address5]')
const pk=getBytes('0x'+fs.readFileSync(input,'utf8').trim().replace(/^0x/,''))
if(pk.length!==1952)throw Error('Expected 1952-byte FIPS 204 public key')
const compiled=compileKey(pk)
const addresses=children.map(getAddress)
if(addresses.length && (new Set(addresses).size!==5||addresses.some(x=>!BigInt(x))))throw Error('Provide five distinct nonzero addresses')
fs.mkdirSync(directory,{recursive:true})
const manifest={pkHash:keccak256(pk),addresses,runtimeHashes:{}}
for(const j of [1,2,3,4,5,0]){
 if(!j&&!addresses.length)continue
 const runtime=j?compiled.programs[j]:bindRoot(compiled,addresses)
 const size=(runtime.length-2)/2
 if(size>24576)throw Error('Runtime too large')
 const creation='0x61'+toBeHex(size,2).slice(2)+'80600a5f395ff3'+runtime.slice(2)
 manifest.runtimeHashes[j]=keccak256(runtime)
 for(const [kind,bytes] of Object.entries({runtime,creation}))fs.writeFileSync(directory+'/row'+j+'.'+kind+'.hex',bytes+'\n')
}
fs.writeFileSync(directory+'/manifest.json',JSON.stringify(manifest,null,2))
