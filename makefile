CORES := $(shell nproc)
SHELL := /bin/bash

.PHONY: install install_verifier install_signer \
	gen_test_vectors gen_test_vectors44 gen_test_vectors65 gen_test_vectors87 \
	test test_slow test_signer test_signer44 test_signer65 test_signer87 \
	test_verifier test_verifier_slow test_verifier44 test_verifier65 test_verifier87 \
	test_onthefly test_kat100 test_kat100_44 test_kat100_65 test_kat100_87 \
	test_cref test_cref_kat check_generated bench

# INSTALL

install: install_verifier install_signer

# Foundry and the two submodules (forge-std, InterfaceVerifier)
install_verifier:
	foundryup
	git submodule update --init --recursive

# @noble/post-quantum, @noble/hashes, ethers
install_signer:
	cd js && npm ci

# GENERATION OF TEST VECTORS
# From the NIST files of test/KAT (PQCsignKAT_Dilithium{2,3,5}.rsp, ACVP
# ML-DSA-{44,65,87} groups) with the js signer: the committed vectors are
# reproduced byte for byte.

gen_test_vectors: gen_test_vectors44 gen_test_vectors65 gen_test_vectors87

gen_test_vectors44:
	node js/gen_test_vectors44.js 10

gen_test_vectors65:
	node js/gen_test_vectors65.js 10

gen_test_vectors87:
	node js/gen_test_vectors87.js 10

# TESTS

test: test_signer test_verifier test_onthefly

test_slow: test_signer test_verifier_slow test_onthefly

# js signer against the NIST vectors (ACVP keyGen / sigGen / sigVer, the 100 signatures of each .rsp)
test_signer: test_signer44 test_signer65 test_signer87

test_signer44:
	node js/test_mldsa44.js

test_signer65:
	node js/test_mldsa65.js

test_signer87:
	node js/test_mldsa87.js

# Solidity verifiers: NIST KATs, NIST ACVP sigVer vectors, kernels (differential and fuzz).
# lite profile: no optimizer, fast to compile; test_verifier_slow runs the shipped profile.
test_verifier:
	FOUNDRY_PROFILE=lite forge test -j$(CORES) -vv

test_verifier_slow:
	forge test -j$(CORES) -vv

test_verifier44:
	FOUNDRY_PROFILE=lite forge test -j$(CORES) -vv --match-path "test/dilithium44/*"

test_verifier65:
	FOUNDRY_PROFILE=lite forge test -j$(CORES) -vv --match-path "test/dilithium65/*"

test_verifier87:
	FOUNDRY_PROFILE=lite forge test -j$(CORES) -vv --match-path "test/dilithium87/*"

# Fresh keys and signatures made by @noble/post-quantum at test time (js/onthefly.js
# through vm.ffi), verified on-chain: needs `make install_signer`.
test_onthefly:
	ONTHEFLY=1 FOUNDRY_PROFILE=lite forge test -vv --match-path test/onthefly.t.sol

# All 100 vectors of a .rsp file through the verifier (the committed vectors
# files hold 10: this regenerates one at 100, runs, and restores the committed
# one). Each vector carries its expanded key: temporary files of 6 MB (44),
# 10.7 MB (65) and 17 MB (87).
test_kat100_44:
	node js/gen_test_vectors44.js 100
	FOUNDRY_PROFILE=kat100 forge test -vv --match-path "test/dilithium44/dilithium44_vectors.t.sol" \
		|| ( node js/gen_test_vectors44.js 10 ; exit 1 )
	node js/gen_test_vectors44.js 10

# (test_kat100 is the former name of test_kat100_65)
test_kat100: test_kat100_65

test_kat100_65:
	node js/gen_test_vectors65.js 100
	FOUNDRY_PROFILE=kat100 forge test -vv --match-path "test/dilithium65/dilithium65_vectors.t.sol" \
		|| ( node js/gen_test_vectors65.js 10 ; exit 1 )
	node js/gen_test_vectors65.js 10

test_kat100_87:
	node js/gen_test_vectors87.js 100
	FOUNDRY_PROFILE=kat100 forge test -vv --match-path "test/dilithium87/dilithium87_vectors.t.sol" \
		|| ( node js/gen_test_vectors87.js 10 ; exit 1 )
	node js/gen_test_vectors87.js 10

# C reference implementation (c-ref): self-tests of the three parameter sets
test_cref:
	$(MAKE) -C c-ref all
	cd c-ref && ./test/test_dilithium2 && ./test/test_dilithium3 && ./test/test_dilithium5

# c-ref regenerates the three NIST KAT files of test/KAT byte for byte (needs OpenSSL's libcrypto)
test_cref_kat:
	$(MAKE) -C c-ref nistkat
	@cd c-ref && for m in 2 3 5; do ./nistkat/PQCgenKAT_sign$$m > /dev/null \
		&& cmp PQCsignKAT_Dilithium$$m.rsp ../test/KAT/PQCsignKAT_Dilithium$$m.rsp \
		&& echo "PQCsignKAT_Dilithium$$m.rsp: identical to test/KAT" || exit 1; done

# The generated kernels are what tools/gen emits (see tools/gen/README.md)
check_generated:
	@python3 tools/gen/gen_ntt_dot.py | forge fmt --raw - | cmp - src/ZKNOX_NTT_dilithium_dot.sol
	@python3 tools/gen/gen_core_dot.py | forge fmt --raw - | cmp - src/dilithium44/ZKNOX_dilithium44_core_dot.sol
	@python3 tools/gen/gen_core_dot.py 65 | forge fmt --raw - | cmp - src/dilithium65/ZKNOX_dilithium65_core_dot.sol
	@python3 tools/gen/gen_core_dot.py 87 | forge fmt --raw - | cmp - src/dilithium87/ZKNOX_dilithium87_core_dot.sol
	@echo "generated kernels: up to date"

# BENCHMARKS
# Gas of one verification, shipped profile (via-IR, optimizer_runs = 1000000):
# execution gas of the verify call on the NIST KAT of each parameter set, the
# kernels, then what a whole transaction costs with the key in its calldata.
bench:
	@forge build -q
	@echo "Verification, execution gas (test/benchmarks.t.sol)"
	@forge test --match-path test/benchmarks.t.sol -j$(CORES) -vv | awk -f script/bench.awk
	@echo
	@echo "Whole transaction, key and signature in the calldata (test/dilithium*/dilithium*_key.t.sol)"
	@forge test --match-test test_gasPerVerification -j$(CORES) -vv | awk -f script/bench_tx.awk
