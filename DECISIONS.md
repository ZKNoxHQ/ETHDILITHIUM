# DECISIONS.md — architecture decision records

## ADR-001 — NTT packée 4×64 avec réduction de Montgomery, remplaçant direct

**Contexte**
Les deux vérifieurs (NIST et ETH) passaient 9 transformées scalaires par
vérification, une coefficient par mot, un `mulmod` et deux `mstore` par
papillon : 195 k / 211 k par transformée, 1,8 M sur 8,1 M (NIST) et 4,8 M
(ETH). Le layout à quatre lanes de 64 bits par mot divise par quatre le trafic
mémoire et les multiplications des couches alignées, mais impose une réduction
locale à la lane, sans `mulmod`. Pour q = 8 380 417 (23 bits), un Barrett à une
étape ne reste pas local (M < 2¹⁴ pour x < 2⁵⁰), d'où le Barrett à deux
étapes de fireblocks (dix ops, quatre multiplications).

**Décision**
1. Réduction de Montgomery R = 2³² dans les couches packées, twiddles de ces
   couches stockés en forme de Montgomery (w·2³² mod q) : six ops, trois
   multiplications, aucune conversion. Le `shr(32)` final sur le mot entier est
   correct parce que x + t·q est divisible par 2³² dans chaque lane. Mesuré
   sur la même passe radix-8 dans un contrat déployé : 14 868 contre 16 788
   pour le Barrett à deux étapes, soit 20 gas par papillon-mot, ≈ 3,8 k par
   transformée, ≈ 35 k par vérification. Le résidu < 1,06q garde la même
   discipline de croissance (biais 2q).
2. Couches t = 2, 1 en scalaires `mulmod` : les lanes sont extraites de toute
   façon pour lire l'entrée étendue et écrire la sortie étendue canonique, et
   `mulmod` à 8 gas bat une réduction SWAR à deux lanes (mesuré : la variante
   SWAR lazy coûte 6 à 13 % de plus dans les deux directions).
3. Remplaçant direct, pas de contrat séparé : `nttFwMont` / `nttInvMont` ont la
   signature, la sémantique en place et le résultat de `nttFw` / `nttInv`. Les
   trois fichiers appelants changent une ligne d'import. Le scalaire reste dans
   l'arbre comme référence des tests différentiels.
4. Fichier Solidity GÉNÉRÉ (`pythonref/ntt_mont/gen_ntt_mont.py`, puis
   `forge fmt`), schedule validé d'abord par `model_ntt_mont.py` avec
   assertions de bornes. Toute modification passe par le modèle, puis le
   générateur ; le fichier `.sol` ne s'édite pas à la main.

**Conséquences**
- 8 094 831 → 6 987 680 (NIST) et 4 827 994 → 3 683 689 (ETH). La NTT pèse
  désormais 9 × ~73 k ≈ 650 k ; le reste du vérifieur (matvec, décodage,
  hints, expansion, SHAKE) est le prochain chantier.
- Préconditions : entrées canoniques (< q). Le vérifieur les garantit (z décodé,
  c ∈ {0, 1, q−1}, sortie `addmod` de `vecSubMulMod`). L'aller tolère < 2³²,
  l'inverse non (branche `l0 + q − l1` scalaire).
- Le modèle Python est la spécification des bornes ; les cas saturés des tests
  Solidity les exercent, les fuzz les couvrent au hasard.
- À armes égales avec fireblocks (via-IR, packé → packé, sortie aller lazy),
  nos noyaux sont moins chers : 40 059 contre 44 931 (aller), 45 425 contre
  53 591 (inverse). La version livrée paie ~6 k par transformée d'entrée /
  sortie étendue et ~2 k de canonicalisation, prix du remplacement direct.

**Attribution**
Le layout packé à quatre lanes de 64 bits et les passes radix-8 fusionnées
suivent fireblocks-labs/evm-ml-dsa-verifier (MIT, cca262b), qui a lui-même
crédité ZKNOX pour l'expansion de clé hors chaîne et vendorisé nos noyaux
scalaires comme baseline. Réduction (Montgomery au lieu du Barrett à deux
étapes), schedule, tables, modèle, générateur et code sont à nous ; aucune
ligne de leur dépôt n'est reprise. La mention suit leur propre pratique et
coûte une phrase.

**Ce qui a été mesuré et refusé**
SWAR lazy intra-mot (plus cher des deux côtés), via-IR pour le dépôt (−20 k par transformée, +0 sur
le vérifieur, coût de compilation ×3), passes mesurées en ligne dans le
contrat de test (jusqu'à +30 % sous 0.8.30 legacy, artefact de compilation du
contrat de test, voir VERSION.md).

## ADR-002 — Second étage (A·z − c·t1, inverse, hints, w1) sur le layout packé, clé consommée telle que stockée

**Contexte**
Après la NTT Montgomery, le second étage restait scalaire : `expandMat`
(826 k) et `expandVec` (193 k) déployaient la clé en un coefficient par mot
(128 Ko de mémoire), `matVecProductDilithium` (679 k) et `vecSubMulMod`
(240 k) faisaient un `mulmod` et un `mstore` par coefficient,
`useHintDilithium` (309 k) branchait par coefficient. Les transformées
packées payaient en plus une entrée/sortie étendue (~6 k chacune).

**Décision**
1. La clé n'est plus déployée : A_ij et t1_i sont lus dans leur forme de
   stockage (32 mots de huit champs de 32 bits), un mot compact par paire de
   mots packés, champ extrait par `shr`/`and`. Le format du blob SSTORE2 ne
   change pas.
2. Accumulateur packé non réduit : quatre produits de lane (< 2⁵¹) plus un
   biais q·2²⁸ moins le produit c·t1, < 7,03e15 < q·2³⁰. La réduction est
   repliée dans la première passe de l'inverse, qui est scalaire de toute
   façon : `addmod` sur les sommes, offset q·2³⁰ sur les différences. Aucune
   passe de réduction, aucun `mod`.
3. Sortie de la NTT aller lazy et packée (< 17q) : c'est la borne que le
   produit de lane admet, la canonicalisation était un coût sans
   consommateur.
4. Hints et w1 en SWAR, formulation vérifiée exhaustivement hors chaîne
   (numpy, tout r et les deux hints) puis différentiellement en Solidity ;
   masques de hints tirés des 84 octets de l'encodage, pas des tableaux
   décodés.
5. `dilithiumCore2Packed` remplace l'appel dans les deux vérifieurs ; le
   scalaire reste comme référence des tests. Contrat : même w1, asserté sur
   une vraie signature.

**Conséquences**
- 6 987 680 → 4 920 733 (NIST), 3 683 689 → 2 075 464 (ETH) ; 1,64x et 2,33x
  depuis l'origine.
- Préconditions : z canonique (unpackZ), c ∈ {0, 1, q−1} (SampleInBall),
  encodage de h validé par `unpackH` avant l'appel (le vérifieur s'arrête
  sur échec ; `_hintMasksFromBytes` ne revalide pas). Les champs de la clé
  sont supposés canoniques (ils le sont par construction du blob) : un champ
  ≥ q resterait sous la borne de lane tant qu'il tient sur 32 bits, mais le
  résultat serait celui du scalaire modulo q seulement si le champ est < q.
- Le premier poste scalaire est maintenant `unpackZ` (dans les 826 k de
  core1), puis SHAKE sur le NIST.

