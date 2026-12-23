// Copyright (C) 2026 - ZKNOX
// SPDX-License-Identifier: MIT
// Whole-transaction gas harness for the ML-DSA verifiers (revm 43).
//
// The scenario names the rules: OSAKA, or AMSTERDAM for the Glamsterdam gas
// schedule that Hegota inherits (EIP-2780 intrinsic base, EIP-7976 floor of
// 64 gas per calldata byte, EIP-8037 state gas, EIP-8038 access costs,
// EIP-7954 code size). Derived from bench/key-specific/glam/ksbench of the
// keyspecific2 branch, with the floor and the pre-floor total reported
// separately so that a floor-bound receipt still shows its execution gas.
//
// Usage:
//   txbench run     scenario.json [out.json]  checks every return value and prints one
//                                             line per label; out.json gets every call
//   txbench profile scenario.json IDX out.json  call tree and per-pc gas of call IDX
//   txbench code    scenario.json             deployed runtimes of the creations
//
// Per call:
//   receipt  = gas charged to the sender (after the floor)
//   prefloor = intrinsic + execution, before the floor is applied
//   floor    = calldata floor of the transaction
//   exec     = prefloor - base - 4/16 gas per calldata byte
use revm::{
    context::{CfgEnv, Context, TxEnv},
    context_interface::result::{ExecutionResult, Output},
    database::{CacheDB, EmptyDB},
    inspector::Inspector,
    interpreter::{
        interpreter_types::Jumps, CallInputs, CallOutcome, CreateInputs, CreateOutcome,
        Interpreter, InterpreterTypes,
    },
    primitives::{hardfork::SpecId, Address, Bytes, TxKind, U256},
    state::{AccountInfo, Bytecode},
    ExecuteCommitEvm, InspectCommitEvm, MainBuilder, MainContext,
};
use serde::Deserialize;
use std::collections::HashMap;
use std::str::FromStr;

#[derive(Deserialize)]
struct Deploy {
    init: String,
    expect: String,
    #[serde(default)]
    label: String,
}
#[derive(Deserialize)]
struct Acct {
    addr: String,
    code: String,
    #[serde(default)]
    storage: Vec<(String, String)>,
}
#[derive(Deserialize)]
struct Call {
    to: String,
    data: String,
    expect: String,
    #[serde(default)]
    label: String,
    #[serde(default)]
    gas: u64,
}
#[derive(Deserialize)]
struct Scenario {
    sender: String,
    #[serde(default)]
    spec: String,
    #[serde(default)]
    deploy: Vec<Deploy>,
    #[serde(default)]
    accounts: Vec<Acct>,
    calls: Vec<Call>,
}

fn hx(s: &str) -> Vec<u8> {
    hex::decode(s.trim().trim_start_matches("0x")).expect("hex")
}
fn addr(s: &str) -> Address {
    Address::from_str(s).expect("addr")
}
fn u256(s: &str) -> U256 {
    U256::from_be_slice(&hx(s))
}

#[derive(Default)]
struct Frame {
    idx: usize,
    last_pc: Option<usize>,
    last_gas: u64,
    pending_child: u64,
}

#[derive(Default)]
struct Prof {
    frames: Vec<Frame>,
    // (frame index, pc) -> (gas, count)
    pcs: HashMap<(usize, usize), (u64, u64)>,
    // call tree rows: depth, to, input len, gas used
    calls: Vec<(usize, Address, usize, u64)>,
    stack: Vec<usize>,
    opcodes: HashMap<(usize, usize), u8>,
}

impl<CTX, INTR: InterpreterTypes> Inspector<CTX, INTR> for Prof
where
    INTR::Bytecode: Jumps,
{
    fn step(&mut self, interp: &mut Interpreter<INTR>, _ctx: &mut CTX) {
        let pc = interp.bytecode.pc();
        let op = interp.bytecode.opcode();
        let gas = interp.gas.remaining();
        let f = self.frames.last_mut().unwrap();
        if let Some(lp) = f.last_pc {
            let d = f.last_gas.saturating_sub(gas).saturating_sub(f.pending_child);
            let e = self.pcs.entry((f.idx, lp)).or_default();
            e.0 += d;
            e.1 += 1;
        }
        f.pending_child = 0;
        f.last_pc = Some(pc);
        f.last_gas = gas;
        self.opcodes.insert((f.idx, pc), op);
    }
    fn call(&mut self, _ctx: &mut CTX, inputs: &mut CallInputs) -> Option<CallOutcome> {
        let idx = self.calls.len();
        self.stack.push(idx);
        self.calls.push((self.frames.len(), inputs.bytecode_address, inputs.input.len(), inputs.gas_limit));
        self.frames.push(Frame { idx: idx + 1, ..Default::default() });
        None
    }
    fn call_end(&mut self, _ctx: &mut CTX, _inputs: &CallInputs, outcome: &mut CallOutcome) {
        let f = self.frames.pop().unwrap();
        let rem = outcome.result.gas.remaining();
        if let Some(lp) = f.last_pc {
            let d = f.last_gas.saturating_sub(rem).saturating_sub(f.pending_child);
            let e = self.pcs.entry((f.idx, lp)).or_default();
            e.0 += d;
            e.1 += 1;
        }
        let i = self.stack.pop().unwrap();
        let used = self.calls[i].3 - rem;
        self.calls[i].3 = used;
        if let Some(p) = self.frames.last_mut() {
            p.pending_child += used;
        }
    }
    fn create(&mut self, _ctx: &mut CTX, _inputs: &mut CreateInputs) -> Option<CreateOutcome> {
        None
    }
}

