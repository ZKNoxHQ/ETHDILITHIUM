import {
  readFileSync as read,
  writeFileSync as write,
  mkdtempSync,
  rmSync,
  readdirSync,
} from "node:fs";
import { tmpdir } from "node:os";
import { execFileSync } from "node:child_process";
import assert from "node:assert/strict";
import * as e from 'ethers'
import {compileKey,bindRoot} from './pre-key.mjs'
const file=p=>read(p,'utf8').trim()
const wallet=JSON.parse(file("out/inputs/65/wallet65.json")), vectors=JSON.parse(file("out/inputs/65/mldsa65_vectors.json")).vectors
const abi=new e.Interface(['function verify(bytes,bytes32,bytes) view returns(bytes4)'])
const addr = (n) => e.toBeHex(n, 20),
  sender = new e.Wallet(e.id("local t8n public fixture only"));
const env = {
  currentCoinbase: addr(888),
  currentNumber: "0x10",
  currentTimestamp: "0x123456",
  currentGasLimit: "0x3b9aca00",
  currentBaseFee: "0x1",
  currentRandom: e.ZeroHash,
  withdrawals: [],
  currentExcessBlobGas: "0x0",
  parentBeaconBlockRoot: e.ZeroHash,
  parentTimestamp: "0x12344a",
  parentGasLimit: "0x3b9aca00",
  parentGasUsed: "0x100000",
};
const evm = process.env.EVM || "evm";
console.log(execFileSync(evm, ["--version"], { encoding: "utf8" }).trim());
// Empty system queues for t8n block finalization. No calls from the verifier.
let state = { [sender.address]: { balance: "0x1000000000000000000000000" } };
for (const a of [
  "0x00001d225e8c1148b8f9C412a514727f9808ee20",
  "0x0000A087e18201ADFAb5f03b33Cb571F7E158344",
  "0x000064D678505ad48F8cCb093BC65613800E8282",
  "0x0000bFF46984e3725691FA540a8C7589300D8282",
  "0x00000961Ef480Eb55e80D19ad83579A64c007002",
  "0x0000BBdDc7CE488642fb579F8B00f3a590007251",
])
  state[a] = { code: "0x00", balance: "0x0" };
