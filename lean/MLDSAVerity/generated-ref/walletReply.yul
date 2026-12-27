mstore(0, shl(224, xor(0xffffffff, mul(iszero(iszero(accepted)), xor(selector, 0xffffffff)))))
return(0, 32)