**Attribution**
Comme ADR-001 : layout et structure d'après fireblocks-labs/evm-ml-dsa-verifier
(matvec en deux passes, réduction repliée dans la première passe de
l'inverse, hints par masques), noyaux et formulations à nous.

## ADR-003 — SHAKE256 sur helper externe lié par code hash, décodage et clé sans copie

**Contexte**
Après le second étage packé, le NIST coûtait 4,92 M dont 3,08 M de SHAKE en
Solidity (SampleInBall 790 k, μ 407 k, hash final 1 880 k), 826 k de core1
(unpackZ dominant) et 82 k de lecture de clé. Ces trois postes étaient
scalaires ou en Solidity checké.

**Décision**
1. La permutation Keccak-f[1600] et l'éponge SHAKE256 groupée sont déléguées
   au helper externe `test/f1600_170.hex` (bytecode brut de 18 237 octets,
   MIT, engendré de façon déterministe par `pythonref/gen_f1600_170.py`,
   `F1600_CODEHASH = 0xa7f2864e8316eb15802a09fb92818efc7657a9ed845108a59eb2c838f4ccd736`),
   qui remplace le bytecode vendorisé d'origine de
   fireblocks-labs/evm-ml-dsa-verifier (21 622 octets, 41 373 gas de trame sur
   l'entrée à 800 octets, sans générateur publié). Liaison par EXTCODEHASH à
   la construction et à chaque `verify`, jamais par adresse :
   - `calldatasize() == 800` : permutation brute sur 25 lanes propres de
     64 bits (23 514 gas de trame, soit −17 859 gas / −43,2 % face au helper
     Fireblocks et −5 631 gas / −19,3 % face à l'étape intermédiaire
     `92db3e48` à 29 145 gas) ;
   - `calldatasize() != 800` : éponge FIPS 202 `SHAKE256(calldata)` groupée
     rendant les 136 premiers octets pressés en un seul `STATICCALL`
     (25 321 gas sur 0–135 octets, 49 749 gas sur 136–271 octets ;
     `SampleInBall`, μ et `finalHash`).
   La glue d'éponge Solidity pour les chemins rares de repli (entrée de
   800 octets ou second bloc pressé) reste dans `ZKNOX_shake_fast.sol` (MIT,
   d'après Fireblocks) et `ZKNOX_shake_compact.sol` (ZKNOX) ; SampleInBall
   est réécrit sur cette éponge par nous. Prix : un constructeur à un argument
   et un déploiement du helper par chaîne via `script/DeployF1600Helper.s.sol`
   (3 731 280 gas au total, dont 3 647 400 gas de dépôt de code). La version
   ETH, sur Keccak natif, n'est pas concernée.
2. z est décodé directement en packé avec sa borne, hints validés sans
   tableaux, clé pointée dans le blob SSTORE2 (format inchangé, forme
   vérifiée en lisant). Plus aucune structure « un coefficient par mot »
   dans le chemin de vérification.
3. Borne de norme conforme à FIPS 204 (rejet si ‖z‖∞ ≥ γ₁ − β) ; l'ancien
   vérifieur acceptait l'égalité. Documenté, KATs inchangés.
4. Masque de lane chargé en variable Yul par passe : ce qui a ramené le
   vérifieur NIST sous EIP-170 (27 411 → 23 392 octets) et les noyaux à
   59 k / 62 k. Le dépassement d'EIP-170 était silencieux en test (forge
   n'impose pas la limite) : la taille est désormais vérifiée à chaque
   livraison (`forge build --sizes`).

**Conséquences**
- Historique initial : 1 358 953 (NIST) et 1 001 185 (ETH) après les hashs
  groupés et le décodage resserré (VERSION.md, 2026-09-04 (4)), 5,96x et
  4,82x depuis l'origine ; 1 341 093 / 894 848 sous via-IR.
- Provenance du helper (remplacement du bytecode vendorisé, 2026-12) :
  `test/f1600_170.hex` est reproductible octet pour octet par
  `python3 -I -B pythonref/gen_f1600_170.py > test/f1600_170.hex` (MIT).
  L'ABI, le format de calldata et les tailles des vérifieurs (21 302 /
  21 638 / 21 830 / 20 482 octets) sont inchangés, seul `F1600_CODEHASH`
  change : `make bench` descend de 910 852 / 1 062 312 / 1 451 773 (ADR-014)
  à 757 553 / 909 010 / 1 264 575 (−153 299 / −153 302 / −187 198 gas), et sur
  ML-DSA-87 le coût standard (2 216 030) reste sous le plancher calldata
  EIP-7623 (2 356 840, `test/dilithium87_key.t.sol`).
- Un blob de clé d'une autre forme revert (« bad pk blob ») là où
  `abi.decode` revertait aussi ; les clés déjà déployées sont lues telles
  quelles.

**Architecture du helper `pythonref/gen_f1600_170.py` (2026-12, frontière `keccak-shared-rho-products`)**
- Corps à 24 rondes adapté de `MuncleUscles/pq-ratchets#213`
  (`keccak-shared-rho-products`, `@evgk`, `23 341` gas / `16 949` octets
  en mode pur 800 B), étendant l'architecture diagonale SWAR à 7 mots sur la
  pile sans mots morts de `MuncleUscles/pq-ratchets#204`
  (`keccak-diagonal-swar-23843`, `@playfaculty`, `23 843` gas) :
  - Représentation diagonale à 4 lanes de 64 bits (`W_0..4`, `E_PACK`,
    `E_0_q3`) avec `M_02` conservé sur la pile, mot invariant nul en
    `mem[736..767]` pour `MLOAD(744)`, et écritures qui se chevauchent dans
    le scratch `[0, 864)`.
  - Produits ρ partagés sur deux lanes (`MUL` par `(1 + 2^64) * 2^r` puis
    décalage relatif `SHL(128 + s - r)` pour la seconde lane), y compris sur
    la cinquième ligne et les cas limites sensibles à l'ordre mémoire.
  - Intégration double-entrée sans hypothèse d'appel brut dans le corps :
    toutes les constantes du cœur (800, offset PC, bornes) sont émises en
    littéraux (`PUSH1`/`PUSH2`) à la place de `CALLDATASIZE`/`PC`/`MSIZE` ;
    seuls l'entrée et le retour bruts (déjà gardés par `calldatasize == 800`)
    réutilisent `CALLDATASIZE` ; les deux chemins entrent à `BODY` avec
    `msize == 1056` et pile vide.
  - Enveloppe `SHAKE256` groupée (`SPONGE`/`LOOP`/`ABSORB`/`SQUEEZE`) reprise
    de `92db3e48` et resserrée directement au-dessus du scratch diagonal :
    tampon de taux `SCR = 0x360` (`[864, 1024)`), curseur d'entrée
    `OFF_SLOT = 0x400` (`[1024, 1056)`), inchangé à travers toutes les coupes
    du cœur.
- Preuves formelles reproductibles dans `test/f1600_replay/` (vérificateur
  épinglé `MuncleUscles/pnp.fun@b00539ab`) :
  - `staged.py` : preuve SAT + Z3 étagée (CaDiCaL 1.9.5 + Z3 5.5.0) sur
    l'entrée brute, les 24 rondes et la sortie, attestant `23 514` gas exacts ;
  - `wrapper.py` : preuve Z3 paramétrique de l'enveloppe SHAKE256 (toutes
    tailles/offsets, 136 cas terminaux + bloc complet, conservation de
    `OFF_SLOT` sur les 24 rondes) ;
  - `differential.py` : rejeu déterministe sur Anvil Prague (16 états bruts
    + 19 longueurs SHAKE256 de 0 à 4 096 octets).

**Attribution et provenance de licence**
Générateur du helper `pythonref/gen_f1600_170.py` (`test/f1600_170.hex`, MIT) :
- Cœur à 24 rondes : `Evgeniy Kamyshev` (`@evgk`, `pq-ratchets#213`,
  `keccak-shared-rho-products`, `CC0-1.0 OR MIT OR Apache-2.0`) sur
  `@playfaculty` (`pq-ratchets#204`, `keccak-diagonal-swar-23843`, conception
  clean-room `CC0-1.0 OR MIT OR Apache-2.0`) ; `#213` cite également
  `@instasamer` (`#65`) et `#204` contextualise `#201` (`@luclu`), `#153`
  (`@M1kuW1ll`), `#139` (`@banse`) et `#127` (`@riudor`), tous publiés sous
  `CC0-1.0 OR MIT OR Apache-2.0` — licence MIT retenue ici.
- Intégration double-entrée et preuve paramétrique Z3 de l'enveloppe :
  `@using-system` (commit `533f731`, MIT) avec l'enveloppe SHAKE256 MIT de
  `@MuncleUscles` (PR `#44`, `92db3e48`, elle-même issue des étapes
  `#57`/`#58`/`#65`/`#68`/`#92` confirmées sous `CC0-1.0 OR MIT OR Apache-2.0`
  dans `MuncleUscles/pq-ratchets#112` et de `ZKNoxHQ/ETHFALCON`, MIT),
  resserrée à `SCR = 0x360` / `OFF_SLOT = 0x400` (`msize = 1056`).
Glue d'éponge de `ZKNOX_shake_fast.sol` : Fireblocks (MIT).
`ZKNOX_shake_compact.sol`, décodage de z en SWAR, validation des hints,
lecture de clé, SampleInBall packé : ZKNOX.

## ADR-004 — Profil de compilation : via-IR et `optimizer_runs = 1000000`, un choix de conception

**Contexte**
Les noyaux SWAR utilisent des constantes de 32 octets (masques de lanes,
biais q répliqués) des dizaines de fois par passe. L'optimiseur de constantes
de solc choisit pour chaque constante entre PUSH32, une forme calculée et
CODECOPY depuis la section de données, avec un modèle de coût qui pèse le
déploiement (octets × 200) contre l'exécution (gas × `optimizer_runs`). À
`runs = 10000` et 102 occurrences, CODECOPY gagne : chaque usage du masque
coûte ~25 gas au lieu de 3, sans que rien ne le signale. L'effet dépend du
nombre d'occurrences dans le contrat, donc du contexte : la même passe
coûtait 40 k dans un petit contrat et 49 k dans le vérifieur. Sous le codegen
legacy, la variable Yul `m32` (un DUP par usage) contournait le problème ;
sous via-IR, l'optimiseur rematérialise la variable en littéral et le
problème revient.

**Décision**
1. `optimizer_runs = 1000000` : le terme d'exécution domine, PUSH32 partout.
2. `via_ir = true` par défaut : −20 % sur les noyaux packés (ordonnancement
   de pile), −11 k / −108 k sur les vérifieurs une fois 1 réglé. Le profil
   `lite` (tests) l'utilisait déjà.
3. Erreurs personnalisées dans les noyaux pour tenir sous EIP-170 en via-IR
   (marge 687 octets sur le NIST). `forge build --sizes` fait partie de la
   checklist de livraison.

**Conséquences**
- 1 244 890 (NIST) et 892 644 (ETH) au moment de la décision ; 1 196 707 et
  847 709 après les réglages qui ont suivi (VERSION.md, entrée du
  2026-09-05 (2)), sous le chiffre de fireblocks sur le NIST.
- Le bytecode déployé change ; c'est un choix de design au même titre que le
  layout mémoire, comme chez fireblocks.
- Règle pour la suite : tout noyau qui répète une constante de 32 octets se
  mesure dans le contrat final, pas isolément ; un `grep codecopy` dans
  `forge inspect <contrat> asm` détecte la matérialisation.
- Règle d'écriture (ETHFALCON, ADR-005) : une boucle avance ses pointeurs
  de la taille de son pas et ne recalcule pas une adresse depuis un
  compteur ; les tables constantes se copient une fois par vérification,
  pas une fois par transformée.

**Mesuré et refusé**
Lecture de clé en flux (+600), matvec sur lanes séparées (+26 k), passes
non `memory-safe` (identique), passes fusionnées en un bloc (identique,
gardées). Ce qui reste au-dessus de fireblocks (~20 k) est dispersé sur
matvec, hints, décodage et SampleInBall, chacun à ~10 % de leur noyau.

## ADR-005 — Clé ML-DSA-65 en quatre blobs de neuf polynômes, dépôt transaction par transaction

**Contexte**

La clé étendue ML-DSA-65 ne tient dans aucun contrat EIP-170. Le premier
découpage (ADR du 2026-09-16, cf. VERSION.md) prenait deux moitiés de
20 160 octets, alignées sur les lignes de Â (0..2 et 3..5), chacune encodée
comme `abi.encode(bytes aHatRows, bytes tr, bytes t1Polys)`.

Deux règles rendent ce découpage inutilisable à court terme :

- EIP-7825, actif depuis Fusaka, plafonne une transaction à 2²⁴ = 16 777 216
  gas ;
- EIP-8037, dans Glamsterdam, porte le dépôt de code de 200 à 1 530 gas par
  octet.

Une moitié de 20 160 octets coûterait alors 20 160 × (1 530 + 16) + base
≈ 31,2 M : au-dessus du plafond par transaction, et la clé entière ≈ 60 M,
au-dessus d'un bloc. La clé deviendrait indéployable sur Sepolia dès le fork,
puis sur mainnet.

**Décision**

Quatre blobs de neuf polynômes, 9 504 octets chacun et 9 600 pour le dernier,
qui porte aussi `tr`. Le découpage est par compte, pas par ligne : le blob b
contient les indices plats 9b..9b+8, où f < 30 vaut A[f / 5][f % 5] et f ≥ 30
vaut t1[f − 30]. Le `pk` est les quatre adresses (80 octets).

Neuf est le plus grand compte qui laisse de la marge sous le plafond : le plus
gros blob revient à 14 911 998 gas après EIP-8037, soit 89 % du plafond. Dix
polynômes par blob tiendraient encore en trois blobs plus un, mais à 98 % du
plafond, sans marge pour un changement de tarif ou un surcoût d'appel.

Les blobs perdent leur encadrement ABI : un blob est la suite brute de ses
polynômes, chacun précédé de son mot de longueur 32, puisqu'ils sont utilisés
sur place comme `uint256[32]`. Le lecteur parcourt le blob par arithmétique au
lieu de suivre des offsets, et la seule forme acceptée est une taille de code
exacte avec un mot de longueur 32 devant chaque polynôme et 64 devant `tr`.

