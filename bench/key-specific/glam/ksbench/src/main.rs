// Gas harness for the key-specific ML-DSA verifiers (revm 43).
// The scenario names the rules: OSAKA, or AMSTERDAM for the Bogota profile of
// Geth b3564aed (EIP-7954 code limit, 15,000 intrinsic base). On the committed
// DFX baselines it reproduces the Geth t8n execution gas of levels/README.md.
// Usage:
//   ksbench bench   scenario.json              -> checks every return value, then
//                                                 per label: mean, min, max execution, mean receipt
//                                                 (expect "print": prints the call's status and output)
//   ksbench profile scenario.json IDX out.json -> frame tree and per-pc gas of call IDX
//   ksbench code    scenario.json              -> deployed runtimes of the creations
// Execution = receipt - intrinsic base - calldata (4 or 16 per byte).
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
}
#[derive(Deserialize)]
struct Scenario {
    sender: String,
    #[serde(default)]
    spec: String,
    deploy: Vec<Deploy>,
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
    code: Address,
    idx: usize,
    last_pc: Option<usize>,
    last_gas: u64,
    pending_child: u64,
}

#[derive(Default)]
struct Prof {
    frames: Vec<Frame>,
    // (code address, pc) -> (gas, count)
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
        self.frames.push(Frame { code: inputs.bytecode_address, idx: idx + 1, ..Default::default() });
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
    let mut nonce = 0u64;
    let mut deploy_gas = vec![];
    for d in &sc.deploy {
        let tx = TxEnv::builder()
            .caller(sender)
            .kind(TxKind::Create)
            .data(Bytes::from(hx(&d.init)))
            .gas_limit(500_000_000)
            .gas_price(2)
            .nonce(nonce)
            .build()
            .unwrap();
        nonce += 1;
        let r = evm.transact_commit(tx).unwrap();
        match &r {
            ExecutionResult::Success { output: Output::Create(_, Some(a)), gas, .. } => {
                assert_eq!(*a, addr(&d.expect), "create address");
                deploy_gas.push(gas.used());
            }
            other => panic!("deploy failed: {:?}", other),
        }
    }
    eprintln!("deploy {:?}", deploy_gas);
    if mode == "code" {
        use revm::database::DatabaseRef;
        for d in &sc.deploy {
            let a = addr(&d.expect);
            let acc = evm.ctx.journaled_state.database.cache.accounts.get(&a).unwrap();
            let code = acc.info.code.clone().unwrap();
            println!("{} {}", d.expect, hex::encode(code.original_bytes()));
        }
        let _ = &evm.ctx.journaled_state.database as &dyn DatabaseRef<Error = core::convert::Infallible>;
        return;
    }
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
    let mk = |c: &Call, nonce: u64| {
        TxEnv::builder()
            .caller(sender)
            .kind(TxKind::Call(addr(&c.to)))
            .data(Bytes::from(hx(&c.data)))
            .gas_limit(16_000_000)
            .gas_price(2)
            .nonce(nonce)
            .build()
            .unwrap()
    };
    match mode {
        "bench" => {
            let mut execs = vec![];
            let mut by_label: HashMap<String, Vec<f64>> = HashMap::new();
            let mut receipts: HashMap<String, Vec<f64>> = HashMap::new();
            for c in &sc.calls {
                let data = hx(&c.data);
                let r = evm.transact_commit(mk(c, nonce)).unwrap();
                nonce += 1;
                let (ok, out, used) = match &r {
                    ExecutionResult::Success { output, gas, .. } => (true, output.clone().into_data(), gas.used()),
                    ExecutionResult::Revert { output, gas, .. } => (false, output.clone(), gas.used()),
                    ExecutionResult::Halt { gas, reason, .. } => {
                        eprintln!("halt {:?}", reason);
                        (false, Bytes::new(), gas.used())
                    }
                };
                if c.expect == "print" {
                    println!("{} {} 0x{}", c.label, if ok { "ok" } else { "revert" }, hex::encode(&out));
                    continue;
                }
                if c.expect == "revert" || c.expect == "any" {
                    if c.expect == "revert" && ok {
                        println!("MISMATCH label={} expected revert, got 0x{}", c.label, hex::encode(&out));
                        std::process::exit(1);
                    }
                    *by_label.entry(c.label.clone()).or_default() = vec![];
                    continue;
                }
                let exp = hx(&c.expect);
                if !(ok && out.as_ref() == exp.as_slice()) {
                    println!("MISMATCH label={} ok={} out=0x{} exp=0x{}", c.label, ok, hex::encode(&out), hex::encode(&exp));
                    std::process::exit(1);
                }
                let base = if spec == SpecId::AMSTERDAM { 15000 } else { 21000 };
                let exec = used - base - calldata_cost(&data);
                execs.push(exec);
                by_label.entry(c.label.clone()).or_default().push(exec as f64);
                receipts.entry(c.label.clone()).or_default().push(used as f64);
                if std::env::var("VERBOSE").is_ok() {
                    println!("{} {} receipt {} exec {}", c.label, data.len(), used, exec);
                }
            }
            let mut labels: Vec<_> = by_label.keys().cloned().collect();
            labels.sort();
            for l in labels {
                let v = &by_label[&l];
                if v.is_empty() {
                    println!("{:12} ok", l);
                    continue;
                }
                let n = v.len() as f64;
                let rmean = receipts[&l].iter().sum::<f64>() / n;
                let mean = v.iter().sum::<f64>() / n;
                let mn = v.iter().cloned().fold(f64::INFINITY, f64::min);
                let mx = v.iter().cloned().fold(0.0, f64::max);
                println!("{:12} n={:4} mean {:.2} min {} max {} receipt {:.2}", l, v.len(), mean, mn, mx, rmean);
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
            prof.frames.push(Frame { code: addr(&c.to), idx: 0, ..Default::default() });
            let ctx = evm.ctx.clone();
            let mut ievm = ctx.build_mainnet_with_inspector(&mut prof);
            let r = ievm.inspect_tx_commit(mk(c, nonce)).unwrap();
            let used = r.gas().used();
            drop(ievm);
            // the top frame (tx target) is not reported by call(): close it out
            let data = hx(&c.data);
            let base = if spec == SpecId::AMSTERDAM { 15000 } else { 21000 };
            println!("receipt {} exec {}", used, used - base - calldata_cost(&data));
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
            let _ = Address::ZERO;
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
