#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Run from any directory. Rebuild with the upstream Verity frontend.
set -euo pipefail
cd "$(dirname "$0")"
src=$PWD
root=$(cd .. && pwd)
build="$root/out/verity65"
pin=ab64f5c457402b63f499b6b3a3fe78a5b9098239
checkout=${VERITY_DIR:-"$build/lfglabs"}
mkdir -p "$build"
if [[ ! -d "$checkout" ]]; then
    git init -q "$checkout"
    git -C "$checkout" remote add origin https://github.com/lfglabs-dev/verity.git
    git -C "$checkout" fetch --depth 1 origin "$pin"
    git -C "$checkout" checkout --detach FETCH_HEAD
fi
checkout=$(cd "$checkout" && pwd)
test "$(git -C "$checkout" rev-parse HEAD)" = "$pin"
git -C "$checkout" diff --exit-code HEAD -- Compiler Verity
cmp lean-toolchain "$checkout/lean-toolchain"
cp lean-toolchain "$build/"
cd "$build"
# The four imports and the Verity DSL use Lean/Std only. A narrow project
# avoids compiling unrelated EVMYulLean and Mathlib proofs in upstream CI.
ln -sfn "$checkout/Compiler" Compiler
ln -sfn "$checkout/Verity" Verity
cat > lakefile.toml <<'LAKE'
name = "mldsa65"
[[lean_lib]]
name = "Verity"
[[lean_lib]]
name = "Compiler"
LAKE
lean --version | grep 'version 4.36.0'
lake build Verity.Macro Verity.Core.Model.DenoteFunctionCalls Compiler.CompilationModel Compiler.Yul.PrettyPrint
cp "$src"/{Response65,Response44,Inverse87,Compensation,Order,Order4487,Norm44,Norm87,Bridge,Emit,Emit44,Phase87,Direct87,ForwardImage,Image4487,Refill,Frames,HintDelta,Headers,ShakeTheta,ShakePacking,Draw4487,SamplePrefix,Compact65}.lean .
export LEAN_PATH="$build/.lake/build/lib/lean:$build"
{
    lean -o Order.olean Order.lean
    lean -o Response65.olean Response65.lean
    lean SamplePrefix.lean
    lean Compact65.lean
    lean Inverse87.lean
    lean Compensation.lean
    lean Bridge.lean
    lean Norm44.lean
    lean Norm87.lean
    lean Order4487.lean
    lean -o Emit.olean --run Emit.lean generated
    lean -o Response44.olean Response44.lean
    lean Emit44.lean
    lean Phase87.lean
    lean --run Direct87.lean "$root" generated
    lean Draw4487.lean
    lean Image4487.lean
    lean ForwardImage.lean
    lean Refill.lean
    lean ShakeTheta.lean
    lean ShakePacking.lean
    lean Frames.lean
    lean HintDelta.lean
    lean Headers.lean
} | tee axioms.log
if grep -q sorryAx axioms.log; then exit 1; fi
cd "$root"
cp "$build"/generated/phase87.{hex,yul} "$build"/generated/matrix{44,65,87}.{hex,map} verity/generated/
cp "$build"/generated/shortMask87.{hex,yul} verity/generated/
cp "$build"/generated/shortRows{44,65,87}.{hex,yul} verity/generated/
cp "$build"/generated/hintHeader{44,65,87}.{hex,yul} verity/generated/
cp "$build"/generated/{requireKey44.yul,requireKey65.yul,requireKey87.yul,walletReply.yul,fipsReply.yul,signature44.yul,signature65.yul,signature87.yul,challengeLift.hex,challengeLift.yul,headers44.yul,headers65.yul,headers87.yul,frames44.yul,frames65.yul,frames87.yul,packed.hex,packed.yul,forward.yul,refill.yul,image.yul,inflate.yul,sample.yul,draws.yul,draw.yul,draw.hex,phase.hex,phase.yul,windows.yul,tail.yul,rows.yul,counts.yul} verity/generated/
for level in 44 87; do
    cp "$build/generated/"{packed,draw}"$level".{hex,yul} "$build/generated/"{draws,image}"$level.yul" verity/generated/
done
python3 - <<'PYTHON'
from pathlib import Path

target = Path("src/ZKNOX_dilithium65.sol")
source = target.read_text()
for key in ("sample", "draws", "image", "forward"):
    begin = "// BEGIN VERITY " + key.upper() + "65"
    end = "// END VERITY " + key.upper() + "65"
    assert source.count(begin) == source.count(end) == 1
    body = Path("verity/generated", key + ".yul").read_text().rstrip()
    source = source[:source.index(begin)+len(begin)]+"\n"+body+"\n        "+source[source.index(end):]
# The helper and both inline builders use the same paired records.
pos = source.index("function _inflate65(")
begin = source.index("let start :=", pos)
end = source.index("\n    }", begin)
body = Path("verity/generated/inflate.yul").read_text().rstrip()
body = body.replace("for {", "// The generator pads with an empty final record when necessary.\nfor {", 1)
source = source[:begin] + body + source[end:]
target.write_text(source)
target = Path("src/ZKNOX_shake_compact.sol")
source = target.read_text()
begin = "// BEGIN VERITY REFILL"
end = "// END VERITY REFILL"
assert source.count(begin) == source.count(end) == 1
body = Path("verity/generated/refill.yul").read_text().rstrip()
target.write_text(source[:source.index(begin)+len(begin)]+"\n"+body+"\n            "+source[source.index(end):])
PYTHON
forge fmt src/ZKNOX_shake_compact.sol
for unit in core_dot matrix65 fused65; do
    python3 "pythonref/ntt_mont/gen_$unit.py" 65 > "$build/$unit.sol"
done
cp "$build/core_dot.sol" src/ZKNOX_dilithium65_core_dot.sol
cp "$build/matrix65.sol" src/ZKNOX_matrix65.sol
cp "$build/fused65.sol" src/ZKNOX_fused65.sol
forge fmt src/ZKNOX_fused65.sol src/ZKNOX_dilithium65.sol src/ZKNOX_dilithium65_core_dot.sol src/ZKNOX_matrix65.sol
python3 pythonref/gen_f1600_65.py > "$build/helper.hex"
python3 pythonref/gen_f1600_65.py --init > "$build/helper-init.hex"
cp "$build/helper.hex" test/f1600_65.hex
cp "$build/helper-init.hex" test/f1600_65_init.hex
for level in 44 87; do
    python3 pythonref/ntt_mont/gen_matrix65.py "$level" > "$build/matrix$level.sol"
    python3 pythonref/ntt_mont/gen_fused65.py "$level" > "$build/fused$level.sol"
    for unit in matrix fused; do
        cp "$build/$unit$level.sol" "src/ZKNOX_$unit$level.sol"
        forge fmt "src/ZKNOX_$unit$level.sol"
    done
done
python3 verity/renderDraw4487.py
python3 verity/renderImages4487.py
python3 pythonref/ntt_mont/gen_frames4487.py
echo "Regenerated ML-DSA-44, 65 and 87 from Verity $pin"