Côté API, `setKey(clé entière)` est conservée pour les chaînes qui tarifent
encore le dépôt à 200, et deux fonctions sont ajoutées pour le dépôt réparti :
`storeBlob(blob)` par transaction, puis `packKey(adresses)` pour le `pk`.

**Alternatives écartées**

- *Garder les deux moitiés et attendre.* La clé cesserait d'être déployable au
  fork, sans chemin de migration pour les clés déjà en place.
- *Six blobs d'une ligne de Â plus un pour t1.* Sept pointeurs, 140 octets de
  `pk`, trois `extcodecopy` de plus et trois accès de compte froids, pour une
  marge dont on n'a pas besoin.
- *Rempaqueter les coefficients sur 23 bits* (−28 % d'octets). Dépaquetage de
  30 polynômes à chaque vérification : à chiffrer séparément, et orthogonal au
  plafond par transaction, qui porte sur le dépôt.

**Conséquences**

- `verify` passe de 1 536 544 à 1 535 454 : le lecteur plat rend plus que ne
  coûtent les deux `extcodecopy` et les deux accès froids supplémentaires.
- Taille du vérifieur 24 385 (marge EIP-170 191, contre 304 avant) : le coût
  de `storeBlob` et `packKey`. Toute addition ultérieure se mesure.
- Dépôt d'un blob : 2 143 998 gas aujourd'hui, 14 911 998 après EIP-8037,
  mesuré dans `test/dilithium65_deploy.t.sol`, qui échoue si une évolution
  repasse au-dessus du plafond.
- Le format des blobs est produit par `js/mldsa65.js` `encodePublicKeyBlob65`
  et vérifié contre un décodage indépendant dans
  `test/dilithium65_core_packed.t.sol`.
- Un blob de la bonne taille placé au mauvais rang est accepté s'il n'est pas
  le dernier, puisque seul le dernier porte `tr` : le `pk` est une permutation
  signifiante, pas un ensemble. Un rang faux donne une autre clé, qui ne
  vérifie pas.

## ADR-006 — Clé en calldata : contrat séparé plutôt qu'un second chemin dans ZKNOX_dilithium65

**Contexte**

Après ADR-005, installer une clé ML-DSA-65 coûte 8,5 M de gas aujourd'hui et
59,2 M une fois EIP-8037 en place. Pour un compte qui signe quelques fois par
an, ce dépôt écrase tout le reste : il faut une centaine de vérifications pour
l'amortir. La variante retenue sur ML-DSA-44 le 2026-10-16 passe la clé dans le
calldata et ne garde rien on-chain.

Deux formes étaient possibles pour le 65 : ajouter les entrées calldata à
`ZKNOX_dilithium65`, ou un contrat séparé.

**Décision**

Un contrat séparé, `ZKNOX_dilithium65_calldata`, qui partage les noyaux et la
forme de clé mais ne connaît ni SSTORE2 ni stockage.

`ZKNOX_dilithium65` est à 191 octets de la limite EIP-170. Une seconde entrée
de clé, son lecteur et les contrôles associés n'y tiennent pas, et on ne veut
pas financer cette place en retirant le chemin pointeurs, qui reste le moins
cher au-delà du seuil. Séparés, les deux contrats font 24 385 et 23 712, avec
191 et 864 octets de marge.

Le vérifieur calldata ne tient aucun état. `setKey` contrôle la longueur et
rend son argument : l'appelant garde ces octets comme `pk` et les engage par
keccak256, exactement comme il engage aujourd'hui un handle de pointeurs. Le
lien entre une clé et un compte reste donc dans le compte, et `ZKNOX_PQAccount7702`
fonctionne sans modification, son `postQKeyHash` portant simplement sur
38 112 octets au lieu de 20.

Aucun registre on-chain `keys[msg.sender]` n'est ajouté : il ne servirait
qu'aux appelants qui n'ont pas déjà un engagement, et il introduirait un SLOAD
froid plus un état par compte pour une garantie que l'appelant possède déjà.

**Alternatives écartées**

- *Entrées calldata dans `ZKNOX_dilithium65`.* Ne tient pas sous EIP-170 sans
  retirer le chemin pointeurs.
- *Registre `keys[msg.sender] = keccak256(clé)` et `verifyRegistered`.* +9 276
  par vérification (keccak sur 38 112 octets plus un SLOAD froid) pour
  reproduire un contrôle que l'appelant fait déjà.
- *Rempaqueter les coefficients sur 23 bits avant de les envoyer* (−28 % de
  calldata, soit environ −150 k). Dépaquetage de 36 polynômes à chaque
  vérification : à chiffrer, et orthogonal à cette décision puisque le gain
  vaut aussi pour les blobs.

**Conséquences**

- Mêmes octets de clé des deux côtés : la concaténation des quatre blobs est
  déjà la suite plate que lit `readPubKeyCalldata65`. Une clé passe d'un
  vérifieur à l'autre sans réencodage, et `js/mldsa65.js` ne change pas.
- Les deux vérifieurs s'exécutent pour presque le même gas, 1 546 030 contre
  1 543 311 : atteindre quatre contrats froids et copier leur code vaut à peu
  près la copie des mêmes octets depuis le calldata. Toute la différence est le
  calldata, 538 132 contre 55 744.
- Seuil de bascule : 17 vérifications par clé aujourd'hui, 122 après EIP-8037.
  `test/dilithium65_calldata.t.sol` recalcule ces seuils à chaque exécution.
- Deux contrats à déployer et à vérifier sur chaque chaîne, et un choix à
  documenter pour les intégrateurs.
- Règle de mesure : un chronométrage forge autour d'un appel externe compte
  aussi l'appelant qui construit l'argument, soit environ 16 k pour une clé de
  38 Ko, que la transaction paie en calldata et non en exécution. Les deux
  chemins se mesurent contre un appelé qui ne fait rien, et la différence est
  le coût du vérifieur.


## ADR-007 — ML-DSA-65 : clé en calldata seule, chemin SSTORE2 retiré

**Contexte**

ADR-005 a coupé la clé étendue en quatre blobs pour qu'un dépôt tienne sous le
plafond par transaction d'EIP-7825 après EIP-8037. ADR-006 a ajouté, à côté, un
vérifieur qui prend la clé dans le calldata et ne garde rien on-chain.

Les deux chemins coûtent presque la même chose à exécuter. La différence est
ailleurs :

| | pointeurs | calldata |
|---|---:|---:|
| par vérification | ~1 620 000 | 2 107 680 |
| installation d'une clé, aujourd'hui | 8 513 784 | 0 |
| installation d'une clé, après EIP-8037 | 59 202 744 | 0 |

Le seuil de bascule est de 17 vérifications par clé aujourd'hui et de 122 après
EIP-8037. Au-delà, les pointeurs gagnent.

**Décision**

Retirer le chemin SSTORE2. `ZKNOX_dilithium65` est désormais le vérifieur à clé
en calldata, et c'est le seul.

Les cas visés sont le vault d'un particulier, son satellite et un signataire de
Safe. Aucun ne signe plus de 122 fois avec la même clé, et surtout aucun
détenteur n'acceptera de payer 59,2 M de gas d'avance, répartis en quatre
transactions, pour installer une clé. Le chemin pointeurs n'aurait servi qu'à un
vérifieur partagé très sollicité, un pont ou un oracle, qui n'est pas au
programme.

Ce qui disparaît : `storeBlob`, `packKey`, `readPubKeyPacked65`, les constantes
de blob, les quatre contrats SSTORE2, `test/dilithium65_deploy.t.sol` et le
second script de déploiement.

Ce qui reste d'ADR-005 : **le format plat**. La clé est une suite de 36
polynômes `[32][32 mots]` suivie de `tr`, soit 38 112 octets, parcourue par
arithmétique. C'est lui qui a permis à ADR-006 de lire la même clé depuis le
calldata sans réencodage, et il reste le format du vérifieur.

**Alternatives écartées**

- *Garder les deux et laisser l'intégrateur choisir.* Deux contrats à déployer,
  à vérifier et à auditer par chaîne, pour un chemin dont aucun cas connu n'a
  besoin.
- *Un registre `keys[msg.sender] = keccak256(clé)` et `verifyRegistered`.*
  +9 276 par vérification, keccak sur 38 112 octets plus un SLOAD froid, pour
  reproduire un contrôle que l'appelant fait déjà : `ZKNOX_PQAccount7702`
  compare `keccak256(postQKey)` à son `postQKeyHash` à chaque signature.

**Conséquences**

- Un seul contrat à déployer par chaîne, 23 712 octets, marge EIP-170 de 864
  contre 191 pour la variante à pointeurs. La place récupérée absorbera une
  évolution future du noyau.
- Plus rien à installer par clé, donc EIP-8037 cesse de concerner le 65.
- Une vérification coûte 2 107 680 gas, dont 538 132 de calldata pour 41 760
  octets. Le plancher EIP-7623 est à 1 366 170, sans effet.
- `setKey` contrôle la longueur et rend son argument. L'appelant garde ces
  octets comme `pk` et les engage par keccak256, ce que le compte fait déjà.
- Le `signature` d'un UserOperation ERC-4337 atteint environ 41 824 octets, ce
  qui heurtera les politiques de bundler bien avant la limite de 128 Ko du
  mempool. Les chemins relayés, `executeWithHybridSig` et `execTransaction` du
  Safe, ne sont pas concernés.
- Revenir en arrière est possible : ADR-005 et ADR-006 restent dans l'historique
  git, et le format de clé est inchangé.

## ADR-008 — Matvec à deux produits par multiplication sur des lanes scindées, clé 65 lue dans le calldata

**Contexte**

Après ADR-007 le profil du 65 (1 549 610 d'exécution) était : neuf
permutations Keccak 385 k (plancher fixé par FIPS 204 et le helper), douze
NTT 510 k, matvec 429 k, UseHint 110 k, unpackZ 91 k, SampleInBall 69 k,
copie de la clé 22 k. Le matvec était le premier poste hors permutations :
48 produits par mot de clé, chacun payant l'isolement d'une lane de z
(`and` sur un masque de 32 octets) et l'extraction d'un champ de clé
(`shr` puis `and`), soit environ 46 gas par produit mesurés.

**Décision**

1. *Deux produits par `mul`.* La clé reste dans son format (huit champs de 32
   bits par mot, coefficient 8m+f en champ f). Les z transformés et c sont
   écrits par la NTT directe en lanes scindées : pour quatre coefficients, un
   mot pair (c0 en 0, c2 en 64) et un mot impair (c1 en 32, c3 en 96). Contre
   le mot de clé masqué à ses champs pairs (f0 en 0, f2 en 64) ou impairs (f1
   en 32, f3 en 96), une multiplication place c0·f0 en 0 et c2·f2 en 128
   (pair) ou c1·f1 en 64 et c3·f3 en 192 (impair), et les produits croisés
   sur les lanes 1 ou 2. Deux accumulateurs, lanes 0-2 pour l'un, 1-3 pour
   l'autre, fusionnés par masques ; les lanes croisées reçoivent 2^60 à la
   place de q·2^28 pour que la soustraction de c·t1 n'y emprunte jamais
   (douze produits croisés < 2^54), et sont masquées. Les lanes voulues
   gardent exactement la borne de l'ancien noyau (< q·2^30, celle de la
   première passe inverse). 24 `mul` au lieu de 48, un `and` par produit au
   lieu de quatre opérations : 1 094 gas par mot de clé contre 2 230.
2. *La scission est écrite par la dernière passe de la NTT directe*
   (`nttFwMontPackedFusedTbSplit`), qui reconstruit de toute façon le mot
   packé à partir de ses quatre lanes scalaires : écrire les deux mots
   scindés coûte un `mstore` de plus et une passe de scission de moins
   (66 k pour les six polynômes du 65).
3. *La clé du 65 reste dans le calldata.* `calldataload` coûte ce que coûte
   `mload` ; la copie des 38 112 octets et l'expansion quadratique de toute
   la mémoire qui la suivait coûtaient 29 k. `checkPubKeyCalldata65` applique
   la règle de forme de `readPubKeyCalldata65`, puis `dilithiumCore2Calldata65`
   lit A et t1 en place.
4. Dans le même mouvement, `UseHint` passe à un `mul` pour Decompose (exact
   pour tout r < q, vérifié exhaustivement) et un `mul` pour l'empaquetage,
   et `SampleInBall` tire sur un tableau d'octets (`mstore8`) empaqueté une
   fois à la fin. Détail et mesures dans VERSION.md.

**Alternatives écartées**

- *Garder la représentation packée et pré-extraire les champs de clé.* La
  clé est lue une fois par ligne, il n'y a rien à amortir ; l'extraction par
  champ (deux opérations et deux constantes) est le coût que la scission
  supprime.
- *Scission en lanes séparées (un mot par lane).* Déjà mesurée en septembre
  (+26 k sur le 44) : un `mload` à adresse calculée coûte plus qu'un masque.
- *Passe intra-mot de la NTT en Montgomery packé* (deux produits par `mul`
  là aussi) : +2,9 k par transformée et +2,5 Ko par contrat contre les
  `mulmod` scalaires, à cause des constantes de 32 octets ; retirée.
- *Changer le format de clé* (champs de 64 bits, ou colonnes transposées pour
  un produit scalaire par `mul`) : le format est une entrée du contrat, hors
  périmètre, et doublerait le calldata du 65.

**Conséquences**

- `make bench` : 44 NIST 1 189 532 → 1 081 811, ETH 840 309 → 735 767, 65
  1 549 610 → 1 284 828 (+538 132 de calldata inchangés), puis, avec la suite
  du même jour (z lazy, lignes dans les tableaux de z, un pointeur de clé par
  ligne, hints par mot, borne de z accumulée, VERSION.md), 1 047 209 /
  701 975 / 1 241 421. Tailles 24 383 → 24 225 (marge EIP-170 193 → 351),
  20 278 → 20 149, 23 712 → 22 609 (marge 864 → 1 967).
- Signatures des fonctions conservées : `_matvecRowPacked` /
  `_matvecRowPacked65` (forme de référence : scission puis noyau),
  `readPubKeyCalldata65`, `dilithiumCore2Packed65`, `useHintPacked65`,
  `sampleInBallFast` et `sampleInBallFastTau` rendent les mêmes valeurs ;
  les deux `verify` et `setKey` du 65 sont inchangés. Nouvelles fonctions
  internes : `_splitLanes`, `_matvecRowSplit`, `_matvecRowCalldata65`,
  `checkPubKeyCalldata65`, `dilithiumCore2Calldata65`, `_packBallCodes`,
  `nttFwMontPackedFusedTbSplit`.
- `dilithiumCore2Packed` / `dilithiumCore2Packed65` ne transforment plus z et
  c « en place » : les tableaux servent de brouillon aux deux premières
  passes, puis reçoivent les lignes du matvec et leur transformée inverse.
  Aucun appelant ne les relisait. Les lanes de z que `dilithiumCore1Packed*`
  passe au second étage sont lazy (dans (0, 2q)) ; les décodeurs canoniques
  restent la référence des tests.
- La passe intra-mot scalaire et la table de twiddles restent telles quelles ;
  la place EIP-170 regagnée sur le 44 vient du noyau plus court, malgré les
  constantes de l'empaquetage de UseHint.

## ADR-010 — ML-DSA-44 : clé en calldata seule, même forme que le 65

**Contexte**

Depuis ADR-007 le 65 ne connaît qu'une clé passée dans le calldata de chaque
vérification ; le 44 gardait le pointeur SSTORE2 (ADR-002/003) : une
installation de 4 759 850 gas par clé (blob ABI de 22 401 octets), puis une
copie à chaque vérification. Deux formes de clé pour le même code, et le
dépôt de code que l'EIP-8037 propose de porter à 1 530 gas par octet
(≈ 34,7 M pour cette clé) ne laisse au SSTORE2 qu'une niche.

**Décision**

`ZKNOX_dilithium` prend la forme exacte de `ZKNOX_dilithium65` : aucun état,
`setKey(bytes calldata) returns (bytes)` contrôle la longueur et rend la clé,
les deux `verify` prennent les 21 216 octets, en vérifient la forme
(`checkPubKeyCalldata` : vingt mots de longueur à 32 puis un à 64) et lisent
A et t1 en place (`dilithiumCore2Calldata`, `calldataload` dans le noyau de
ligne), tr tranché pour mu. Layout plat identique à celui du 65 : polynôme f
en f·1056 (A[i][j] pour f = 4i + j, t1[i] pour f = 16 + i), `[32][32 mots]`
chacun, puis tr `[64][64 octets]` ; `encodePubKeyFlat(aHat, tr, t1)` en
Solidity, `prepare_pk_for_deployment.py … flat` en Python (le keccak des deux
sorties coïncide), `readPubKeyCalldata` est la lecture de référence des tests.
`ZKNOX_ethdilithium` garde son blob SSTORE2 et `readPubKeyPacked`, que
`Deploy_MLDSA_PK.s.sol` continue de déployer (`run()`) à côté de `flatKey()`.

**Alternatives écartées**

- *Deux chemins dans le même contrat* : déjà écarté pour le 65 (ADR-006) ;
  la marge EIP-170 du 44 (351 octets avant) l'interdisait de toute façon.
- *Compacter la clé pour le calldata* : hors règle (format d'entrée), et
  non rentable (VERSION.md 2026-10-21 (3)).

**Conséquences**

- Par vérification, 269 328 gas de calldata pour la clé (309 468 avec la
  signature, total transaction 1 332 382, plancher EIP-7623 794 510) contre une
  copie d'environ 22 k dans l'ancienne forme : le point mort face au SSTORE2
  est d'environ 19 vérifications par clé aujourd'hui, 140 après EIP-8037.
  L'exécution passe de 1 047 209 à 1 032 792 par la seule conversion (copie
  et expansion mémoire en moins), 1 006 093 avec ADR-011.
- API : `verify(bytes pk, bytes m, bytes sig, bytes ctx)` et
  `verify(bytes pk, bytes32 m, bytes sig)` ont les mêmes signatures, `pk`
  étant la clé et non plus l'ABI-encodage d'un pointeur ; `setKey` rend la
  clé au lieu de déployer. Erreurs : `BadKeyLength`, `BadPubKeyBlob` (forme),
  `InvalidSignatureLength`, `ContextTooLong`, `BadHelper`.
- Tests : `test/dilithium_key.t.sol` (forme de la clé, identité de `setKey`,
  encodeur réciproque du lecteur, égalité avec le blob, rejets, coût d'une
  transaction) ; `dilithium.t.sol`, `dilithiumKATS.t.sol`, `benchmarks.t.sol`
  et `DeployDilithiumInternal.s.sol` passent par `encodePubKeyFlat`.

## ADR-011 — Passe intra-mot inverse repliée dans le matvec, table de twiddles recomposée, sorties en place par modules décalés

**Contexte**

Après ADR-008 chaque ligne du second étage coûtait un noyau de matvec (32 k,
dont la fusion des deux accumulateurs et l'écriture de 64 mots) suivi de
l'inverse complète (43 k, dont 20 k pour le premier bloc, la passe intra-mot
t = 1, 2 qui relit chaque mot, en extrait quatre lanes, fait quatre
`mulmod`, deux `addmod`, trois `shl` et trois `or`). Les noyaux NTT
assemblaient en outre, à chaque bloc de huit mots de la seconde passe, un mot
de sept twiddles à partir de trois sections de la table (25 opérations), et
la passe repliée aurait eu besoin, par corps de boucle, de la moitié d'un mot
de la section t = 2.

**Décision**

1. *Repli.* Les deux accumulateurs d'un mot (lanes 0-2 dans le pair, 1-3 dans
   l'impair) sont ses quatre lanes brutes : la passe intra-mot les prend sur
   la pile, forme `s = e + o` et `d = e + q·2^30 − o` sur les deux moitiés
   (128 bits d'écart) d'un coup, puis les quatre résultats, et écrit le mot
   une fois. Le reste de l'inverse (`nttInvMontPackedTailTb`, les passes B'
   et A' du noyau complet, inchangées) part des mots écrits. Trois noyaux :
   `_matvecRowInvCCalldata`, `_matvecRowInvCCalldata65` (clé en calldata),
   `_matvecRowInvCSplit` (clé en mémoire, ETH), engendrés par le même
   script ; `_matvecRowSplit*` et `nttInvMontPackedRawFusedTb` restent la
   forme de référence (`dilithiumCore2Packed65`, tests).
2. *Sorties en place.* Pour un `mulmod(x, w·2^k, q·2^k)` le résultat est
   `(x·w mod q)·2^k` : le twiddle extrait au bit 64 (bit 128) avec le module
   q·2^64 (q·2^128, q·2^192 pour la lane 3, produit des différences déjà au
   bit 64 par le twiddle au bit 128) livre la lane là où elle va, `addmod`
   de même ; le mot est trois `or`. Les modules sont des constantes de 11,
   19 et 27 octets.
3. *Table.* Les mots 0..7 de chaque moitié de `_TW_MONT` reçoivent les mots
   composés de la seconde passe (t = 16 au bit 0, t = 8 en 32 et 64, t = 4 en
   96..192), que les noyaux ne lisaient pas autrement (la première passe a
   ses twiddles en littéraux) : un `mload` par bloc. Dans la moitié inverse,
   les mots t = 2 ont leurs moitiés permutées (mot j au champ j ^ 4) : les
   quatre twiddles d'un corps de boucle de la passe repliée (deux mots de
   clé, quatre mots de sortie) sont le haut des 32 octets lus à l'octet 16k
   de la section, une lecture non alignée et un pas de 16 octets ; le premier
   bloc du noyau complet change ses décalages constants en conséquence. Les
   tables mémoire des noyaux de référence (`_fwTableMont`, `_invTableMont`)
   ne bougent pas.

**Alternatives écartées**

- *Passe intra-mot en Montgomery packé* (directe) : +1,2 k par transformée,
  +1 Ko ; `mulmod` à 8 gas est imbattable par treize opérations de réduction.
- *Corps de boucle à quatre mots de clé* : −3 / −4,4 k mais +2,3 Ko, hors
  EIP-170.
- *Section t = 2 dupliquée à quatre twiddles par mot* : +1 Ko de table par
  contrat pour le même effet que la permutation des moitiés.

**Conséquences**

- `make bench` : 44 1 032 792 → 1 006 093, 65 1 241 421 → 1 198 467, ETH
  701 975 → 679 733 ; tailles 22 787 (marge 1 789), 23 642 (marge 934), 20 444.
- Bornes : les lanes brutes des accumulateurs restent < q·2^30 (ADR-008) ;
  les décalages de sortie ne changent pas les valeurs, qui restent
  canoniques. `test/NTT_dilithium_mont.t.sol` compare les noyaux Tb au noyau
  packé et aux formes scalaires ; les vérifications complètes (KAT, ACVP,
  ecml-signer) couvrent les tables.
- Le format de `_TW_MONT` est propre aux noyaux `…Tb` ; tout nouveau lecteur
  de la table doit prendre les mots 0..7 composés et la permutation t = 2 de
  la moitié inverse (voir le commentaire de la constante).

## ADR-012 — ML-DSA-87 : vérifieur séparé à clé en calldata, décalages q·2^31 / q·2^32 dans la passe inverse repliée

**Contexte**

ML-DSA-87 (catégorie 5) est demandé sur une branche dédiée, à partir de
`mldsa65-calldata` (ccdc874). Il partage γ1 = 2^19 et γ2 = (q−1)/32 avec
ML-DSA-65 : décodage de z sur 20 bits, Decompose / UseHint et w1Encode sur
4 bits sont identiques. Changent (k, l) = (8, 7), τ = 60, β = 120, ω = 75,
λ = 256 (c~ de 64 octets), la clé étendue (56 + 8 polynômes, 67 680 octets) et
la signature (4 627 octets).

Le noyau de matvec du 65 garde ses lanes brutes sous q·2^30 :
5·(17q)·q + q·2^28 < 8,22·10^15 < q·2^30 = 9,00·10^15. Sept colonnes portent
la borne à 119 q² + q·2^28 = 1,061·10^16. La passe intra-mot repliée forme
`e + q·2^30 − o` sur les paires de lanes (4m, 4m+1) et (4m+2, 4m+3), puis
`o + q·2^31 − s` sur leurs sommes : un écart de 8·(17q−1)(q−1) = 9,55·10^15
entre deux lanes voisines (A à q−1 sur l'une, t1 à q−1 sur l'autre) suffit à
emprunter. Aucun KAT ni fuzz aléatoire n'atteint ces écarts.

**Décision**

1. Contrat séparé `ZKNOX_dilithium87`, forme du 65 (ADR-007) : sans état,
   `setKey` rend la clé, clé lue en place dans le calldata, z décodé en place.
   Pas de chemin SSTORE2 : les 67 680 octets coûtent 13,5 M de dépôt de code
   aujourd'hui et 103,6 M après EIP-8037, sur trois contrats au moins
   (EIP-170) et, après EIP-8037, au moins sept transactions sous le plafond
   EIP-7825 ; rapporté au calldata de la clé (858 840 par vérification), le
   dépôt seul s'amortit en 15 vérifications aujourd'hui et 120 après.
2. Décalages de la passe repliée relevés dans `_matvecRowInvCCalldata87` :
   q·2^31 pour les différences de lanes (`_Q31X2`), q·2^32 pour les
   différences de sommes (sommes < 2,13·10^16 < q·2^32 = 3,6·10^16). Tout
   reste sous 2^56 dans une lane de 64 bits. Les sorties sont réduites mod q
   comme dans le 65 : la queue de l'inverse (`nttInvMontPackedTailTb`) et
   `_TW_MONT` servent telles quelles. Coût nul, ce sont des constantes.
3. Le chemin de référence en mémoire (`dilithiumCore2Packed87`, tests
   seulement, absent du bytecode) passe par le noyau complet partagé
   `nttInvMontPackedRawFusedTb`, qui garde son décalage q·2^30 : les lignes y
   sont réduites mod q avant (`_reduceLanes87`).
4. Les constantes qui dépendent de γ1 / γ2 sont importées de
   `ZKNOX_dilithium65_core_packed.sol` ; seules les bornes de z (`_ZLO87`,
   `_ZHI87`) et `_Q31X2` sont propres au 87. Aucun fichier du 44, du 65 ou de
   l'ETH n'est modifié.
5. `test_matvec_row87_saturated` couvre quatre pires cas (toutes les lanes
   au maximum ; soustraction c·t1 maximale ; écart maximal sur les paires ;
   écart maximal sur les sommes) pour la première et la dernière ligne. Remis
   à q·2^30 ou à q·2^31, chacun des deux décalages le fait échouer alors que
   KAT, ACVP et fuzz aléatoire passent.

**Alternatives écartées**

- Ramener les lanes sous q·2^30 avant la passe (soustraction conditionnelle
  par lane) : quelques opérations par mot sur 512 mots par vérification,
  pour un résultat que les décalages donnent gratuitement (non mesuré).
- Accumuler chaque ligne en deux moitiés (4 + 3 colonnes) : écritures
  doublées, même remarque (non mesuré).
- Paramétrer les noyaux du 65 par le nombre de colonnes : les déroulements à
  colonnes fixes et les décalages en littéraux font la performance, et la
  marge EIP-170 du 65 (934 octets) ne laisse pas de place à une indirection.
- Clé SSTORE2 : voir le point 1.

**Conséquences**

- `make bench` : 1 633 524 (exécution, +36 % sur le 65) ; calldata 934 400 ;
  transaction complète sur le KAT 2 584 979, au-dessus du plancher EIP-7623
  (2 356 840) ; 72 640 octets de calldata, sous les 128 Ko de geth ; runtime
  23 803 octets, marge EIP-170 773.
- Signature de 4 627 octets et clé de 67 680 octets dans un UserOperation
  ERC-4337 : les politiques de bundler sont la limite, comme pour le 65 ; pas
  de limite de consensus.
- Une clé malformée (champs ≥ q) ne lèse que le compte qui s'y est engagé
  par keccak256, comme pour le 65 : le vérifieur ne contrôle que la forme.
- Tout futur noyau à plus de cinq colonnes sur ce layout doit reprendre ces
  décalages ou refaire le calcul de borne.

## ADR-013 — ML-DSA-44 et ETH : couches intra-mot des deux NTT en produits scalaires, table statique, nouveaux fichiers à côté des noyaux partagés

**Contexte**

Après ADR-011 le profil du 44 (1 006 093) se répartit entre neuf permutations
Keccak (385 k, fixées par le helper), cinq NTT directes, quatre lignes de
matvec avec la passe intra-mot inverse repliée, quatre queues d'inverse, le
décodage de z, UseHint et SampleInBall. Dans les NTT, les deux couches
intra-mot (t = 2 et t = 1, celles dont les papillons apparient des
coefficients du même mot) sont les seules à travailler lane par lane : chaque
mot y est relu, ses quatre lanes et ses trois twiddles extraits, puis quatre
`mulmod`, huit `add` / `sub` et le réassemblage. La passe repliée d'ADR-011
avait retiré la relecture côté inverse, pas les `mulmod` par lane.

Demande : réduire le gas du 44 et de l'ETH. Contraintes reprises des séries
précédentes : API, format de clé et vecteurs inchangés ; EIP-170 ; ne pas
modifier le bytecode du 65 ni du 87, dont les marges sont de 934 et 773
octets.

**Décision**

1. *Sens direct.* Les deux couches intra-mot évaluent le résidu
   l0 + l1 X + l2 X² + l3 X³ d'un mot en quatre racines ±b, ±c (a = b² = −c²
   le twiddle t = 2 du mot, b et c ses twiddles t = 1). La lane 3 du produit
   de deux mots de quatre lanes de 64 bits est l0·K3 + l1·K2 + l2·K1 + l3·K0 :
   avec K = [r³, r², r, 1], `mod(shr(192, mul(W, K)), q)` est la valeur en r.
   Deux constantes par mot, K = [ab, a, b, 1] et K2 = [q − ac, q − a, c, 1] ;
   les racines opposées prennent les mêmes constantes sur le mot dont les
   lanes 1 et 3 sont opposées modulo q, `add(xor(W, X13), D13)` avec
   D = −(2^27 − 1) mod q. Bornes : lanes d'entrée < 14 q < 2^27 (six couches
   lazy sur des lanes < 2q), lanes opposées < 2^27 + q, constantes < q, donc
   une somme de lane reste sous 14 q + 3 (2^27 + q) q < 2^52 et aucune lane
   du produit ne déborde sur la suivante.
