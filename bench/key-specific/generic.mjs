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
const limit=Number(process.env.COUNT||100)
const fork=process.argv[2]||'Bogota'
function batch(initial,items,nonce=0){
 save('alloc',initial)
 save('txs',items.map(([to,input],i)=>({to,input,gas:fork==='Bogota'&&!to?e.toQuantity(120000000):'0xfffffd',gasPrice:'0x2',nonce:e.toQuantity(nonce+i),value:'0x0',secretKey:sender.privateKey,v:'0x0',r:'0x0',s:'0x0'})))
 try {execFileSync(evm,['t8n','--state.fork',fork,'--state.reward','-1','--output.alloc','post.json','--trace','--trace.tracer','{fault:function(){},enter:function(){},exit:function(){},result:function(ctx){return {output:toHex(ctx.output),error:ctx.error,gas:ctx.gas,used:ctx.gasUsed}}}'],{cwd:dir,stdio:'pipe',maxBuffer:32000000})}
 catch(err){throw Error(String(err.stderr).slice(0,600))}
 const result=JSON.parse(file(dir+'/result.json'))
 if(result.rejected?.length)throw Error(JSON.stringify(result.rejected.slice(0,2)))
 assert.equal(result.receipts.length,items.length)
 const files=readdirSync(dir)
 const receipts=result.receipts.map((r,i)=>{
  const path=dir+'/'+files.find(x=>x.startsWith('trace-'+i+'-'))
  const t=JSON.parse(file(path)||"{}");rmSync(path)
  if(process.env.DEBUG)console.log(i,Number(r.status),Number(r.gasUsed),t.error,t.gas,t.used)
  if(!Number(r.status))throw Error('failed tx '+i+' '+t.error+' '+t.output?.slice(0,66))
  return {gas:Number(r.gasUsed),out:t.output,raw:r}
 })
 return {receipts,post:JSON.parse(file(dir+'/post.json'))}
}
const init='0x'+file('artifacts/generic.bin')+e.zeroPadValue(create(0),32).slice(2)
const shared=batch(genesis,[[null,'0x'+file('test/f1600_65_init.hex')],[null,init]])
const target=addr(12340)
shared.post[target]={balance:'0x0',nonce:'0x1',code:proxyCode,storage:{[slot]:e.zeroPadValue(create(1),32)}}
const samples=[]
const meter='5a5f5260205ff3'
shared.post[addr(12341)]={...shared.post[target],code:'0x'+meter}
shared.post[addr(12342)]={...shared.post[target],code:proxyCode.slice(0,-2)+meter}
for(let j=0;j<wallet.length;j+=5){
 const inputs=wallet.slice(j,j+5).map(({hash,sig,count})=>[target,abi.encodeFunctionData('verify',[vectors[count].blob,hash,sig])])
 const {receipts}=batch(shared.post,inputs,2)
 const probes=batch(shared.post,inputs.flatMap(([,data])=>[[addr(12341),data],[addr(12342),data]]),2).receipts
 receipts.forEach(({gas,out},i)=>{
  assert.equal(out,inputs[i][1].slice(0,10)+'00'.repeat(28))
  samples.push({count:j+i,bytes:e.getBytes(inputs[i][1]).length,receipt:gas,exec:Number(probes[2*i].out)-Number(probes[2*i+1].out)})
 })
}
console.log('Cold execution',samples.reduce((a,b)=>a+b.exec,0)/samples.length)
console.log(fork,samples[0],samples.reduce((a,b)=>a+b.receipt,0)/samples.length)
write('fast/logs/'+fork+'-generic.json',JSON.stringify({deploy:shared.receipts.map(x=>x.gas),samples},null,2))
