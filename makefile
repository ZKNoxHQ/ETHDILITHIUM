DIRSIGNER = 'pythonref'
PYTHON=pythonref/myenv/bin/python
CORES := $(shell nproc)

# bench/ and test/ are directories: without this, make treats those targets as up to date
.PHONY: bench test

# INSTALL

install: install_signer install_verifier

install_signer:
	make -C $(DIRSIGNER) install

install_verifier:
	foundryup
	forge install ZKNOXHQ/InterfaceVerifier
	forge install 0xsequence/sstore2

# GENERATION OF TEST VECTORS

gen_test_vectors:
	make -C $(DIRSIGNER) generate_test_vectors

# ML-DSA-44, SSTORE2 key (src/legacy): end-to-end vectors of the js key helper (noble keys and signatures,
# keys expanded as in js/execute.js, plus the wrong expansions of issue #41)
gen_test_vectors44_sstore2:
	node js/gen_test_vectors44_sstore2.js

# ML-DSA-65: from the NIST files of test/KAT (js signer, no python)
gen_test_vectors65:
	node js/gen_test_vectors65.js 10

# ML-DSA-87: likewise (PQCsignKAT_Dilithium5.rsp, ACVP ML-DSA-87 groups)
gen_test_vectors87:
	node js/gen_test_vectors87.js 10


# TESTS

test: test_signer test_verifier

test_slow: test_signer test_verifier_slow

test_signer:
	make -C $(DIRSIGNER) test

# ML-DSA-65 js signer against the NIST vectors (ACVP keyGen/sigGen/sigVer, PQCsignKAT_Dilithium3.rsp)
test_signer65:
	node js/test_mldsa65.js

# ML-DSA-65 verifier: NIST KAT, NIST ACVP sigVer vectors, kernels
test_verifier65:
	FOUNDRY_PROFILE=lite forge test -j$(CORES) -vv --match-path "test/dilithium65*"

# ML-DSA-87 js signer against the NIST vectors (ACVP keyGen/sigGen/sigVer, PQCsignKAT_Dilithium5.rsp)
test_signer87:
	node js/test_mldsa87.js

# ML-DSA-87 verifier: NIST KAT, NIST ACVP sigVer vectors, kernels (saturated lane bounds included)
test_verifier87:
	FOUNDRY_PROFILE=lite forge test -j$(CORES) -vv --match-path "test/dilithium87*"

# ML-DSA-65 verifier against all 100 vectors of PQCsignKAT_Dilithium3.rsp
# (the committed vectors file holds 10; this regenerates it at 100, runs, and
# restores the committed one). About 25 s and a 10.7 MB temporary file.
test_kat100:
	node js/gen_test_vectors65.js 100
	FOUNDRY_PROFILE=kat100 forge test -vv --match-path "test/dilithium65_vectors.t.sol" \
		|| ( node js/gen_test_vectors65.js 10 ; exit 1 )
	node js/gen_test_vectors65.js 10

# ML-DSA-87 verifier against all 100 vectors of PQCsignKAT_Dilithium5.rsp (each
# vector carries its 67,680-byte key: a 17 MB temporary file, same profile)
test_kat100_87:
	node js/gen_test_vectors87.js 100
	FOUNDRY_PROFILE=kat100 forge test -vv --match-path "test/dilithium87_vectors.t.sol" \
		|| ( node js/gen_test_vectors87.js 10 ; exit 1 )
	node js/gen_test_vectors87.js 10

test_verifier:
	FOUNDRY_PROFILE=lite forge test -j$(CORES) -vv

test_verifier_slow:
	forge test -j$(CORES) -vv

bench:
	forge test test/benchmarks.t.sol -j$(CORES) -vv | grep -E "^\[PASS\] test|Gas used:" | sed -E 'N;s/^\[PASS\] test([^()]*)\(\).*\n.*Gas used:[[:space:]]*([0-9]+)/\1 \2/'