2. *Fusion avec la seconde passe.* La seconde passe packée (t = 16, 8, 4) ne
   stocke plus ses huit mots par bloc : chacun va directement dans les quatre
   produits, et les sorties, canoniques, sont écrites dans le découpage que
   lit le matvec (mot pair c0 | c2 << 64, mot impair c1 | c3 << 64).
3. *Matvec et sens inverse.* Contre le mot de clé masqué à ses champs pairs
   (f0 au bit 0, f2 au bit 64) le mot pair donne c0·f0 au bit 0 et c2·f2 au
   bit 128 ; contre les champs impairs (f1 en 32, f3 en 96) le mot impair
   donne c1·f1 en 32 et c3·f3 en 160. Décalages q·2^23 sur les lanes voulues
   et 2^48 sur les lanes croisées pour la soustraction de c·t1 ; quatre
   produits plus le décalage restent sous 2^49, les lanes croisées sous 2^50.
   L'accumulateur pair et l'impair décalé de 32 portent alors les quatre
   lanes brutes x0..x3 d'un mot de sortie sur deux lanes de 128 bits ; leur
   somme s et leur différence dd (biais q·2^26) donnent chaque sortie des deux
   couches inverses comme moitié haute d'un produit à deux termes,
   `mod(shr(128, mul(x, T)), q)` avec T = t0 | t1 << 128 :
   y0 = s·[1, 1], y1 = dd·[c′, b′], y2 = s·[q − a′, a′],
   y3 = dd·[q − a′c′, a′b′]. Sorties canoniques, la queue de l'inverse
   (`nttInvMontPackedTailTb`) part des mots écrits sans changement.
