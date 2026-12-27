# Precomposing two inverse layers in ML-DSA-65

For a fixed matrix row write x[j] = A[j]·z[j] − t1Hat[j] c[j] modulo q, with q = 8380417. Each quartet uses s = (x0+x1,x2+x3) and d = (x0−x1,x2−x3). In D the four output forms have weights (1,1), (c,b), (−a,a), (−ac,ab), applied to s,d,s,d respectively. The generator reconstructs the exact residues from the V20 multipliers, including the two different methods of extracting limbs. B denotes 2^128 and R is its inverse modulo q.

For each quartet multiply all five public coefficients at positions 0 and 1 by c, and those at 2 and 3 by bR. Multiply the corresponding public challenge coefficients by the negatives of these scales. All coefficients are reduced modulo q offline. The positive accumulation now includes the challenge, which removes two subtractions per quartet. The 49-bit Kronecker packing of the five z terms is unchanged. The challenge is added separately after masking out its cross-products.

For an original output with weights (a0,a1) and pair scales (l,h), calculate u = a1/(Bh) and v = (a0/l − u)/B in the field. For the packed scaled values L and H, the low 256 bits satisfy

    (L + B H)(u + B v) mod B² = L u + B (L v + H u).

Reducing that result modulo q recovers the original output. In particular (c,b) gives u=1, v=0, so its packed difference can be reduced directly. The other three outputs need one constant multiplication each. The two high-half shifts of D disappear. This change uses EVM MUL with truncation before MOD. Replacing it by MULMOD would retain the B² term and change the computation.

Each unsigned lane is at most 6(q−1)² < q·2^26. Adding a multiple q·2^26 before subtraction prevents a borrow. Sum and biased difference are below 2q·2^26. Products with u,v below q fit comfortably within the two 128-bit limbs, including the cross-term sum. The generator checks the bounds and all 256 pairs of weights. The tests compare the 2072-byte prefix including the 24 bytes of padding to D, then compare the final packed rows to V20. These are arithmetic checks and differential tests. No Lean certificate is claimed.

The specialized contract stores the 256 scaled five-term constants and 128 scaled challenge pairs as PUSH immediates. Each row is 18269 bytes and the first also carries a 224-byte directory. The shared inverse is unchanged. The K31 version places the same transformed key in three data contracts and performs both phases in one generic matrix kernel. It also explicitly rejects an unset root pointer. This extra branch is included in its measurements.
