import json,subprocess
args=['solc','--combined-json','abi,storage-layout','InterfaceVerifier/=lib/InterfaceVerifier/src/','forge-std/=lib/forge-std/src/','sstore2/=lib/sstore2/contracts/','src/DF.sol','src/DFX.sol']
contracts=json.loads(subprocess.check_output(args))['contracts']
old,new=[contracts[f'src/{x}.sol:{x}'] for x in ('DF','DFX')]
assert old==new
print('ABI and Solidity storage layout identical. Unstructured slots tested separately.')