fn calldata_cost(d: &[u8]) -> u64 {
    d.iter().map(|&b| if b == 0 { 4 } else { 16 }).sum()
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let mode = args[1].as_str();
    let sc: Scenario = serde_json::from_str(&std::fs::read_to_string(&args[2]).unwrap()).unwrap();
    let spec = match sc.spec.as_str() {
        "AMSTERDAM" => SpecId::AMSTERDAM,
        "PRAGUE" => SpecId::PRAGUE,
        _ => SpecId::OSAKA,
    };
    // EIP-2780: a zero-value call to another account pays TX_BASE_COST and one cold access.
    let base: u64 = if spec == SpecId::AMSTERDAM { 15000 } else { 21000 };
    let sender = addr(&sc.sender);
    let mut db = CacheDB::<EmptyDB>::default();
    db.insert_account_info(
        sender,
        AccountInfo { balance: U256::from(10).pow(U256::from(30)), ..Default::default() },
    );
    let mut cfg = CfgEnv::new_with_spec(spec);
    cfg.disable_nonce_check = false;
    cfg.tx_gas_limit_cap = Some(u64::MAX);
    let ctx = Context::mainnet().with_db(db).with_cfg(cfg).modify_block_chained(|b| {
        b.gas_limit = 10_000_000_000;
        b.basefee = 1;
        b.number = U256::from(16);
        b.timestamp = U256::from(0x123456);
    });
    let mut evm = ctx.build_mainnet();
    for a in &sc.accounts {
        let code = Bytecode::new_raw(Bytes::from(hx(&a.code)));
        evm.ctx.journaled_state.database.insert_account_info(
            addr(&a.addr),
            AccountInfo { code_hash: code.hash_slow(), code: Some(code), nonce: 1, ..Default::default() },
        );
        for (k, v) in &a.storage {
            evm.ctx.journaled_state.database.insert_account_storage(addr(&a.addr), u256(k), u256(v)).unwrap();
        }
    }
    let mut nonce = 0u64;
    let mut deploys = vec![];
    for d in &sc.deploy {
        let tx = TxEnv::builder()
            .caller(sender)
            .kind(TxKind::Create)
            .data(Bytes::from(hx(&d.init)))
            .gas_limit(2_000_000_000)
            .gas_price(2)
            .nonce(nonce)
            .build()
            .unwrap();
        nonce += 1;
        let r = evm.transact_commit(tx).unwrap();
        match &r {
            ExecutionResult::Success { output: Output::Create(_, Some(a)), gas, .. } => {
                assert_eq!(*a, addr(&d.expect), "create address");
                deploys.push(serde_json::json!({
                    "label": d.label, "address": d.expect, "init": hx(&d.init).len(),
                    "gas": gas.tx_gas_used(), "state": gas.state_gas_spent_final(),
                }));
                eprintln!("deploy {:14} gas {:>11} of which state {:>11}", d.label, gas.tx_gas_used(), gas.state_gas_spent_final());
            }
            other => panic!("deploy failed: {:?}", other),
        }
    }
    if mode == "code" {
        for d in &sc.deploy {
            let a = addr(&d.expect);
            let acc = evm.ctx.journaled_state.database.cache.accounts.get(&a).unwrap();
            let code = acc.info.code.clone().unwrap();
            println!("{} {}", d.expect, hex::encode(code.original_bytes()));
        }
        return;
    }
    let mk = |c: &Call, nonce: u64| {
        TxEnv::builder()
            .caller(sender)
            .kind(TxKind::Call(addr(&c.to)))
            .data(Bytes::from(hx(&c.data)))
            .gas_limit(if c.gas > 0 { c.gas } else { 16_000_000 })
            .gas_price(2)
            .nonce(nonce)
            .build()
            .unwrap()
    };
    match mode {
        "run" => {
            let mut rows = vec![];
            let mut order: Vec<String> = vec![];
            let mut by_label: HashMap<String, Vec<[f64; 4]>> = HashMap::new();
            for c in &sc.calls {
                let data = hx(&c.data);
                let r = match evm.transact_commit(mk(c, nonce)) {
                    Ok(r) => r,
                    Err(e) => {
                        // A transaction the rules reject outright (gas limit under the floor, for example).
                        if c.expect == "invalid" {
                            println!("{:28} invalid: {:?}", c.label, e);
                            continue;
                        }
                        panic!("transaction {} rejected: {:?}", c.label, e);
                    }
                };
                nonce += 1;
                let g = *r.gas();
                let (ok, out) = match &r {
                    ExecutionResult::Success { output, .. } => (true, output.clone().into_data()),
                    ExecutionResult::Revert { output, .. } => (false, output.clone()),
                    ExecutionResult::Halt { reason, .. } => {
                        if c.expect != "revert" && c.expect != "any" {
                            eprintln!("halt {:?}", reason);
                        }
                        (false, Bytes::new())
                    }
                };
                let zeros = data.iter().filter(|&&b| b == 0).count();
                let prefloor = g.spent_sub_refunded();
                let exec = prefloor as i64 - base as i64 - calldata_cost(&data) as i64;
                let row = serde_json::json!({
                    "label": c.label, "ok": ok, "len": data.len(), "zeros": zeros,
                    "receipt": g.tx_gas_used(), "prefloor": prefloor, "floor": g.floor_gas(),
                    "exec": exec, "state": g.state_gas_spent_final(),
                });
                if c.expect == "print" {
                    println!("{} {} 0x{} {}", c.label, if ok { "ok" } else { "revert" }, hex::encode(&out), row);
                    continue;
                }
                if c.expect == "revert" || c.expect == "any" {
                    if c.expect == "revert" && ok {
                        println!("MISMATCH label={} expected revert, got 0x{}", c.label, hex::encode(&out));
                        std::process::exit(1);
                    }
                    rows.push(row);
                    continue;
                }
                let exp = hx(&c.expect);
                if !(ok && out.as_ref() == exp.as_slice()) {
                    println!("MISMATCH label={} ok={} out=0x{} exp=0x{}", c.label, ok, hex::encode(&out), hex::encode(&exp));
                    std::process::exit(1);
                }
                if !by_label.contains_key(&c.label) {
                    order.push(c.label.clone());
                }
                by_label.entry(c.label.clone()).or_default().push([
                    data.len() as f64,
                    exec as f64,
                    g.floor_gas() as f64,
                    g.tx_gas_used() as f64,
                ]);
                rows.push(row);
            }
            println!("{:28} {:>4} {:>9} {:>12} {:>12} {:>12} {:>9}", "label", "n", "bytes", "exec", "floor", "receipt", "bound");
            for l in order {
                let v = &by_label[&l];
                let n = v.len() as f64;
                let m = |k: usize| v.iter().map(|r| r[k]).sum::<f64>() / n;
                let bound = v.iter().filter(|r| r[3] <= r[2]).count();
                println!(
                    "{:28} {:>4} {:>9.1} {:>12.2} {:>12.2} {:>12.2} {:>5}/{}",
                    l, v.len(), m(0), m(1), m(2), m(3), bound, v.len()
                );
            }
            if args.len() > 3 {
                let out = serde_json::json!({ "spec": sc.spec, "base": base, "deploys": deploys, "calls": rows });
                std::fs::write(&args[3], serde_json::to_string(&out).unwrap()).unwrap();
            }
        }
        "profile" => {
            let idx: usize = args[3].parse().unwrap();
            for c in &sc.calls[..idx] {
                evm.transact_commit(mk(c, nonce)).unwrap();
                nonce += 1;
            }
            let c = &sc.calls[idx];
            let mut prof = Prof::default();
            prof.frames.push(Frame { idx: 0, ..Default::default() });
            let ctx = evm.ctx.clone();
            let mut ievm = ctx.build_mainnet_with_inspector(&mut prof);
            let r = ievm.inspect_tx_commit(mk(c, nonce)).unwrap();
            let g = *r.gas();
            drop(ievm);
            let data = hx(&c.data);
            println!(
                "receipt {} prefloor {} floor {} exec {}",
                g.tx_gas_used(),
                g.spent_sub_refunded(),
                g.floor_gas(),
                g.spent_sub_refunded() as i64 - base as i64 - calldata_cost(&data) as i64
            );
            let mut out = serde_json::Map::new();
            out.insert(
                "calls".into(),
                serde_json::Value::Array(
                    prof.calls
                        .iter()
                        .map(|(d, a, n, g)| serde_json::json!([d, format!("{:?}", a), n, g]))
                        .collect(),
                ),
            );
            let mut pcs: Vec<_> = prof.pcs.iter().collect();
            pcs.sort_by_key(|((a, pc), _)| (*a, *pc));
            out.insert(
                "pcs".into(),
                serde_json::Value::Array(
                    pcs.iter()
                        .map(|((a, pc), (g, n))| {
                            serde_json::json!([a, pc, prof.opcodes.get(&(*a, *pc)).cloned().unwrap_or(0), g, n])
                        })
                        .collect(),
                ),
            );
            std::fs::write(&args[4], serde_json::to_string(&out).unwrap()).unwrap();
        }
        _ => panic!("mode"),
    }
}
