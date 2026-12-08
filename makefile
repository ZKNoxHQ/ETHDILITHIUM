DIRSIGNER = 'pythonref'
PYTHON=pythonref/myenv/bin/python
CORES := $(shell nproc)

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

# ML-DSA-44: end-to-end vectors of the js key helper (noble keys and signatures,
# keys expanded as in js/execute.js, plus the wrong expansions of issue #41)
gen_test_vectors44:
	node js/gen_test_vectors44.js


# TESTS

test: test_signer test_verifier

test_slow: test_signer test_verifier_slow

test_signer:
	make -C $(DIRSIGNER) test

test_verifier:
	FOUNDRY_PROFILE=lite forge test -j$(CORES) -vv

test_verifier_slow:
	forge test -j$(CORES) -vv

bench:
	forge test test/benchmarks.t.sol -j$(CORES) -vv | grep -E "^\[PASS\] test|Gas used:" | sed -E 'N;s/^\[PASS\] test([^()]*)\(\).*\n.*Gas used:[[:space:]]*([0-9]+)/\1 \2/'
