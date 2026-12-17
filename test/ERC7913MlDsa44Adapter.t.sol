// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {Test, console} from "forge-std/Test.sol";
import {ISigVerifier} from "InterfaceVerifier/IVerifier.sol";
import {ZKNOX_dilithium} from "../src/ZKNOX_dilithium.sol";
import {BadPubKeyBlob, KEY_BYTES} from "../src/ZKNOX_dilithium_core_packed.sol";
import {q} from "../src/ZKNOX_dilithium_utils.sol";
import {ERC7913MlDsa44Adapter} from "../src/ERC7913MlDsa44Adapter.sol";
import {DeployPKContract} from "../script/Deploy_MLDSA_PK.s.sol";
import {F1600Helper} from "./F1600Helper.sol";

/// @dev Configurable mock verifier returning arbitrary raw bytes, reverting/panicking, or attempting SSTORE.
contract MockRawReturnVerifier {
    enum Mode {
        RETURN_RAW,
        REVERT_CUSTOM,
        REVERT_BOMB,
        PANIC_DIV_ZERO,
        ATTEMPT_SSTORE
    }

    error MockBoom();

    Mode public mode;
    bytes public rawReturn;
    uint256 public sstoreProbe;

    function setReturnRaw(bytes calldata data) external {
        mode = Mode.RETURN_RAW;
        rawReturn = data;
    }

    function setRevertCustom() external {
        mode = Mode.REVERT_CUSTOM;
    }

    function setRevertBomb(bytes calldata data) external {
        mode = Mode.REVERT_BOMB;
        rawReturn = data;
    }

    function setPanicDivZero() external {
        mode = Mode.PANIC_DIV_ZERO;
    }

    function setAttemptSstore(bytes calldata data) external {
        mode = Mode.ATTEMPT_SSTORE;
        rawReturn = data;
    }

    fallback() external {
        if (mode == Mode.REVERT_CUSTOM) {
            revert MockBoom();
        }
        if (mode == Mode.REVERT_BOMB) {
            bytes memory rev = rawReturn;
            assembly ("memory-safe") {
                revert(add(rev, 32), mload(rev))
            }
        }
        if (mode == Mode.PANIC_DIV_ZERO) {
            uint256 zero = 0;
            uint256 x = 1 / zero;
            assembly ("memory-safe") {
                mstore(0, x)
                return(0, 32)
            }
        }
        if (mode == Mode.ATTEMPT_SSTORE) {
            ++sstoreProbe;
        }
        bytes memory out = rawReturn;
        assembly ("memory-safe") {
            return(add(out, 32), mload(out))
        }
    }
}

