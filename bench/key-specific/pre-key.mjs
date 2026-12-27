// SPDX-License-Identifier: MIT
import fs from 'node:fs'
import assert from 'node:assert/strict'
import {getBytes,hexlify,zeroPadValue} from 'ethers'
import {publicKeyToKron65} from './js/kronecker65.js'
export const template=JSON.parse(fs.readFileSync('pre.json','utf8'))
const Q=8380417n
export function precompose(raw){
 const key=Buffer.from(getBytes(raw))
 assert.equal(key.length,53824)
 for(let row=0;row<6;row++){
  const base=row*8960
  for(let i=0;i<256;i++){
   const scale=BigInt(template.scales[i]), p=base+31*i
   const x=BigInt('0x'+key.toString('hex',p,p+31))
   let y=0n
   for(let j=0n;j<5n;j++){
    const shift=49n*j
    const a=(x>>shift)&0x7fffffn
    assert(a<Q)
    y|=(a*scale%Q)<<shift
   }
   key.write(y.toString(16).padStart(62,'0'),p,31,'hex')
   const t=base+7936+32*(i>>3)+4*(7-(i&7))
   const v=BigInt(key.readUInt32BE(t))
   assert(v<Q)
   key.writeUInt32BE(Number((Q-v)*scale%Q),t)
  }
 }
 return key
}
export function compileRow(row){
 assert.equal(row.length,8960)
 const code=Buffer.from(template.prefix,'hex')
 for(const [dst,src,size] of template.patches){
  if(size===28)code.set(row.subarray(src,src+28),dst)
  else {
   assert.equal(size,11)
   code.set(row.subarray(src,src+3),dst)
   code.set(row.subarray(src+8,src+11),dst+8)
  }
 }
 assert.equal(code.length,18269)
 return hexlify(code)
}
export function compileKey(pk){
 const raw=getBytes(publicKeyToKron65(pk,31)), key=precompose(raw)
 return {raw,programs:Array.from({length:6},(_,i)=>compileRow(key.subarray(8960*i,8960*(i+1)))),tr:hexlify(key.subarray(-64)),key}
}
export function bindRoot({programs,tr},children){
 assert.equal(children.length,5)
 return programs[0]+children.map(a=>zeroPadValue(a,32).slice(2)).join('')+tr.slice(2)
}