const dir = mkdtempSync(tmpdir() + "/ntt65-");
process.on("exit", () => rmSync(dir, { recursive: true, force: true }));
const save = (name, x) => write(dir + "/" + name + ".json", JSON.stringify(x));
save("env", env);
const genesis=state
const slot=e.toBeHex(BigInt(e.id('eip1967.proxy.implementation'))-1n,32)
const proxyCode='0x365f5f375f5f365f7f'+slot.slice(2)+'545af43d5f5f3e6036573d5ffd5b3d5ff3'
const create=nonce=>e.getCreateAddress({from:sender.address,nonce})
const limit=1
const fork=process.argv[2]||'Bogota'
function batch(initial,items,nonce=0){
 save('alloc',initial)
 save('txs',items.map(([to,input],i)=>({to,input,gas:fork==='Bogota'&&!to?e.toQuantity(120000000):'0xfffffd',gasPrice:'0x2',nonce:e.toQuantity(nonce+i),value:'0x0',secretKey:sender.privateKey,v:'0x0',r:'0x0',s:'0x0'})))
 try {execFileSync(evm,['t8n','--state.fork',fork,'--state.reward','-1','--output.alloc','post.json','--trace','--trace.tracer','{stack:[],rows:[],fault:function(){},enter:function(f){this.stack.push(this.rows.length);this.rows.push([toHex(f.getTo()),f.getInput().length])},exit:function(f){this.rows[this.stack.pop()].push(f.getGasUsed())},result:function(ctx){return {calls:this.rows,output:toHex(ctx.output),error:ctx.error,gas:ctx.gas,used:ctx.gasUsed}}}'],{cwd:dir,stdio:'pipe',maxBuffer:32000000})}
 catch(err){throw Error(String(err.stderr).slice(0,600))}
 const result=JSON.parse(file(dir+'/result.json'))
 if(result.rejected?.length)throw Error(JSON.stringify(result.rejected.slice(0,2)))
 assert.equal(result.receipts.length,items.length)
 const files=readdirSync(dir)
 const receipts=result.receipts.map((r,i)=>{
  const path=dir+'/'+files.find(x=>x.startsWith('trace-'+i+'-'))
  const t=JSON.parse(file(path)||"{}");rmSync(path)
  if(t.calls?.length===24 || (t.calls?.length>20 && items[0][0]))console.log('nested',i,JSON.stringify(t.calls))
  if(process.env.DEBUG)console.log(i,Number(r.status),Number(r.gasUsed),t.error,t.gas,t.used)
  if(!Number(r.status))throw Error('failed tx '+i+' '+t.error+' '+t.output?.slice(0,66))
  return {gas:Number(r.gasUsed),out:t.output,raw:r}
 })
 return {receipts,post:JSON.parse(file(dir+'/post.json'))}
}
const names=['DF','reuse','DFX']
const impl=i=>'0x'+file('artifacts/'+(i==='reuse'?'DFX':i)+'.bin')+e.zeroPadValue(create(i==='DFX'?1:0),32).slice(2)
const shared=batch(genesis,[[null,'0x'+file('test/f1600_65_init.hex')],[null,'0x'+file('fast/f1600_65_init.hex')],...names.map(n=>[null,impl(n)])])
console.log('deploy',shared.receipts.map(t=>t.gas))
void('fast/logs/'+fork+'-shared.json',JSON.stringify(shared.receipts.map(x=>x.raw),null,2))
for(let m=0;m<5;m++){
 const code=shared.post[create(m).toLowerCase()].code
 if(m===1)assert.equal(code,'0x'+file('fast/f1600_65.hex'))
 console.log('runtime',m,(code.length-2)/2)
}
const samples=[]
for(let start=0;start<limit;start+=2){
 const inputs=[],roots=[],images=[]
 for(let i=start;i<Math.min(start+2,limit);i++){
  const compiled=compileKey(vectors[i].pk)
  const key=compiled.key.toString('hex')
  const add=hex=>{
   const a=create(5+inputs.length)
   const init='0x61'+e.toBeHex(hex.length/2,2).slice(2)+'80600a5f395ff3'+hex
   inputs.push([null,init]);images.push([a,'0x'+hex]);return a
  }
  const children=[1,2].map(j=>add('00'+key.slice(35840*j,35840*(j+1))))
  const k=add('00'+key.slice(0,35840)+children.map(a=>e.zeroPadValue(a,32).slice(2)).join('')+key.slice(-128))
  const rows=compiled.programs.slice(1).map(s=>add(s.slice(2)))
  const d=add(bindRoot(compiled,rows).slice(2))
  roots.push([d,d,d])
 }
 const installed=batch(shared.post,inputs,5)
 const byAddress=Object.fromEntries(Object.entries(installed.post).map(([a,b])=>[a.toLowerCase(),b]))
 for(const [a,code] of images)assert.equal(byAddress[a.toLowerCase()].code,code)
 const calls=[],rows=[]
 roots.forEach((root,j)=>{
  const {count,hash,sig}=wallet[start+j]
  const data=abi.encodeFunctionData('verify',['0x',hash,sig])
  const cost=e.getBytes(data).reduce((s,b)=>s+(b?16:4),0)
  const row={count}
  const deltas=installed.receipts.slice(j*9,j*9+9).map(r=>r.gas)
  row.Kinstall=deltas.slice(0,3).reduce((a,b)=>a+b)
  row.Dinstall=deltas.slice(3).reduce((a,b)=>a+b)
  if(!count)void('fast/logs/'+fork+'-key0.json',JSON.stringify(installed.receipts.slice(0,9).map(x=>x.raw),null,2))
  names.forEach((name,m)=>{
   const a=addr(12340+calls.length)
   installed.post[a]={balance:'0x0',nonce:'0x1',code:proxyCode,storage:{[slot]:e.zeroPadValue(create(m+2),32),[e.ZeroHash]:e.zeroPadValue(root[m],32)}}
   calls.push([a,data])
  })
  rows.push({row,cost})
 })
 const got=batch(installed.post,calls,5+inputs.length)
 const neg=calls.map(([a,data],i)=>{
  const {hash,sig}=wallet[start+(Math.floor(i/3))]
  return [a,abi.encodeFunctionData('verify',['0x',e.toBeHex(BigInt(hash)^1n,32),sig])]
 })
 const bad=batch(installed.post,neg,5+inputs.length)
 assert(bad.receipts.every(t=>t.out==='0xffffffff'+'00'.repeat(28)))
 rows.forEach(({row,cost},j)=>{
  names.forEach((name,m)=>{
   const t=got.receipts[j*3+m]
   assert.equal(t.out,calls[j*3+m][1].slice(0,10)+'00'.repeat(28))
   row[name+'Receipt']=t.gas
   row[name+'Exec']=t.gas-cost-(fork==='Osaka'?21000:15000)
   if(!row.count)void('fast/logs/'+fork+'-'+name+'.json',JSON.stringify(t.raw,null,2))
  })
  samples.push(row)
 })
 console.log(fork,samples.length,samples.length<=5?samples[0]:'')
 void('fast/logs/'+fork+'.json',JSON.stringify(samples,null,2))
}