4. *Table statique.* `_TW_DOT`, 128 mots dans le code, copiée une fois par
   vérification : mots composés des deux secondes passes repris de
   `_TW_MONT` (0..7 et 72..79), un mot K | K2 << 32 par mot packé (8..71),
   trois mots de paires (t0, t1) par groupe de quatre mots packés (80..127),
   le champ j de chaque moitié servant le mot 4k + j par un `shr` et un
   masque.
5. *Fichiers neufs.* `ZKNOX_NTT_dilithium_dot.sol`,
   `ZKNOX_dilithium_core_dot.sol` et `ZKNOX_shake_compact.sol` s'ajoutent ;
   `ZKNOX_NTT_dilithium_mont.sol`, `ZKNOX_dilithium_core_packed.sol` et
   `ZKNOX_shake_fast.sol`, partagés avec le 65 et le 87, ne sont pas modifiés.
   Les noyaux d'ADR-008 et ADR-011 restent la forme de référence des tests
   (`dilithiumCore2Calldata`, `dilithiumCore2Packed`, `useHintPacked`,
   `_unpackZPackedLazyCalldata`).
6. *Éponge compacte pour le 44.* La table porte `ZKNOX_dilithium` à 24 793
   octets, 217 au-dessus d'EIP-170. Les deux fonctions de bloc de l'éponge
   déroulée (absorption et extraction hors entrée groupée du helper) pèsent
   3,1 Ko pour des chemins que le helper groupé évite presque toujours ;
   réécrites en boucles elles tiennent en 0,6 Ko.
