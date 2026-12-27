# ML-DSA-65 DF · DFX

La cible de 484 000 gas reste ouverte sur Osaka, où DFQ65X2 ([slab](slab/README.md)) est à 491 426,47 gas. Dans le profil Bogota, DFQ65G2 est à 482 816,47 gas et DFQ65G3 ([deep](deep/README.md)) à 478 832,47 gas. DFX reprend la clé spécialisée DF. Les six contrats de ligne, le répertoire, tr, le slot 0 et les deux surcharges de verify sont conservés. Le paramètre de clé reste vide et setKey revert comme dans DF. Le banc injecte un relais minimal avec le slot d’implémentation ERC-1967. Il simule les bascules par écriture du slot. La gouvernance et les autorisations de mise à jour restent hors du banc.

## Résultats

Chaque ligne résume 100 transactions séparées de 3 492 octets de calldata sur des condensats signés de 32 octets. Chaque triplet utilise exactement la même racine. Geth evm t8n 1.17.12-unstable-b3564aed-20261220 a rejoué les deux profils. Le nom Hegotá du banc DF correspond au profil Bogota de cette version. Il ne préjuge pas du tarif final. Le test probe.mjs Bogota renvoie invalid opcode pour 0x21. Les deux profils exécutent SHAKE en logiciel.

| Profil | DF | DFX helper V20 | DFX helper Pair25 | Min–max DFX | Reçu DFX moyen |
|---|---:|---:|---:|---:|---:|
| Osaka | 524 803,31 | 517 597,47 | 517 423,47 | 516 866–518 101 | 592 227,87 |
| Bogota | 529 303,31 | 521 297,47 | 521 123,47 | 520 566–521 801 | 589 927,87 |

Exécution à froid par le proxy, après soustraction des frais intrinsèques effectivement contrôlés par intrinsic.mjs sur chaque échantillon. Le reçu inclut le coût des données et la base de 21 000 ou 15 000 gas. Ces consommations ne sont pas des limites de gas à fournir. Les frais de déploiement et d’enregistrement sont séparés.

| Profil | Implémentation DF | DFX neuve | Helper neuf | Installation DF par clé en moyenne |
|---|---:|---:|---:|---:|
| Osaka | 10 104 507 | 10 116 507 | 3 587 563 | 23 642 275,56 |
| Bogota | 73 632 277 | 73 740 071 | 26 588 135 | 170 675 013,56 |

Le prix d’installation compte les six créations, hors proxy et écriture du pointeur. Une clé DF existante ne demande aucune réinstallation. Les colonnes Kinstall des fichiers bruts concernent le témoin K31 créé pour conserver les mêmes adresses que dans le banc DF. Les mesures de chaque appel figurent dans fast/logs/{Osaka,Bogota}.csv. Les fichiers logs/ documentent la référence historique.

## Changements mesurés

L’implémentation embarque les noyaux de transformation directe et inverse. Leur adresse immuable est celle de l’implémentation déjà chaude après DELEGATECALL. Les deux sélecteurs internes sont bloqués en appel délégué. Les noyaux restent accessibles en lecture directement sur l’implémentation. Le générateur reloge les sauts avant émission. Le runtime de 24 417 octets laisse 159 octets sous EIP-170. Le terminal reste un contrat séparé.

Le décodeur et les hints viennent de V25. Les 64 premières lectures de l’inverse utilisent directement les données de l’appel. Les étages suivants conservent les registres de pile et la fusion de fin de V25. Le helper SHAKE issu de Pair25 Fusion économise 174 gas à lui seul. Le gain total inclut les accès froids évités et le déroulage des appels de ligne.

| Appel Osaka 0 | Gas DFX |
|---|---:|
| Hints | 1 712 |
| Cinq réponses | 73 250 |
| NTT du challenge | 12 239 |
| Terminal Kronecker | 46 428 |
| Six lignes spécialisées | 96 564 |
| Six inverses et encodage | 62 808 |
| SHAKE complet | 187 421 |
| Hôte, proxy et frais d’appel résiduels | 37 238 |
| Total | 517 660 |

Source du profil individuel dans fast/logs/profile.txt, transaction valide 2, dernière séquence de 24 appels. Les coûts enfants excluent les frais portés par le parent.

### Kronecker et Pair25

DF utilise cinq coefficients de 23 bits espacés de 49 bits, avec un décalage initial de 11 bits pour les réponses et une extraction à 207 bits. Le générateur lit K31 et émet des PUSH28 pour les cinq coefficients. Le terme du challenge est calculé séparément pour deux positions. La précomposition est décrite dans METHOD.md.

Pair25 stocke les six coefficients sur 19 octets avec un pas de 25 bits. Le microbenchmark fast/pair.py sépare les colonnes paires et impaires à l’enregistrement, puis évalue deux produits à pas de 50 bits par position. Sur 1 024 paires contrôlées, le calcul spécialisé coûte 83 gas contre 72 pour DF. Cela représenterait 8 448 gas de plus sur 768 paires, hors transposition et inverse. Cette comparaison porte sur ces deux noyaux isolés. Elle ne constitue pas une mesure de transaction Pair25.

## Reproduction

Utiliser Linux amd64, Python 3.12, Node 24, npm, solc natif 0.8.30+commit.73712a01 et la version Geth ci-dessus. Voir README.md pour le lien Geth. Libérer le port 8559. Depuis bench/key-specific, lancer les commandes suivantes.

```bash
python3 -m venv .venv
source .venv/bin/activate
python3 -m pip install eth-utils==6.0.0 'eth-hash[pycryptodome]==0.8.0' pyrevm==0.3.7
EVM=/chemin/vers/evm bash replay-x.sh
python3 fast/results.py
```

Le script fast/build.py compile src/DFX.sol en IR, insère les noyaux puis produit fast/DFX.yul et artifacts/DFX.bin. **Ne pas déployer le Solidity intermédiaire seul.** Ajouter à l’initcode l’adresse du helper encodée ABI. Le générateur utilise les fragments Verity archivés comme entrées. Le rejeu ne reconstruit pas les preuves Lean.

Le script vérifie les empreintes des binaires, les ABI et les layouts, 1 809 sorties SHAKE, 600 cas de hints, 3 584 cas aux bornes des réponses, 871 paires de challenges, 2 048 lignes différentielles et le microbenchmark Pair25. Anvil contrôle les deux surcharges, les messages et signatures modifiés, les contextes, les longueurs, les clés erronées, les changements de version et le retour arrière. Geth contrôle les sélecteurs sur les appels valides et le rejet des messages modifiés. Les appels supplémentaires de profilage se rejouent avec node profile-x.mjs Osaka après export de EVM. Les tests sont ciblés sur ML-DSA-65. Ce prototype n’a pas fait l’objet d’un audit ni d’une preuve d’équivalence du bytecode final.