/// @notice Unit and fuzz tests for `ERC7913MlDsa44Adapter` against real `ZKNOX_dilithium` (NIST FIPS 204 ML-DSA-44).
///         Uses deterministic FIPS 204 pure-mode signatures for `DeployPKContract.flatKey()` (seed `test/seed.sol`
///         `Constants.SEED_POSTQUANTUM_STR`) so no external signer FFI is required.
contract ERC7913MlDsa44AdapterTest is Test {
    bytes4 internal constant MAGIC = ISigVerifier.verify.selector;
    bytes4 internal constant INVALID = bytes4(0xffffffff);

    bytes32 internal constant MSG_1 = 0x1111222233334444111122223333444411112222333344441111222233334444;
    bytes32 internal constant MSG_2 = 0x2222333344445555222233334444555522223333444455552222333344445555;

    // Deterministic NIST FIPS 204 ML-DSA-44 pure-mode (empty context) signatures under SEED_POSTQUANTUM_STR.
    bytes internal constant SIG_1 =
        hex"eb5444cf5a9c148fe6fc422aeef0c8fe48f84743dce17cd4b5bfc5479ba57521c575e041d583cc4d67b0b045ac7f7fe678252e61dbc41b41868f790bc36199b8db955cd0897930e38a7904f113df5e0453b05cdab1c22d519ee129b58cbb874ebeb38149f463cb67cec08080028a9eba0bdee3960fd9328d5e36574b5808ec020205c4a10f627b3fd435f0728e954799485fa4fbf2b15b60e9e9f4b4628d770bf823a4b3d0639577b3348ba485b49740220f3ff786c80b00aff89bd2416d7942eb5a997a47705ab9683163aa83e55d2eb7af887dddb1df03b04f08af0a9efb7e8300b6e07830a313c1cc3e05f6c867ba6a8427dfa0a5596b2eb56e4e2544ca63760f926eff566338235a888883d66667e6ad503a69f08f4e5d48a5949600ece2b9d109cda8e31f615b64f755bcb20e162bca2ac56bd83736f733ea16f8110a91efd65adaf7d2fba465665f3d5b42c31d363c74c1ed35bd7758969e623278fb51ebb4e3159e2d70ce24c22365e9e9f0ff0f10ff7c7fee662d1a2f9ebd19dc1b7b1ad1374bf1a5cb1e910daeb36036e555ffbe101109776e0f09fe142724a7332a6bd93659da21f018ee030fb01d61a21dc0db9abd1d9c6f23f8ce6be3b90b38503bfedc575311c83a8553f023c7c1ef2f9a65686911b7b3a5906c22e06d45c2d7984f37bf6862da728ba222f9eac0f93472ac32eebd0e9184985893dfb18471b6cefffe19c4f84f998fd75a6ad3eba6170b8b9f16983a2dc71aa797cc3cb0a6921c7e475c4d0f51b64d1fba2aaa17f2ee62c7773e5309c904c3c935d9db29821a1506d7a1b8bd70569ff4a7fdb95124492d0a7ed2c30737f8aaad591fbdee149a1eb13c7c08f159a5713a6269627284e8704cae3c695fcb77cefcbd10ef040ed29f6eca87cb1331e2a40ac5ed4a579d02af3ec14f422e051f368e7f573b1222d3ed17849a3d2fb9f7ceae2988efbe489dd24088fcf7ba2be8d6be48c180d5fdca128ea0bb0b1c63edf918f4e46d01573507494dff489af400cf78be2d9a95cc81756196646ca036465d3002350b0a49d256d52626a6a73f105afe12295eec9ad42aa40da392873587816530cbc1687955d748a9763011933386bcc0411aacb77376105793400ecb2506b0b056667caf071ba70edcdf1bc7407a7311b3dbb535556b89204d87ee02569649e5dfa0cd05bdcb42afafac9a8dc2c78a7216b8a5c343a43bedbe4252dbf92c799143ab6f6b3758484cc7a18fd1272cc8e7f3b393735f278e8053e4d57f65a7b796e3bee81422c30a6854950a1931715076c4272e8c92ba614b68c13bdfaca016416906011ec6352faae872b3b95c75057cfd33350a55551c250ced2571e73d2010242c788ce116294075917b08d17727bdd02ff4dec05a8d8d474f374f9b7f43f1f346dc7766ed652274784c694c25813f3c156882a9e7476a978272e8d05d2b4ce6b0dead81a1de40d6c9f52d142aa1f01ee9e3f58ca1098b1a17f3251b63ab78b58538868206528a9b19a2d87d37c7cde0e4ffa42c29aea702dc6051ede84c67f6a965bbe33312de130bc1398e5eb390aa39371ca3b0112c835e0714f3c6d354128de70c203b48f07f8b1d5fb55d7ac48b521681463631a645e2be1c22f07fa749b424fe0963c7025b9c2c152903c5eab80f1fb1cb915927fdef3150a7ba0e2a8fce19511dc140bf32580534450c41827a364f8d41fcf2ac6242c1463b5c9cf63760db5376002ea226f027922515938616cc24fc7b99d4b1f51712718da7fc97390c857af4716e1ccbbd9b92985d45fddebdd8c1f0db6e00078860484ec98ee78816326f53c32401499665b2364b8626cde7e17f2584bd2291edfbe0d4899489ad4733a37814361e7edc056a4f1633f13ca50f1380b8f83b442cbf2a24f866c6bf0aeac3fdb40b8de771403f9369a150c742e16280451c6c3374e1bb5a76d919901fc762df4c27e6a56026ad86f84e5d253f47fdae3bab58e9eeba290cafc7b9b5a09a5cd25a4ed4f36fceed287ba6fa2d9851569b2f30a7f366fdbc4d89bc5555845924966b6318e13fc48c440554fd9c91fbd28b24ccc75ec7604dd34ad0e00880f4c1567fb8b57d132850a00e0d7e02fc0730d9e908a56cdc2796b9287d1c11aa40627391ca50f1acce5f580a902ec52ba748818345c29a1e8ffbcd324136233e77cc56f5fefbb1a96ab83c3f6b57e27c89b44795e19d4fea343f4e06966cc964deac53b849ef0775da2c7d7948f6dc1a9ff4b6773cadc0891a7fc2f65cc4e8ff0a1519d5a287377cb25a5a0fbd0eb5a158f5886a9611340673fa9eb507f1f3371eb6623b1d5d2f9e6bbc092eeec2e479e945afb6ce5a6d79f1057236e823ad73187c15c6b8464db224d37346e51914db48109453e9451f41042f851c25123b410d4ec07aa3da0f7754000d3f160b4564db4cb32c7b3cc0b97481e082e68873ab466af1bab9d66f851e47b11c7143aa676b68d75ed312f833fafd1b5096504db4d16b9ff5de0dc5f715da3f921bf74e813beb81b75e7edebb0f1be9264472562de88481c0fb0780895122c50edfaf3e2b447b9203cab2123a7dbd985af619cdfa5cb5eb0044e86b3839b9b12a8fc81fe801e1232f8f3117b5004382c88f99d6fb717d951f1777dde7b7b274a69a3581cba80c798259c7c4004c5396f4c8e961c0ed1cfff263b7fb67252af3de8d98adef7d23886d087b73f17dba3328fe3a9cffb243d0b11e06a5aaa20436293546ac84e2b817d6804dd7d87c995534b59ebe8a15b325a3b6256288045a1a7b2879bb8b9cbfe4c4fad515026779c3e8f2a74f27ae7e089f92ce00138bff5c727cb26d0cc29163b63bf45041bbfd32b620fac406b823844720268803d2baad99c19e9aa455b71ad1d9192bed62e9876499a9b192865bd8172417977c3fcd381bdd2b2f20bb36609f9a4615dccdc9158111b3f9d7a0c7ab11cf24297649622f0daabaadf1ea9ca6801473986f69acac95a3d5957145cbfd1b09bd5d3e0382b72700c72abcc3ad2ca6a14b2d64991cd5eb8901f88cfcb0b0f8a0051fdd33ae3ee52b7384cff43f08027ff0beab94337dbbaccb68cf8ffdd0c6b98c5991dbbf32b5b514c0dad44d7ec5eb980172332d46b9343f525b3a10dcc114ebce081df1fd5ddb53e4866664d103107c604d121423a71671b666e7367b15394e89fc458ff0f8d6e69b3ae9796a3d3c3b8613382a14e55f6070daba0e16e65f155a07f0b764522392f17850cbf8bfb4d95e1ab3f2da41ebab6edada2aeef342eb21220adeadf855792d24ca6d7f2b4352797c9ca7adb4b6ced0d9e8fe13182347545e687e83888a8c98abb0b3c6d1e6eafd262c3f4e64748ea2bcc7d9e0ec1f204967707584999ba1cbd5e7f2f5f60000000000000000000000000000000f243141";

    bytes internal constant SIG_2 =
        hex"c3e82498d94464408dd670d406e9742f33a7c3e7996b96ab321c17dfb978731b6c33760a64959c5c334751eb17ff111dbea03b2649cc8d205c9396ce6ca13ff3a89ca051e5b028e9de89098d12596a1344c8b26aedbf55fd90c5ecec0193b6bc8e8c1dc54a58bf58f5d4aa44248a6d6ca85bc23aabb1149e9ede9811c46793d200d0bc4ce596190f09dd00b39277119a12ee2074d55740500d6a98a7e7d9eeb44db057d6195228944eea4742fec7db8e652b26f2b5196e95371bdffe1b6fd4d8abe00ce9af089eca9e6d2f3e70d24c7c4d98752866b8966867f9201c799881e0ee6d5e667aa6fbb3ae49ce0aa7203d9ea203fce82abaf9ef3f90ce82063a09cb9abc8248faa7c867fbc0274b1293aebc0128d73098b70940e627370e850f049856f4f9f1df1180ecccedc927fd827977eb4f50d8a080d1e8fcb981217f6d939fff27ff9b1795b7df618784aa51537c8805e1044d3962d392a9f8e071e169fc5480c2f88f24226aac1d7686ef9b3f6b2132f2864efe73361549ff5099d49fb7e6de3c971a166cc8a3bc2a01f1644c7c6c669980d6fec26da72bcd45ba805174986f27377ee2ed35dd8c1f24ae7cd05c7fdf48b601228d16bf532833a95804e55e39ea13e3906ddf30251c7f64d6af2380f97c1ae3c37f8e63ab918277eb710b8247a8360b04d757611cc1c16b7fe198d33cf5c566e13a873d88aae7cad3056da02676e888444198dd9bacf87194d849d1ecffbbde138275925ef6ef30442caab5b27fa60364cdbee7d1cc90b1b6b1c898c0fc0a8b0e86889d44b2504e08b670bf5b2c600544b93e629f1acd8777a76a89adfc87b36659a60f7fb598d7a081b3e6193037dcc8b4bba033f67b92fb6725d41795a149301e5a6ef97ef7e30e471954092f0f62cad964715a1c9a96decd378b4cac82c1ffe855a04edfa0fd43aeaed1f04b16dec2fbaeb17a332312b92aef9f7d6d0111ee44ec084adafcae83d0f0b15c506261579e2754abfe9991dfb905e4c2d56acb723c57d2d6a4883cccf41e74d5ce2dd9bc535f958036541defb0a9ea8e425faf347db80df6bbeea99c519d8587adebcfbae976cacb7f4577221b84fa7dcc981ff40376a79530a8d9d7d18b41c3b1f474e0dca44c5ccc2d434a5de354358bf3867bd6303f615ce047f9a3d679171b8151849b17d25299917e22975ba3af4f19e0c41eaaaa71ee393d51e9558dad13695c786dffd461b2a4c1ea8c5225d561f20cffba2db0e35331648611a0dafb7d502ae196e85781e4f42dadca1b3169c4d9acac355bce171383e7e99e78670b0af2fbdfd5377e6e1dd9c4f5e6a1fb8df126bfcadfd24e230d728bc60fcd17d3df42a8e03526316c274df0aa5db3576e394177d2547d2aeb5f31f8fe08725acc8e15cecfc051382697331e6389334e2fa75acb748d9e8c2ac50532df106fb93ebed03a9a2581be65460f6f0db3a43b9bc2e611acd9312ab37adf10af3be547114434453544bb34684d32864bd1181fb7e8d25d89ba86bc3851c0614929fcb0a3edf3d1ce7b4da617044b402ed30998b7fa8ed14e7a70f6c9e58dfd7373042bb75840373a96efca1898af197510f11b92694319bec405e6ddb48e44020c76af2ad114716604618c576b3e90d6d66d5e89616a6e99aa11942b38a324772dd1eb865f624cc8b04edf53e328cb6fae1624f1b20c68e94114e70032d0a80a84094a2eda3c92cc006d44dbb934413ff6ad83fb87324ea807181dd504279550429c0c6a86fc2ce9edaaa411945f57d0fb63711ccaf235430cc7c091e37fe968ba9946ba34f86a2bdb857cade480759a15d4648c56bde80d4c82a179c27dec8055bbe29659484b2ac91165064914d77b16d8ed422bcd229fdc2ca448019dbb3e0041f65dd4a8fa1f6cea4bf3025867127e53d785080c9e22cd96c607db95553d6b94d34dfbb42e33f17290310c49cf8bc90d92bfaeaf761728bd34f6525b39d68e7a1951b511853dd364673f0618849897cc18dba0816337f56a04fe25b56fed02aaa483a7d0323c93863ff6f1161a604ea70bce9493667474f3d6f876186b128f963ef650129fb95cfd02d7b7773a9039db915b9d93cefa39bb7c5dbabdefdc95a9e5991290ec59e055d70e5bb8aa0494d47a796fcc1d5cabea8123db44355eecc8226861f5ea5b5eb866d0a4c20fcd86e6b7c97f5dcc8de7c4221c1c6d45a15f5f12134ad9230a7e686f431cadcf42e8d5f58c15b4e82cd97c4cacb6d1b10fa880151b729e8780493437655cbd9ff59228eccb831c8b63113752cb2ee06ebed15b00f664081c2c349b31a63952be0b982f34812a0c7416cbc765fdfeb2d54757ea42ba47e33442125c3b82ded87d85102ee145b675fe28b56eeb7a35cd125ea8b199949c23a65f4adc077f16ee7ebf051e37da29ece883bf1935df7147012bbdffa88dcc72a000888880a3e312a373d251603fd615d2a22dba567790c4355cd97cfb7360fe94dfe205de945a5f065f08ea0817cc67ac84d19892041a5331a7cef55a0cee855b0d9ef7132847cd94034bb108cc608ad74491ec79ae81050b8c9cf4f03ea064a0252b2cd99c7744a3b0721d44f813e4996fa1b0f4f7604c659a5107aa6c7ad31f5417fd5f5c20f6398ee36c9f5b5e128b100110350b2a3241ef2517e72779322c37769b984b6ae535a6f4a638d324c2880b8ff0e454d5d495a79c7eb43e25be7fed59eec053d0b20bd7a1f39be1ba3548025089fe625667cd1eef38499e27a59215e084e328f5623257c8e6b083f65462e16aed15aa496a2815b95c5714596603b57034ee1d935bb4348a0d8c75ded48a1bde049a6a305973b042b76cb3e7a03bb7bf207fe3263f0b58d45ed9689fa46c34c89a6eb8712037bdd38ddd55fe6ab18141f09598b05604ac1c05cebc2e3ed7a2bfdfa91cfa82b3ac13220d200792559bb62cd7b2a042258aeda6039079608f1a1289703b149596ae9913063e9d17532bcedb75d221c450119ae8dec50ee14d241bf608046888ccc7752c8756dc4335066fc13c14f9e083be21bb782ce12f9bab0780ea954f228173f367272dcfa8daebdfc2608cc17dab0a8278993e5c51d264f879a82bb096471024862102ada2a2682f3a9ea4ebbf36b05393386003d3a0d81ab0d57860a1de8d6f6748948c94d6cd1e346a342832fbdc8a6123614691a788061a1381de35c57d726dc4394d8fd223228672947f5de56a69b98b9095e42595a73ed4b7e7099dd8bb37c92703a342964ca4a36d2da308968e399f5d550272c1e9599a90d64917a31bf45f001e28294a627892cbe80f131636464f52649e9fa8c9d0ebecf81261698498b0bdc6dbe8eaf8fa113a4e888ea1b3b9dddeecf000000000000000000000000000000000000000000000000000000000000a1a2733";

    ZKNOX_dilithium internal dilithium;
    ERC7913MlDsa44Adapter internal adapter;
    bytes internal expandedPk;
    bytes internal pkCommitment;

    function setUp() public {
        dilithium = new ZKNOX_dilithium(F1600Helper.deploy(vm));
        adapter = new ERC7913MlDsa44Adapter(address(dilithium));
        expandedPk = new DeployPKContract().flatKey();
        pkCommitment = adapter.setKey(expandedPk);
    }

    /// @dev Writes `laneVal` into 32-bit lane `lane` (0 = least significant, 7 = most significant)
    ///      of the 256-bit word at `wordByteOffset` inside `blob`.
    function _setLane(bytes memory blob, uint256 wordByteOffset, uint256 lane, uint32 laneVal) internal pure {
        uint256 word;
        assembly ("memory-safe") {
            word := mload(add(add(blob, 32), wordByteOffset))
        }
        uint256 shift = lane * 32;
        word = (word & ~(uint256(0xffffffff) << shift)) | (uint256(laneVal) << shift);
        assembly ("memory-safe") {
            mstore(add(add(blob, 32), wordByteOffset), word)
        }
    }

    function _getLane(bytes memory blob, uint256 wordByteOffset, uint256 lane) internal pure returns (uint32) {
        uint256 word;
        assembly ("memory-safe") {
            word := mload(add(add(blob, 32), wordByteOffset))
        }
        return uint32((word >> (lane * 32)) & 0xffffffff);
    }

    function test_constructor_revertsOnZeroCodelessOrEip7702Verifier() public {
        address eoa = address(0xBEEF);
        address delegated = address(0x7702);
        vm.etch(delegated, abi.encodePacked(hex"ef0100", address(dilithium)));

        vm.expectRevert(abi.encodeWithSelector(ERC7913MlDsa44Adapter.InvalidVerifier.selector, address(0)));
        new ERC7913MlDsa44Adapter(address(0));

        vm.expectRevert(abi.encodeWithSelector(ERC7913MlDsa44Adapter.InvalidVerifier.selector, eoa));
        new ERC7913MlDsa44Adapter(eoa);

        vm.expectRevert(abi.encodeWithSelector(ERC7913MlDsa44Adapter.InvalidVerifier.selector, delegated));
        new ERC7913MlDsa44Adapter(delegated);

        assertEq(MAGIC, bytes4(0x024ad318));
        assertEq(adapter.DILITHIUM_VERIFIER(), address(dilithium));
        assertEq(adapter.PK_HASH_LEN(), 32);
        assertEq(adapter.EXPANDED_PK_LEN(), KEY_BYTES);
        assertEq(adapter.RAW_SIG_LEN(), 2420);
        assertEq(adapter.SIGNATURE_LEN(), KEY_BYTES + 2420);
    }

    function test_setKey_returnsCommitmentAndRejectsMalformedOrNonCanonicalBlob() public {
        assertEq(pkCommitment.length, 32);
        assertEq(bytes32(pkCommitment), keccak256(expandedPk));

        vm.expectRevert(BadPubKeyBlob.selector);
        adapter.setKey("");

        vm.expectRevert(BadPubKeyBlob.selector);
        adapter.setKey(new bytes(KEY_BYTES - 1));

        vm.expectRevert(BadPubKeyBlob.selector);
        adapter.setKey(new bytes(KEY_BYTES + 1));

        vm.expectRevert(BadPubKeyBlob.selector);
        adapter.setKey(new bytes(KEY_BYTES));

        bytes memory badPolyHeader = bytes.concat(expandedPk);
        badPolyHeader[7 * 1056 + 31] = 0x21;
        vm.expectRevert(BadPubKeyBlob.selector);
        adapter.setKey(badPolyHeader);

        // Dirty upper byte in polynomial header word must also fail.
        bytes memory dirtyPolyHeader = bytes.concat(expandedPk);
        dirtyPolyHeader[7 * 1056] = 0x01;
        vm.expectRevert(BadPubKeyBlob.selector);
        adapter.setKey(dirtyPolyHeader);

        bytes memory badTrHeader = bytes.concat(expandedPk);
        badTrHeader[20 * 1056 + 31] = 0x3f;
        vm.expectRevert(BadPubKeyBlob.selector);
        adapter.setKey(badTrHeader);

        // Exact boundary checks across all 8 lanes: q - 1 is accepted, q / 0x00800000 / 0xffffffff are rejected.
        for (uint256 lane = 0; lane < 8; ++lane) {
            bytes memory maxValid = bytes.concat(expandedPk);
            _setLane(maxValid, 32, lane, uint32(q - 1));
            assertEq(bytes32(adapter.setKey(maxValid)), keccak256(maxValid));

            bytes memory eqQ = bytes.concat(expandedPk);
            _setLane(eqQ, 32, lane, uint32(q));
            vm.expectRevert(BadPubKeyBlob.selector);
            adapter.setKey(eqQ);

            bytes memory bit23 = bytes.concat(expandedPk);
            _setLane(bit23, 19 * 1056 + 32 + 31 * 32, lane, 0x00800000);
            vm.expectRevert(BadPubKeyBlob.selector);
            adapter.setKey(bit23);

            bytes memory maxU32 = bytes.concat(expandedPk);
            _setLane(maxU32, 32, lane, type(uint32).max);
            vm.expectRevert(BadPubKeyBlob.selector);
            adapter.setKey(maxU32);
        }
    }

    function test_verify_validSignaturesAcrossDistinctDigests() public view {
        bytes memory envelope1 = abi.encodePacked(expandedPk, SIG_1);
        assertEq(envelope1.length, 23636);

        uint256 gStart = gasleft();
        bytes4 res1 = adapter.verify(pkCommitment, MSG_1, envelope1);
        uint256 gasUsed = gStart - gasleft();
        assertEq(res1, MAGIC);
        console.log("ERC7913MlDsa44Adapter.verify gas (valid):", gasUsed);

        bytes memory envelope2 = abi.encodePacked(expandedPk, SIG_2);
        assertEq(adapter.verify(pkCommitment, MSG_2, envelope2), MAGIC);
    }

    function test_verify_rejectsWrongDigestFlippedBitWrongKeyAndBadLengths() public view {
        bytes memory envelope1 = abi.encodePacked(expandedPk, SIG_1);

        // 1. Cross-digest rejection
        assertEq(adapter.verify(pkCommitment, MSG_2, envelope1), INVALID);
        assertEq(adapter.verify(pkCommitment, MSG_1, abi.encodePacked(expandedPk, SIG_2)), INVALID);

        // 2. Single-bit flips across c~, z, and h
        uint256[3] memory flipOffsets = [uint256(KEY_BYTES + 0), uint256(KEY_BYTES + 1000), uint256(KEY_BYTES + 2419)];
        for (uint256 i = 0; i < flipOffsets.length; ++i) {
            bytes memory flipped = bytes.concat(envelope1);
            flipped[flipOffsets[i]] ^= 0x01;
            assertEq(adapter.verify(pkCommitment, MSG_1, flipped), INVALID);
        }

        // 3. Wrong commitment key and all-zero 32-byte key (uninitialized account storage edge case)
        bytes memory wrongKey = abi.encodePacked(bytes32(uint256(bytes32(pkCommitment)) ^ 1));
        assertEq(adapter.verify(wrongKey, MSG_1, envelope1), INVALID);
        assertEq(adapter.verify(new bytes(32), MSG_1, envelope1), INVALID);

        // 4. Single-bit flip inside expandedPk fails commitment check
        bytes memory mutatedPkEnvelope = bytes.concat(envelope1);
        mutatedPkEnvelope[100] ^= 0x01;
        assertEq(adapter.verify(pkCommitment, MSG_1, mutatedPkEnvelope), INVALID);

        // 5. Non-canonical key and signature lengths
        assertEq(adapter.verify("", MSG_1, envelope1), INVALID);
        assertEq(adapter.verify(new bytes(31), MSG_1, envelope1), INVALID);
        assertEq(adapter.verify(new bytes(33), MSG_1, envelope1), INVALID);
        assertEq(adapter.verify(pkCommitment, MSG_1, ""), INVALID);
        assertEq(adapter.verify(pkCommitment, MSG_1, new bytes(23635)), INVALID);
        assertEq(adapter.verify(pkCommitment, MSG_1, new bytes(23637)), INVALID);
    }

    function test_verify_rejectsNonCanonicalKeyAliasingAndCatchesInnerReverts() public {
        // Case A: ERC-7913 key-aliasing regression (`orig + q` in A_hat[0][0] lane 0).
        // Because `_matvecRowDotCalldata` reduces mod q with lane headroom, `ZKNOX_dilithium` accepts `orig + q`
        // directly, which would otherwise create >= 2^3072 distinct ERC-7913 commitments for one honest keypair.
        bytes memory aliasedPk = bytes.concat(expandedPk);
        uint32 origCoeff = _getLane(aliasedPk, 32, 0);
        _setLane(aliasedPk, 32, 0, origCoeff + uint32(q));
        bytes memory aliasedKey = abi.encodePacked(keccak256(aliasedPk));
        assertTrue(bytes32(aliasedKey) != bytes32(pkCommitment));

        // Prove the raw verifier accepts the aliased key, while the adapter rejects it in both setKey and verify.
        assertEq(dilithium.verify(aliasedPk, MSG_1, SIG_1), MAGIC);
        vm.expectRevert(BadPubKeyBlob.selector);
        adapter.setKey(aliasedPk);
        assertEq(adapter.verify(aliasedKey, MSG_1, abi.encodePacked(aliasedPk, SIG_1)), INVALID);

        // Case B: Corrupted polynomial header triggers BadPubKeyBlob() on ZKNOX_dilithium directly,
        // while adapter returns 0xffffffff without reverting.
        bytes memory badHeaderPk = bytes.concat(expandedPk);
        badHeaderPk[7 * 1056 + 31] = 0x21;
        bytes memory badHeaderKey = abi.encodePacked(keccak256(badHeaderPk));

        vm.expectRevert(BadPubKeyBlob.selector);
        dilithium.verify(badHeaderPk, MSG_1, SIG_1);
        assertEq(adapter.verify(badHeaderKey, MSG_1, abi.encodePacked(badHeaderPk, SIG_1)), INVALID);

        // Case C: All-zero 21,216-byte blob with matching commitment also triggers BadPubKeyBlob() directly.
        bytes memory zeroPk = new bytes(KEY_BYTES);
        bytes memory zeroKey = abi.encodePacked(keccak256(zeroPk));

        vm.expectRevert(BadPubKeyBlob.selector);
        dilithium.verify(zeroPk, MSG_1, SIG_1);
        assertEq(adapter.verify(zeroKey, MSG_1, abi.encodePacked(zeroPk, SIG_1)), INVALID);

        // Case D: Out-of-range coefficient (0xffffffff) in a valid-header blob returns 0xffffffff without reverting.
        bytes memory badCoeffPk = bytes.concat(expandedPk);
        _setLane(badCoeffPk, 32, 7, type(uint32).max);
        bytes memory badCoeffKey = abi.encodePacked(keccak256(badCoeffPk));
        assertEq(adapter.verify(badCoeffKey, MSG_1, abi.encodePacked(badCoeffPk, SIG_1)), INVALID);

        // Case E: Real ZKNOX_dilithium BadHelper() revert (e.g. helper codehash mismatch) is caught via staticcall.
        uint256 snap = vm.snapshotState();
        vm.etch(dilithium.f1600Helper(), hex"00");
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        dilithium.verify(expandedPk, MSG_1, SIG_1);
        assertEq(adapter.verify(pkCommitment, MSG_1, abi.encodePacked(expandedPk, SIG_1)), INVALID);
        vm.revertToState(snap);
    }

    function test_verify_neverRevertsOnMalformedInput(bytes memory key, bytes32 digest, bytes memory sig) public view {
        assertEq(adapter.verify(key, digest, sig), INVALID);
    }

    /// @dev Fuzzes exact-length (21,216 B) mutated expanded keys with matching keccak256 commitment
    ///      so every run exercises canonicality validation and/or `ZKNOX_dilithium.verify`.
    function test_verify_neverRevertsOnMutatedCommittedBlob(uint256 offset, uint8 xorMask) public view {
        vm.assume(xorMask != 0);
        bytes memory mutatedPk = bytes.concat(expandedPk);
        mutatedPk[offset % KEY_BYTES] ^= bytes1(xorMask);
        bytes memory mutatedKey = abi.encodePacked(keccak256(mutatedPk));

        assertEq(adapter.verify(mutatedKey, MSG_1, abi.encodePacked(mutatedPk, SIG_1)), INVALID);
    }

    /// @dev Fuzzes exact-length (2,420 B) mutated raw signatures against a valid committed expanded key.
    function test_verify_neverRevertsOnMutatedRawSig(uint256 offset, uint8 xorMask) public view {
        vm.assume(xorMask != 0);
        bytes memory mutatedSig = bytes.concat(SIG_1);
        mutatedSig[offset % 2420] ^= bytes1(xorMask);

        assertEq(adapter.verify(pkCommitment, MSG_1, abi.encodePacked(expandedPk, mutatedSig)), INVALID);
    }

    function test_verify_catchesRevertingMalformedReturnbombAndEnforcesStaticcall() public {
        MockRawReturnVerifier mock = new MockRawReturnVerifier();
        ERC7913MlDsa44Adapter mockAdapter = new ERC7913MlDsa44Adapter(address(mock));

        // Use canonical `expandedPk` so every call passes canonicality validation and reaches `mock`.
        bytes memory key = pkCommitment;
        bytes memory sig = abi.encodePacked(expandedPk, SIG_1);

        // 1. Inner custom error revert -> 0xffffffff
        mock.setRevertCustom();
        assertEq(mockAdapter.verify(key, MSG_1, sig), INVALID);

        // 2. Inner 64 KB revert bomb (bounded staticcall never copies revert payload) -> 0xffffffff
        mock.setRevertBomb(new bytes(65536));
        assertEq(mockAdapter.verify(key, MSG_1, sig), INVALID);

        // 3. Inner arithmetic panic -> 0xffffffff
        mock.setPanicDivZero();
        assertEq(mockAdapter.verify(key, MSG_1, sig), INVALID);

        // 4. Empty, 4-byte unpadded, and 31-byte truncated returndata -> 0xffffffff
        mock.setReturnRaw("");
        assertEq(mockAdapter.verify(key, MSG_1, sig), INVALID);

        mock.setReturnRaw(abi.encodePacked(MAGIC));
        assertEq(mockAdapter.verify(key, MSG_1, sig), INVALID);

        mock.setReturnRaw(new bytes(31));
        assertEq(mockAdapter.verify(key, MSG_1, sig), INVALID);

        // 5. 64-byte returndata (even with valid first word) -> 0xffffffff
        mock.setReturnRaw(abi.encode(MAGIC, uint256(0)));
        assertEq(mockAdapter.verify(key, MSG_1, sig), INVALID);

        // 6. 64 KB returnbomb (bounded 32-byte staticcall never copies excess returndata) -> 0xffffffff
        bytes memory returnBomb = new bytes(65536);
        returnBomb[0] = MAGIC[0];
        returnBomb[1] = MAGIC[1];
        returnBomb[2] = MAGIC[2];
        returnBomb[3] = MAGIC[3];
        mock.setReturnRaw(returnBomb);
        assertEq(mockAdapter.verify(key, MSG_1, sig), INVALID);

        // 7. Dirty trailing padding on bytes4 and right-aligned selector -> 0xffffffff
        bytes32 dirtyMagic = bytes32(MAGIC) | bytes32(uint256(1));
        mock.setReturnRaw(abi.encode(dirtyMagic));
        assertEq(mockAdapter.verify(key, MSG_1, sig), INVALID);

        mock.setReturnRaw(abi.encode(bytes32(uint256(uint32(MAGIC)))));
        assertEq(mockAdapter.verify(key, MSG_1, sig), INVALID);

        // 8. STATICCALL enforcement: inner SSTORE fails cleanly without mutating state
        mock.setAttemptSstore(abi.encode(MAGIC));
        assertEq(mockAdapter.verify(key, MSG_1, sig), INVALID);
        assertEq(mock.sstoreProbe(), 0);

        // 9. Exact canonical 32-byte selector return succeeds
        mock.setReturnRaw(abi.encode(MAGIC));
        assertEq(mockAdapter.verify(key, MSG_1, sig), MAGIC);
    }
}