7. *Décodage de z, UseHint, SampleInBall.* Indépendants des produits
   scalaires, livrés dans la même série :
   - z : les 18 octets de deux groupes de quatre champs de 18 bits sont lus
     en un mot, ses octets échangés par paires, puis cinq
     `mulmod(·, K, 2^256 − 1)` (des sommes de rotations) posent les morceaux
     de champs à leur place. Là où deux copies se recouvrent, la retenue
     n'atteint aucun bit gardé par le masque du produit (borne calculée sur
     le masque plein, donc pour toute entrée).
   - UseHint : q − 1 = 88 γ2 ; la partie fractionnaire sur 48 bits de
     (r + γ2 − 1) / (q − 1), multipliée par 44, a HighBits(r) dans ses bits
     hauts et le signe de r0 dans son bit 47 ; un hint déplace y de ±2 γ2
     modulo 88 γ2.
   - SampleInBall (44 et ETH) : les échanges et les signes se font
     directement sur les lanes du polynôme packé.

**Alternatives écartées**

- *Tables construites à l'exécution* à partir de `_TW_MONT` (pas de table
  supplémentaire dans le code) : 19 k + 14 k par vérification.
- *Passe intra-mot directe séparée* : +9,2 k (relecture et stockage de 320
  mots).
- *Modifier les noyaux partagés en place* : change le bytecode du 65 et du
  87, à valider de nouveau contre leurs KAT et sous leurs marges EIP-170.
- *Trois produits par `mul`*, *z sur un seul mot par mot packé* : pas de
  disposition de lanes sans recouvrement des produits voulus.
- *Décodage de z sans étage d'échange* (deux ou trois multiplications) : pas
  de regroupement de morceaux valide.
- *Clé en NTT tronquée* : environ −60 k estimés, change le format de clé.

**Conséquences**

- `make bench` : 44 1 006 093 → 933 224 (−7,2 %), ETH 679 733 → 568 851
  (−16,3 %) ; 65 et 87 inchangés au bit près. Tailles 22 926 (marge 1 650)
  et 22 467 (marge 2 109).
- Précondition du matvec : champs de clé < q et lanes de z, c transformées
  canoniques. Les secondes sont produites par le noyau direct. Les premières
  ne sont pas contrôlées, comme dans ADR-008 et ADR-012 : une clé à champs
  ≥ q peut faire emprunter une lane et rend un résultat faux mais
  déterministe, sans écriture hors des tableaux, ce qui ne lèse que le
  compte qui s'est engagé sur cette clé.
- Les constantes et les bornes sont tenues par
  `pythonref/ntt_mont/model_ntt_dot.py`, qui lit les sources Solidity : table
  recalculée depuis les psirev scalaires, passes directe et inverse contre
  les couches scalaires avec assertion de non-retenue, décodeur, UseHint sur
  tout r < q. `test/dilithium_core_dot.t.sol` tient les noyaux aux formes de
  référence, cas saturés compris.
- Les fichiers `…_dot.sol` sont engendrés (`gen_ntt_dot.py`,
  `gen_core_dot.py` et ses deux gabarits `core_dot_*.sol.in`) : toute
  modification passe par les scripts. `gen_ntt_dot.py` reprend le texte des
  deux passes packées dans `ZKNOX_NTT_dilithium_mont.sol` ; si ce fichier
  change, régénérer.
- Deux formes de la vérification du 44 coexistent (noyaux de référence et
  noyaux en produits scalaires). Le portage sur le 65 et le 87 (de l'ordre
  de −70 k et −95 k) les unifierait ; il demande l'éponge compacte pour
  tenir sous EIP-170 et une nouvelle validation KAT de ces deux contrats.

**Extension au ML-DSA-65 (2026-11-25, 2)**

À la demande de Renaud, le 65 passe sur les mêmes noyaux ; la contrainte de
bytecode ne vaut plus que pour le 87.

- Le noyau direct et la table sont partagés tels quels. Le matvec est le même
  générateur à cinq colonnes (`_matvecRowDotCalldata65`), avec les constantes
  du 44 : cinq produits plus q·2^23 font au plus 4,22·10^14, sous le biais
  q·2^26 = 5,62·10^14 ; les lanes croisées restent sous 2^50. La borne tient
  jusqu'à sept colonnes (5,619·10^14), ce qui laisse le 87 portable sans
  changer les constantes.
- Nouveau fichier `ZKNOX_dilithium65_core_dot.sol` à côté de
  `ZKNOX_dilithium65_core_packed.sol`, que le 87 importe et qui n'est pas
  modifié.
- Décodeur 20 bits : lu sur un mot qui commence un octet avant les 20 octets
  utiles. Ce décalage coupe le flux sur ses octets impairs après l'échange
  par paires, et les huit morceaux d'un groupe tiennent alors en deux
  multiplications ; aligné sur le flux il en faut trois (coût estimé 195
  contre 155 par paire de mots). Précondition : z n'est pas à l'offset 0 du
  calldata, ce qui est acquis derrière un sélecteur (le vérifieur passe
  `signature[48:3248]`). L'octet lu en trop tombe hors de tous les masques.
- UseHint reste `useHintPacked65` : diviser par 2 γ2 avec 16 valeurs de
  HighBits est déjà une multiplication et un décalage, la forme fractionnaire
  ne retire aucune opération du chemin sans hint.
- Éponge compacte et `sampleInBallCompactTau` comme pour le 44 : taille
  23 976 octets, marge 600 (elle était de 934).
- `make bench` : 1 198 467 → 1 113 813 (−7,1 %). Validation : KAT, ACVP,
  vecteurs ecml-signer, `make test_kat100` (118 vecteurs dont les 100 du
  .rsp), fuzz et motifs saturants contre les noyaux de référence.
- À cette étape le 87 garde les noyaux d'ADR-008 / ADR-011 / ADR-012.

**Extension au ML-DSA-87 (2026-11-25, 3)**

À la demande de Renaud, le 87 suit ; les quatre vérifieurs partagent le noyau
direct, la table et les constantes du matvec.

- Matvec à sept colonnes (`_matvecRowDotCalldata87`), constantes inchangées.
  Le pire cas de la branche des différences est une lane à
  q·2^23 − (q − 1)² contre sa voisine à 7 (q − 1)² + q·2^23 : l'écart vaut
  8 (q − 1)² = 5,6185·10^14 et le biais q·2^26 = 5,6240·10^14, soit 0,1 % de
  marge. La borne est exacte, pas statistique : `model_ntt_dot.py` l'affirme
  pour 4, 5 et 7 colonnes, et les motifs 5 et 6 de
  `test_core2Dot87_saturated` l'atteignent. Relever le biais à q·2^27 serait
  gratuit en gas mais changerait la constante partagée, donc le bytecode du
  44, de l'ETH et du 65 déjà validés ; non fait. Toute huitième colonne
  l'exigerait.
- Les décalages q·2^31 / q·2^32 d'ADR-012 ne concernent que le noyau de
  référence `_matvecRowInvCCalldata87`, qui reste dans
  `ZKNOX_dilithium87_core_packed.sol` pour les tests : la passe intra-mot en
  produits à deux termes n'a pas de second niveau de différences.
- Décodeur : celui du 65, constantes importées de
  `ZKNOX_dilithium65_core_dot.sol`, bornes de β = 120.
- Taille 24 137 octets, marge EIP-170 439 (elle était de 773). C'est la plus
  faible des quatre contrats ; toute addition au 87 doit d'abord retirer du
  code.
- `make bench` : 1 633 524 → 1 520 873 (−6,9 %). Validation : KAT, ACVP,
  `make test_kat100_87` (118 vecteurs dont les 100 du .rsp), fuzz et motifs
  saturants contre les noyaux de référence.
- Il n'y a plus de vérifieur sur les anciens noyaux : `dilithiumCore2Calldata*`,
  `_matvecRowInvC*`, `_unpackZPackedLazyCalldata*` et `useHintPacked` (44)
  ne servent plus qu'aux chemins de référence en mémoire et aux tests
  différentiels.

## ADR-014 — Fusion de la fin de la NTT inverse avec UseHint

Les quatre vérifieurs ne consomment les coefficients de l'inverse que pour
calculer w1. Les trois derniers étages et la normalisation par 1/256 sont
composés à la génération à partir des racines inverses de référence. Une
ligne est encodée dès la sortie de l'inverse. Les noyaux qui produisent des
coefficients canoniques restent disponibles pour les tests différentiels.

Pour une lane de 64 bits, soit B = 2^64. Chaque poids w dans [0,q) devient
C = ceil(B w/q). La partie basse de la somme des produits x C approxime
B r/q sur le cercle modulo B, pour r = somme(x w) mod q. Les opérandes
positifs d'une sortie ont une somme < 64q. Les arrondis par excès coûtent
moins de 64q unités de phase. Par récurrence sur les quatre lanes, la retenue
entrante est aussi au plus 64q, car chaque C < B. L'erreur totale est donc
inférieure à 128q + 1 < 2^30 unités, y compris au retour à zéro.

Pour m = 44 ou 16 valeurs de HighBits, on ajoute à la phase
floor(B/(2m)) − 2^33, puis on lit son indice parmi 2m intervalles.
Cet indice vaut exactement 2 HighBits + [LowBits > 0]. En effet q − 1 est
multiple de 2m. Chaque frontière non nulle j q/(2m) tombe entre les entiers
j (q−1)/(2m) et j (q−1)/(2m) + 1, ce qui donne les conventions de FIPS 204
aux centres et aux demi-intervalles. Pour r ≠ 0, la distance à une frontière
vaut au moins B/(2m q). Cette marge couvre le décalage de 2^33, l'erreur de
phase et la troncature de moins de 2^32 unités du décodeur à 44 valeurs. Le
décalage négatif attribue r = 0 à la cellule zéro. Le bit bas donne le sens
du hint, y compris pour le dernier intervalle qui revient à HighBits = 0.

Sur la passe directe à twiddles littéraux, le générateur précalcule
wMont × (−q⁻¹) mod 2^32. Le produit par la lane tient dans 64 bits. La
réduction de Montgomery donne la même valeur et économise un masque.

Mesures sur les mêmes entrées de `test/benchmarks.t.sol`, à partir de
`8430a13`, avec solc 0.8.30, via-IR, Osaka et un million de runs.

| Vérifieur | Gas avant | Gas après | Octets runtime avant | Octets runtime après |
|---|---:|---:|---:|---:|
| ML-DSA-44 | 933 224 | 910 852 | 22 926 | 21 302 |
| ETHDilithium | 568 851 | 542 657 | 22 467 | 20 482 |
| ML-DSA-65 | 1 113 813 | 1 062 312 | 23 976 | 21 638 |
| ML-DSA-87 | 1 520 873 | 1 451 773 | 24 137 | 21 830 |

Les tests `test_gasPerVerification` du dépôt estiment la transaction complète
à 1 237 141, 1 620 382 et 2 403 228 gas pour les variantes NIST 44, 65 et 87.
Le calldata de chaque vecteur est identique avant et après. Les quatre ABI JSON
compilées sont identiques à celles du commit de départ.

`test/phase_hint.t.sol` confronte la sortie de l'inverse au noyau canonique
et force les deux signes d'erreur aux frontières. Avec NumPy,
`pythonref/ntt_mont/model_ntt_dot.py` contrôle les 8 380 417 résidus pour
chacun des deux γ2 aux deux extrémités de l'intervalle d'erreur.

## ADR-015 — Keccak-f[1600] à diagonales de pas deux

Les trois vérifieurs NIST lient par EXTCODEHASH un même contrat généré par
`pythonref/gen_f1600_170.py`. Il faut redéployer le helper puis les vérifieurs
avec sa nouvelle adresse. Le chemin ETH garde son Keccak natif.

Le cœur vient de [pq-ratchets #615](https://github.com/MuncleUscles/pq-ratchets/pull/615).
Il conserve sept mots sur la pile entre les tours. Chaque diagonale traverse
les lignes 3, 2, 4 et 0 en avançant de deux colonnes. Deux fenêtres se
chevauchent sur la ligne 1. La rotation commune diminue de six bits par tour.
Quatre produits fournissent chacun deux rotations avec une seule écriture.

La double entrée de [#44](https://github.com/ZKNoxHQ/ETHDILITHIUM/pull/44)
(`fc7d9f62`) réserve exactement 800 octets de calldata aux 25 mots de 64 bits
complétés par des zéros. Toute autre longueur demande les 136 premiers octets
de SHAKE256. Le cœur lit donc les mots en mémoire. Après lecture, il remet
à zéro les plages [88, 280) et [504, 792) à chaque bloc. Le tampon commence
à 864 et le décalage d'entrée occupe [1024, 1056).

Le coût brut passe de 23 514 à 21 811 gas par permutation. Le dépôt de code
augmente de 1 012 400 gas par rapport à #44. Les 23 299 octets laissent
1 277 octets sous la limite EIP-170. Les [preuves et mesures](test/f1600_replay/README.md)
portent sur le bytecode déployé, avec son empreinte et les deux entrées.

## ADR-016 — Noyaux EVM sans état créés par le constructeur

Après les produits scalaires (ADR-013, ADR-014), un profil du 65 sur KAT 0
(passe intermédiaire 9) montrait 248 802 gas pour les six lignes du produit
matriciel, dont 177 066 de multiplications-additions, 153 913 pour les six
NTT directes et 76 686 pour la fin des inverses, sur 758 310. L'écart entre
ces postes et leur arithmétique tient au calcul des adresses et aux boucles.
Un code en ligne droite, spécialisé par niveau, le supprime, mais il ne tient
pas avec le vérifieur dans les 24 576 octets d'EIP-170.

Le calcul est donc réparti sur deux programmes EVM générés, sans saut, sans
appel externe et sans stockage, qui ne lisent que leur calldata et rendent
un résultat de longueur fixe. La NTT directe déroulée (11 668 octets,
`gen_forward65.py`) sert aux trois niveaux, pour chaque polynôme de z et pour
c. Le noyau matriciel (`gen_matrix65.py`, 20 267, 21 803 ou 24 490 octets
pour le 44, le 65 ou le 87) reçoit les transformées, une ligne de A et son t1,
et rend 64 mots de phases Q0.64 dont le contrat tire w1 avec les hints.

Le constructeur crée les deux noyaux, contrôle leur codehash et garde leurs
adresses en immutables. L'image du noyau matriciel est compressée dans
l'initcode pour rester sous EIP-3860 et son keccak est contrôlé avant
création. Chaque appel est un STATICCALL dont le succès et la longueur de
retour sont contrôlés ; un noyau absent ou une sortie de mauvaise taille
revert avec `HelperCallFailed`. Rien n'est conservé entre deux vérifications
et aucune transformée ne vient de l'appelant : tout est recalculé depuis la
clé étendue et la signature.

Écartés :
- tout le code dans le vérifieur : au-delà d'EIP-170 ;
- noyaux déployés à part et passés au constructeur : il faudrait lier leur
  codehash comme celui du helper Keccak, avec un déploiement de plus par
  chaîne ; la création par le constructeur donne la même garantie ;
- transformées de clé ou de z précalculées et fournies par l'appelant :
  stockage par clé ou confiance dans des données externes.

Conséquences. ABI, formats et stockage ne changent pas, le codehash des
vérifieurs si. Le déploiement d'une implémentation coûte environ deux fois
plus aujourd'hui, et le dépôt d'environ 41 à 46 Ko de code par vérifieur
pèsera davantage si le coût par octet d'EIP-8037 est adopté. Les marges de
taille sont faibles pour le 87 (86 octets sous EIP-170 pour son noyau,
2 054 octets sous EIP-3860 pour l'initcode) : les tests de taille
(`ArithmeticKernels*Test.test_kernelDeployment`) doivent rester actifs. Le 87
garde sept constantes répétées sur la pile (DUP au lieu de PUSH8) pour tenir
sous la limite. Les fichiers des noyaux et des décodeurs sont générés : on
modifie les générateurs, puis on vérifie que la sortie est identique.

## ADR-017 — Comparaison exacte du défi, w1 rendu par les noyaux matriciels, tirage du défi sur un bloc

Décisions de `b530378`, qui étend aux trois niveaux les choix de la passe 15
du 65.

La comparaison finale porte sur les 32, 48 ou 64 octets recalculés et le c~
lu dans le calldata. Le 65 ignore des deux côtés les 16 octets qui suivent
le 48e. Les comparaisons de condensats keccak du 65 et du 87 sont retirées :
leur égalité ne donnait l'égalité des défis que sous une hypothèse de
résistance aux collisions.

Chaque noyau matriciel reçoit le masque de hints de sa ligne, applique
UseHint et rend les octets de w1 de la ligne : 192 pour le 44, 128 pour le
65 et le 87. Le noyau du 87 empaquette sa sortie dans une boucle de quatre
tours, avec une cible de saut constante, pour tenir dans 24 516 octets.
La propriété « sans saut » de l'ADR-016 ne vaut donc plus pour ce noyau ; les
noyaux du 44 et du 65 restent en ligne droite. Une seule NTT directe, bornée,
de 15 983 octets, sert aux trois niveaux ; son image est compressée dans
l'initcode et contrôlée par keccak.

SampleInBall travaille en place sur le premier bloc SHAKE256 pour les trois
niveaux, par lots de 20 tirages pour le 44 et le 87 (le 44 commence par un
tirage nul), par lots de 24 pour le 65. Quand le bloc ne suffit pas, le
polynôme provisoire est effacé et l'échantillonneur en flux recommence. Ce
chemin se teste avec des blocs fabriqués
(`test/oracle_sampleinball_stream.t.sol`).

Le projet `formal/` donne des modèles Lean exécutables et l'égalité, sous
hypothèses explicites, entre le modèle compact et le modèle empaqueté. Le
lien avec Noble et avec le code EVM reste différentiel.

Conséquences. ABI et stockage inchangés, codehash différent. La création
d'une implémentation coûte de 11,1 à 12,0 M gas. Marges EIP-170 des noyaux
matriciels : 1 242, 244 et 60 octets. ETHDilithium garde l'ancien décodeur du
44, inchangé depuis `7cf3811` et sorti du harnais oracle, qui teste le
décodeur du 44 NIST.

## ADR-019 — Clé en format de transport devant les vérifieurs, choisi à chaque transaction

**Contexte**

Glamsterdam, dont Hegotá hérite les prix, porte le plancher du calldata à 64 gas par octet (EIP-7976) et le dépôt de code à 1 530 gas par octet (EIP-8037). Rejouées sous ces règles, les 300 transactions de vérification des vérifieurs V23 paient toutes le plancher : 1 538 968, 2 677 656 et 4 653 976 gas aux niveaux 44, 65 et 87, environ le double des reçus d'aujourd'hui. La clé étendue occupe 89 à 93 % du calldata, et le plancher laisse au moins 48 gas d'exécution par octet déjà payés.

La clé étendue dépense 32 bits par coefficient de 23 bits et transporte la matrice que FIPS 204 tire de 32 octets. ADR-007 avait retiré le stockage de la clé des vérifieurs, et les clés compilées dans le code sont traitées sur la branche `keyspecific2`.

**Décision**

Un contrat frontal sans état, `ZKNOX_mldsa_wire`, devant les trois vérifieurs. Il reconstruit la clé étendue en mémoire à partir d'une clé de transport, appelle le vérifieur du niveau et rend deux mots : la valeur magique d'`ISigVerifier.verify` et keccak256 de la clé étendue.

- La clé de transport est `mode | masque | [rho] | tr | t1 | A`. Le mode donne le niveau et la forme de t1. Le masque dit, pour chaque polynôme de la matrice, s'il est fourni en entier ou commencé par RejNTTPoly.
- Un polynôme fourni est 32 mots de huit champs de 23 bits. Un polynôme commencé par RejNTTPoly porte un octet b ≥ 1, puis les mots que les b premiers blocs SHAKE128 ne remplissent pas. Un bloc sans rejet remplit sept mots et retire 161 octets, pour 22 458 gas d'exécution. Le cinquième bloc d'un polynôme n'a plus que quatre mots à remplir : l'encodeur s'arrête à quatre blocs par polynôme et commence par les polynômes dont les quatre premiers blocs ne rejettent rien.
- t1 voyage sous la forme à 10 bits de la clé FIPS et est transformé en chaîne (416 octets de moins par polynôme, 23 300 à 23 500 gas), ou déjà transformé, en champs de 23 bits.
- Le transport se choisit à chaque transaction. L'engagement du compte porte sur la clé étendue, que tous les transports redonnent.
- Un seul déploiement sert les trois niveaux. SHAKE128 passe par l'entrée brute du helper Keccak-f[1600] de chaque vérifieur, lu par `f1600Helper()`. Un appel qui échoue ou ne rend pas 800 octets arrête la vérification.
- La transformée de t1 est le texte de `nttFwMontPackedDotTb` dont `pythonref/ntt_mont/gen_wire_ntt.py` réécrit les deux bouts : elle lit quatre coefficients de 10 bits dans le calldata par multiplication et écrit les mots de la clé étendue. Elle garde les 2 560 premiers octets de la table.
- La longueur d'une clé dépend de ce que ses blocs acceptent. Le frontal contrôle que la clé finit exactement avec son dernier polynôme. Les bits réservés du mode, un bit de masque au-delà de k·l et un compte de zéro bloc sont refusés.

Retirés depuis la première version de cet ADR (zip 1.0.0, jamais poussé) :
- le polynôme dérivé en entier, remplacé par le compte de blocs ;
- la clé de 20 octets qui désignait un compte dont le code contenait la clé, et les formes à mots étendus qui l'accompagnaient. Le frontal n'utilise plus EXTCODECOPY.

Écartés :
- lire une clé à 23 bits dans les noyaux des vérifieurs : nouveau format de clé, donc nouveaux engagements dans les comptes, trois codehash à changer et les noyaux émis par le backend Lean à reprendre ;
- tirer toute la matrice de rho et ne transporter que la clé FIPS : 80 à 280 permutations à 21 742 gas, bien au-delà de ce que le plancher laisse libre ;
- les blobs : l'EVM ne lit pas un blob, et le précompilé d'évaluation coûte 50 000 gas par élément de champ ;
- l'opcode KECCAK256 comme générateur de la matrice : ce ne serait plus la clé de FIPS 204 ;
- la permutation recopiée dans le frontal : quelques centaines de gas par bloc pour 17 ko de code en plus ;
- une fonction Yul par mot de 23 bits : solc ne l'insère pas en ligne, environ 7 300 gas de plus au niveau 65 ;
- un frontal par niveau : trois dépôts de code au lieu d'un.

**Conséquences**

- Sur 100 clés par niveau sous les règles de Glamsterdam, le meilleur transport est `t10b4` au 44, `t10b16` au 65 et `t10b37` au 87 : 982 073, 1 617 237 et 2 751 384 gas, soit 36,2 %, 39,6 % et 40,9 % de moins que V23, et 4,0 %, 4,2 % et 3,5 % de moins que la première version. Sous les règles d'aujourd'hui : 11,0 % de moins au 65 (`t23b0`), 14,7 % au 87 (`t10b0`), et V23 reste le moins cher au 44.
- Les niveaux 44 et 65 sont à quelques centaines de gas du plancher : 161 et 445 gas au-dessus en moyenne, 679 et 1 138 au plus. Le niveau 87 est au plancher pour ses 100 clés.
- Le frontal ajoute de l'exécution : 76 500, 134 532 et 238 647 gas pour `t23b0` par rapport à V23 en direct. Un reçu au plancher ne la montre pas. Une transaction qui exécute davantage par ailleurs doit dériver moins de blocs : par un proxy ERC-1967, un bloc de moins aux niveaux 65 et 87. Au-delà d'environ 0,71, 1,48 et 2,78 millions de gas de charge utile, la clé étendue de V23 redevient le calldata le moins cher.
- Face à une clé compilée dans le code (branche `keyspecific2`, chiffres du README de main à `37b6312`, par un proxy ERC-1967) : sous les règles de Glamsterdam la clé de transport ramène la transaction générique à 990 417, 1 627 032 et 2 761 624 gas, contre 466 621, 547 637 et 724 691 pour la clé compilée. Le dépôt par clé, 80 à 212 millions de gas, se rembourse en 154, 127 et 105 transactions, contre 75, 65 et 55 face à la clé étendue.
- Un compte a deux intégrations. Il compare le second mot de retour à son engagement sur la clé étendue, et le transport reste libre. Ou il prend le frontal comme `ISigVerifier` et engage la clé de transport qu'il passe, sans changement de son code : le transport est alors fixé jusqu'au prochain `setKey`.
- Le frontal ne contrôle pas que les champs fournis sont sous q. Comme les vérifieurs, il ne fait confiance à une clé qu'à hauteur de l'engagement de l'appelant.
- Les vérifieurs V23 ne changent pas : mêmes codehash, même ABI, même clé étendue. Le frontal pèse 14 834 octets.
- Dans une transaction à frames d'EIP-8141, un vérifieur de contrat s'exécute en contexte pur : un seul contrat, aucun appel hors précompilés. Ni les vérifieurs V23 ni le frontal n'y tournent tels quels, et le mempool public n'admet que les vérifieurs du protocole.
- Le frontal n'a pas de modèle Lean. Ses garanties sont différentielles : outillage JS, expanseur Python indépendant, flux SHAKE128 fabriqués, campagne de 61 mutations.

## ADR-020 — Blocs SHAKE128 de la matrice dérivés par quatre (frontal `ZKNOX_mldsa_wire4x`)

**Contexte**

Sous les règles de Glamsterdam, le frontal `ZKNOX_mldsa_wire` (ADR-019) équilibre plancher et exécution : chaque bloc SHAKE128 dérivé en chaîne retire 161 octets de calldata (10 304 gas de plancher) et coûte une permutation Keccak-f[1600] du helper du vérifieur, environ 22 500 gas avec sa lecture. Les polynômes de la matrice sont indépendants : leurs SHAKE128 n'ont aucune dépendance entre eux.

**Décision**

- Une permutation Keccak-f[1600] à quatre voies, écrite pour ce dépôt dans `bench/key-specific/keccak4x/keccak4x.py` à partir de la disposition de `src/ZKNOX_shake4x.sol` (quatre états dans un mot de 256 bits). Disposition entrelacée : le bit z de l'état k est au bit 4z + k du mot, de sorte qu'une rotation de 64 bits des quatre voies est une rotation du mot entier de 4s bits, sans masque. Theta, pi et chi ne changent pas ; les constantes de tour sont étalées en quartets.
- Un helper à part, sans état : calldata l'état de 800 octets, retour l'état permuté puis les 21 voies du débit en champs de 64 bits (1 472 octets), obtenues par six échanges delta par mot. Osaka : boucle de deux tours, 7 764 octets (`test/f1600x4.hex`), 49 627 gas par appel mesurés dans revm. Bogota : 24 tours déroulés, réécrits par `deep/resident.py` pour EIP-8024, 22 780 octets (`test/f1600x4_8024.hex`), 43 673 gas par appel.
- Un nouveau frontal `ZKNOX_mldsa_wire4x`, à côté de `ZKNOX_mldsa_wire` qui ne change pas. Même rôle, même ABI, même haché de clé étendue. Le format de transport ne diffère que par la place des comptes de blocs : un octet par polynôme dérivé, en f croissant, entre t1 et A, au lieu d'un octet en tête de chaque polynôme. Le frontal connaît ainsi tous les polynômes à dériver avant d'en lire un. Une clé sans polynôme dérivé est la même dans les deux formats.
- Les polynômes dérivés sont pris par groupes de quatre en f croissant ; un appel du helper par bloc fait avancer les quatre. Le groupe s'arrête dès qu'aucun polynôme ne prend de bloc de plus. Un dernier groupe d'un ou deux polynômes passe par le helper du vérifieur, bloc par bloc. Le constructeur prend l'adresse du helper à quatre voies en quatrième argument ; zéro fait tout passer par le helper du vérifieur.

Écartés :
- garder le format de `ZKNOX_mldsa_wire` : la place de chaque compte dépend de ce que les blocs du polynôme précédent remplissent, il faudrait dériver avant de savoir quoi dériver ;
- la disposition en champs de 64 bits (état k aux bits 64k..64k+63) : 53 000 gas par permutation sur Osaka, 47 000 sur Bogota, contre 44 700 et 38 700 en entrelacé, que la conversion du débit (environ 4 500 gas) ne rattrape pas ;
- la permutation déroulée sur Osaka : 52 500 gas pour 44 ko de code, au-delà de la limite de 24 576 octets ;
- modifier `ZKNOX_mldsa_wire` : ses preuves Lean portent sur son bytecode actuel.

**Conséquences**

- Sur 100 clés par niveau, par un proxy ERC-1967, sous les règles de Glamsterdam : 979 866, 1 552 610 et 2 596 221 gas pour `t10x4b1e1`, `t10x7b3e3` et `t10x27b2e2`, contre 990 417, 1 627 032 et 2 761 624 pour le meilleur transport de `ZKNOX_mldsa_wire` : -1,1 %, -4,6 % et -6,0 %. En direct : 973 720, 1 541 919 et 2 580 602 contre 982 073, 1 617 237 et 2 751 384.
- Sous les règles d'Osaka, aucun gain : le meilleur transport n'y dérive aucun bloc (`t23x0` au 65, `t10x0` au 87). Les écarts de 856 et 4 650 gas aux niveaux 44 et 87 viennent du code compilé du nouveau frontal, pas du helper.
- Sur Bogota, un appel du helper à quatre voies fait avancer quatre polynômes d'un bloc chacun pour environ 49 000 gas, lecture des quatre blocs comprise, contre environ 4 × 22 500 par le helper du vérifieur. Le compte froid du helper (3 000 gas sous EIP-8038) est payé une fois par transaction.
- Déploiement, une fois pour toutes les clés et les trois niveaux : helper 1 705 371 gas sur Osaka, 35 412 596 sur Bogota ; frontal 4 769 347 et 34 244 341.
- Les deux helpers à quatre voies (`lean/X4`) et le nouveau frontal (`lean/W4`) sont prouvés en Lean à partir de leur bytecode : aux trois niveaux et pour tout transport valide, `verify` accepte si et seulement si ML-DSA.Verify accepte. Restent hors des preuves le constructeur du frontal, le revert sur une clé de transport mal formée et le gas. Autres contrôles : vecteurs Forge (`test/mldsa_wire4x.t.sol`), 1 200 clés de transport aléatoires sur les 300 clés du banc (`bench/mldsa/tx/fuzz_expand4x.py`), helper contre une Keccak-f Python sur des états aléatoires.
