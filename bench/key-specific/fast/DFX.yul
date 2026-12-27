object "DFX_434" {
    code {
        {
            /// @src 2:1109:15495  "contract DFX is ISigVerifier {..."
            mstore(64, 288)
            if callvalue() { revert(0, 0) }
            let programSize := datasize("DFX_434")
            let argSize := sub(codesize(), programSize)
            let memoryDataOffset := allocate_memory(argSize)
            codecopy(memoryDataOffset, programSize, argSize)
            if slt(sub(add(memoryDataOffset, argSize), memoryDataOffset), 32)
            {
                revert(/** @src -1:-1:-1 */ 0, 0)
            }
            /// @src 2:1109:15495  "contract DFX is ISigVerifier {..."
            let value := mload(memoryDataOffset)
            if iszero(eq(value, and(value, sub(shl(160, 1), 1))))
            {
                revert(/** @src -1:-1:-1 */ 0, 0)
            }
            /// @src 2:1109:15495  "contract DFX is ISigVerifier {..."
            constructor_DFX(value)
            let _1 := mload(64)
            let _2 := datasize("DFX_434_deployed")
            codecopy(_1, dataoffset("DFX_434_deployed"), _2)
            setimmutable(_1, "35", mload(128))
            setimmutable(_1, "81", mload(160))
            setimmutable(_1, "84", mload(192))
            setimmutable(_1, "86", mload(224))
            setimmutable(_1, "88", mload(256))
            return(_1, _2)
        }
        function panic_error_0x41()
        {
            mstore(0, shl(224, 0x4e487b71))
            mstore(4, 0x41)
            revert(0, 0x24)
        }
        function allocate_memory_2131() -> memPtr
        {
            memPtr := mload(64)
            let newFreePtr := add(memPtr, 4032)
            if or(gt(newFreePtr, sub(shl(64, 1), 1)), lt(newFreePtr, memPtr)) { panic_error_0x41() }
            mstore(64, newFreePtr)
        }
        function allocate_memory(size) -> memPtr
        {
            memPtr := mload(64)
            let newFreePtr := add(memPtr, and(add(size, 31), not(31)))
            if or(gt(newFreePtr, sub(shl(64, 1), 1)), lt(newFreePtr, memPtr)) { panic_error_0x41() }
            mstore(64, newFreePtr)
        }
        /// @ast-id 222 @src 2:3492:5090  "constructor(address helper) {..."
        function constructor_DFX(var_helper)
        {
            /// @src 2:3625:3646  "K_MATRIX_SIZE > 24576"
            let expr := 0
            /// @src 2:3625:3693  "K_MATRIX_SIZE > 24576 || K_JOIN_SIZE > 24576 || K_FRONT_SIZE > 24576"
            let expr_1 := /** @src 2:3625:3646  "K_MATRIX_SIZE > 24576" */ 0
            /// @src 2:3625:3693  "K_MATRIX_SIZE > 24576 || K_JOIN_SIZE > 24576 || K_FRONT_SIZE > 24576"
            expr_1 := /** @src 2:3625:3646  "K_MATRIX_SIZE > 24576" */ 0
            /// @src 2:3621:3713  "if (K_MATRIX_SIZE > 24576 || K_JOIN_SIZE > 24576 || K_FRONT_SIZE > 24576) revert BadLength()"
            expr := /** @src 2:3625:3646  "K_MATRIX_SIZE > 24576" */ 0
            /// @src 2:3745:3760  "helper.codehash"
            let expr_2 := extcodehash(var_helper)
            /// @src 2:3787:3852  "runtimeHash != F1600_CODEHASH && runtimeHash != PACKED_CODEHASH65"
            let expr_3 := /** @src 2:3787:3816  "runtimeHash != F1600_CODEHASH" */ iszero(eq(expr_2, /** @src 2:1403:1469  "0xc81c32521076a8d972e911488f29316721043e88b33e02914caae8432b89c20b" */ 0xc81c32521076a8d972e911488f29316721043e88b33e02914caae8432b89c20b))
            /// @src 2:3787:3852  "runtimeHash != F1600_CODEHASH && runtimeHash != PACKED_CODEHASH65"
            if expr_3
            {
                expr_3 := /** @src 2:3820:3852  "runtimeHash != PACKED_CODEHASH65" */ iszero(eq(expr_2, /** @src 2:1716:1782  "0xd5ff9291ffbbe66c45ff6f7efc67c0f83a74a9f4d7d50c83d8b2583d7eda62c0" */ 0xd5ff9291ffbbe66c45ff6f7efc67c0f83a74a9f4d7d50c83d8b2583d7eda62c0))
            }
            /// @src 2:3787:3889  "runtimeHash != F1600_CODEHASH && runtimeHash != PACKED_CODEHASH65 && runtimeHash != ROTATED_CODEHASH65"
            let expr_4 := expr_3
            if expr_3
            {
                expr_4 := /** @src 2:3856:3889  "runtimeHash != ROTATED_CODEHASH65" */ iszero(eq(expr_2, /** @src 2:1834:1900  "0x06761ae3e9735f6f5975a80c0660d47b5c924fc0a92d922c2d23d0c8c048050b" */ 0x06761ae3e9735f6f5975a80c0660d47b5c924fc0a92d922c2d23d0c8c048050b))
            }
            /// @src 2:3787:3937  "runtimeHash != F1600_CODEHASH && runtimeHash != PACKED_CODEHASH65 && runtimeHash != ROTATED_CODEHASH65..."
            let expr_5 := expr_4
            if expr_4
            {
                expr_5 := /** @src 2:3909:3937  "runtimeHash != V8_CODEHASH65" */ iszero(eq(expr_2, /** @src 2:1947:2013  "0x6ddf2ced9f45c4a38cc8f93e8a7c3c013e94a45b62c2c3896c7f269bb692b7dd" */ 0x6ddf2ced9f45c4a38cc8f93e8a7c3c013e94a45b62c2c3896c7f269bb692b7dd))
            }
            /// @src 2:3787:3969  "runtimeHash != F1600_CODEHASH && runtimeHash != PACKED_CODEHASH65 && runtimeHash != ROTATED_CODEHASH65..."
            let expr_6 := expr_5
            if expr_5
            {
                expr_6 := /** @src 2:3941:3969  "runtimeHash != V9_CODEHASH65" */ iszero(eq(expr_2, /** @src 2:2060:2126  "0xb1b189d5daa3c09b526ca35ff5d782eed073108138a0c6188a3ebb89f47b23f9" */ 0xb1b189d5daa3c09b526ca35ff5d782eed073108138a0c6188a3ebb89f47b23f9))
            }
            /// @src 2:3787:4002  "runtimeHash != F1600_CODEHASH && runtimeHash != PACKED_CODEHASH65 && runtimeHash != ROTATED_CODEHASH65..."
            let expr_7 := expr_6
            if expr_6
            {
                expr_7 := /** @src 2:3973:4002  "runtimeHash != V10_CODEHASH65" */ iszero(eq(expr_2, /** @src 2:2174:2240  "0x3e87716e13b86e854910646d73f45764704a412f184c5ed1c6156da2b0cf140e" */ 0x3e87716e13b86e854910646d73f45764704a412f184c5ed1c6156da2b0cf140e))
            }
            /// @src 2:3787:4051  "runtimeHash != F1600_CODEHASH && runtimeHash != PACKED_CODEHASH65 && runtimeHash != ROTATED_CODEHASH65..."
            let expr_8 := expr_7
            if expr_7
            {
                expr_8 := /** @src 2:4022:4051  "runtimeHash != V11_CODEHASH65" */ iszero(eq(expr_2, /** @src 2:2288:2354  "0x3887c9b449193b5816638742deb138713fa49577974539fbcc9277daf9bd7722" */ 0x3887c9b449193b5816638742deb138713fa49577974539fbcc9277daf9bd7722))
            }
            /// @src 2:3787:4084  "runtimeHash != F1600_CODEHASH && runtimeHash != PACKED_CODEHASH65 && runtimeHash != ROTATED_CODEHASH65..."
            let expr_9 := expr_8
            if expr_8
            {
                expr_9 := /** @src 2:4055:4084  "runtimeHash != V12_CODEHASH65" */ iszero(eq(expr_2, /** @src 2:2402:2468  "0x0ed45f823cd9a23087461dca35288173381ed0b62915045407264162a732ed72" */ 0x0ed45f823cd9a23087461dca35288173381ed0b62915045407264162a732ed72))
            }
            /// @src 2:3787:4117  "runtimeHash != F1600_CODEHASH && runtimeHash != PACKED_CODEHASH65 && runtimeHash != ROTATED_CODEHASH65..."
            let expr_10 := expr_9
            if expr_9
            {
                expr_10 := /** @src 2:4088:4117  "runtimeHash != V15_CODEHASH65" */ iszero(eq(expr_2, /** @src 2:2516:2582  "0x03440886b64c40b07f7984f9a69ffefaf038104d2007f2480f372b38a58d9e3c" */ 0x03440886b64c40b07f7984f9a69ffefaf038104d2007f2480f372b38a58d9e3c))
            }
            /// @src 2:3787:4166  "runtimeHash != F1600_CODEHASH && runtimeHash != PACKED_CODEHASH65 && runtimeHash != ROTATED_CODEHASH65..."
            let expr_11 := expr_10
            if expr_10
            {
                expr_11 := /** @src 2:4137:4166  "runtimeHash != V16_CODEHASH65" */ iszero(eq(expr_2, /** @src 2:2630:2696  "0x63eabb9d6c6b4fa3fc89423c512c0e856547e02b2837863e8dd81a6a84c88832" */ 0x63eabb9d6c6b4fa3fc89423c512c0e856547e02b2837863e8dd81a6a84c88832))
            }
            /// @src 2:3787:4199  "runtimeHash != F1600_CODEHASH && runtimeHash != PACKED_CODEHASH65 && runtimeHash != ROTATED_CODEHASH65..."
            let expr_12 := expr_11
            if expr_11
            {
                expr_12 := /** @src 2:4170:4199  "runtimeHash != V17_CODEHASH65" */ iszero(eq(expr_2, /** @src 2:2744:2810  "0x550a3625f89d1b760cdf66220ad55b3a6b2d575a4a6f7d8d547c30edf8baa977" */ 0x550a3625f89d1b760cdf66220ad55b3a6b2d575a4a6f7d8d547c30edf8baa977))
            }
            /// @src 2:3787:4232  "runtimeHash != F1600_CODEHASH && runtimeHash != PACKED_CODEHASH65 && runtimeHash != ROTATED_CODEHASH65..."
            let expr_13 := expr_12
            if expr_12
            {
                expr_13 := /** @src 2:4203:4232  "runtimeHash != V18_CODEHASH65" */ iszero(eq(expr_2, /** @src 2:2858:2924  "0x30fabad0f5439e268ef2af338d92c011f1f06d8ee57fd3de9e61e4f937b75d54" */ 0x30fabad0f5439e268ef2af338d92c011f1f06d8ee57fd3de9e61e4f937b75d54))
            }
            /// @src 2:3787:4281  "runtimeHash != F1600_CODEHASH && runtimeHash != PACKED_CODEHASH65 && runtimeHash != ROTATED_CODEHASH65..."
            let expr_14 := expr_13
            if expr_13
            {
                expr_14 := /** @src 2:4252:4281  "runtimeHash != V19_CODEHASH65" */ iszero(eq(expr_2, /** @src 2:2972:3038  "0xc69faed3ed8e270143efe806daf014dc27b24c5387db460c945a5af7511cb946" */ 0xc69faed3ed8e270143efe806daf014dc27b24c5387db460c945a5af7511cb946))
            }
            /// @src 2:3787:4314  "runtimeHash != F1600_CODEHASH && runtimeHash != PACKED_CODEHASH65 && runtimeHash != ROTATED_CODEHASH65..."
            let expr_15 := expr_14
            if expr_14
            {
                expr_15 := /** @src 2:4285:4314  "runtimeHash != V20_CODEHASH65" */ iszero(eq(expr_2, /** @src 2:3086:3152  "0xae0a741ae4e522baeb93134dfa0378854516e1b9e06f049761997f800becac11" */ 0xae0a741ae4e522baeb93134dfa0378854516e1b9e06f049761997f800becac11))
            }
            /// @src 2:3787:4399  "runtimeHash != F1600_CODEHASH && runtimeHash != PACKED_CODEHASH65 && runtimeHash != ROTATED_CODEHASH65..."
            let expr_16 := expr_15
            if expr_15
            {
                expr_16 := /** @src 2:4318:4399  "runtimeHash != 0x884bab6dfcac095c4da5dbe61200523fe64c215d97253910900f2b456452fe51" */ iszero(eq(expr_2, /** @src 2:4333:4399  "0x884bab6dfcac095c4da5dbe61200523fe64c215d97253910900f2b456452fe51" */ 0x884bab6dfcac095c4da5dbe61200523fe64c215d97253910900f2b456452fe51))
            }
            /// @src 2:3770:4453  "if (..."
            if expr_16
            {
                /// @src 2:4431:4442  "BadHelper()"
                mstore(/** @src -1:-1:-1 */ 0, /** @src 2:4431:4442  "BadHelper()" */ shl(225, 0x24d95c4d))
                revert(/** @src -1:-1:-1 */ 0, /** @src 2:4431:4442  "BadHelper()" */ 4)
            }
            /// @src 2:4462:4490  "selectedHash65 = runtimeHash"
            mstore(160, expr_2)
            /// @src 2:4500:4520  "f1600Helper = helper"
            mstore(192, var_helper)
            /// @src 2:4708:4761  "assembly {..."
            let var_arena := mload(0x40)
            /// @src 2:4770:4794  "matrix65 = address(this)"
            mstore(224, /** @src 2:4789:4793  "this" */ address())
            /// @src 2:4804:4836  "assembly { mstore(0x40, arena) }"
            mstore(/** @src 2:4708:4761  "assembly {..." */ 0x40, /** @src 2:4804:4836  "assembly { mstore(0x40, arena) }" */ var_arena)
            /// @src 2:4845:4908  "terminal65 = _createKernel65K(_buildTerminal65K(), K_JOIN_HASH)"
            mstore(128, /** @src 2:4858:4908  "_createKernel65K(_buildTerminal65K(), K_JOIN_HASH)" */ fun_createKernel65K(/** @src 2:4875:4894  "_buildTerminal65K()" */ fun_buildTerminal65K()))
            /// @src 2:4918:4970  "assembly {..."
            mstore(/** @src 2:4708:4761  "assembly {..." */ 0x40, /** @src 2:4918:4970  "assembly {..." */ var_arena)
            /// @src 2:5058:5083  "forward65 = address(this)"
            mstore(256, /** @src 2:4789:4793  "this" */ address())
        }
        /// @src 2:1109:15495  "contract DFX is ISigVerifier {..."
        function copy_literal_to_memory_9babe31082f56ec808efe8064638647e3624c49fe23b42c6752a837f16a2f208() -> memPtr
        {
            let memPtr_1 := allocate_memory_2131()
            mstore(memPtr_1, 3970)
            memPtr := memPtr_1
            mstore(add(memPtr_1, 0x20), 0x6100003561080035611000356118003561200035627fe00161280035817a0000)
            mstore(add(memPtr_1, 64), 0x00000000000000000000000000000000000000000000000000838982020660cf)
            mstore(add(memPtr_1, 96), 0x1b8489830206609e1b178488830206606d1b178487830206603c1b1784868302)
            mstore(add(memPtr_1, 128), 0x06600b1b17610c305282020661002052817a0000000000000000000000000000)
            mstore(add(memPtr_1, 160), 0x00000000000000000000000000838982020660cf1b8489830206609e1b178488)
            mstore(add(memPtr_1, 192), 0x830206606d1b178487830206603c1b178486830206600b1b17610c7052820206)
            mstore(add(memPtr_1, 224), shl(209, 0x30800c2940bd))
            mstore(add(memPtr_1, 256), 0x00838982020660cf1b8489830206609e1b178488830206606d1b178487830206)
            mstore(add(memPtr_1, 288), 0x603c1b178486830206600b1b17610c1052820206610008527a00000000000000)
            mstore(add(memPtr_1, 320), 0x0000000000000000000000000000000000000000828882020660cf1b83888302)
            mstore(add(memPtr_1, 352), 0x06609e1b178387830206606d1b178386830206603c1b178385830206600b1b17)
            mstore(add(memPtr_1, 384), 0x610c5052020661000052612c086008f35f64c331282700007df91e3101472d50)
            mstore(add(memPtr_1, 416), 0xee47a88e00002bf0884b093277ee8a29b11f0000745a5c4edeba2a225e5d3e2e)
            mstore(add(memPtr_1, 448), 0x0000615c0134d6cf0375515b5c35000062006626918c0bc414642c4d00001e2e)
            mstore(add(memPtr_1, 480), 0xf74fd5c624f764590aae000072ea3a594e751ca8a1670cd300000ca66b300a3b)
            mstore(add(memPtr_1, 512), 0x598b467e8af600002ec4af22e09961b3c1209c7f00002409825e53842580771b)
            mstore(add(memPtr_1, 544), 0x6ecf00004a0e985cff681d57fc4529be000062e339218c7d3386dc3d27fb0000)
            mstore(add(memPtr_1, 576), 0x683bfe52c15e560ed17e426000002d07a15db4324b84e11026190000463e052d)
            mstore(add(memPtr_1, 608), 0x1ea328fcec342f8e0000243e5e222bcf2a9468435a49000009207b4d966272cb)
            mstore(add(memPtr_1, 640), 0xa804e70e00004f11dd6b3b1d404b4030d8f600000748b132499f77f40106c5b4)
            mstore(add(memPtr_1, 672), 0x00002064f814a4e4332b984b2dff00000e27fa43716b6b2c44179c7d000031f0)
            mstore(add(memPtr_1, 704), 0x1f3b050e37b4105f54c0000063c8123c6e967f93653da0c600005bdfd744daf3)
            mstore(add(memPtr_1, 736), 0x35015a1c2fc800002f0a1c501bc869c76c6e5b83000076a31e0cee9b7ae84621)
            mstore(add(memPtr_1, 768), 0x60f8000062351c2fc43946223453d3bf000077bdad72f166728e2f2aeb150000)
            mstore(add(memPtr_1, 800), 0x0d59595349614006bc63a36900006754db4fb8353d5b71438605000042edc72c)
            mstore(add(memPtr_1, 832), 0x96a06fe2e42dab7f00004824073027cc0e04ea0480f50000622c485e4a6e4a4a)
            mstore(add(memPtr_1, 864), 0x4356678f0000487dcd20005d06ae7f1637d3000075a18d2195934a49270ebfaa)
            mstore(add(memPtr_1, 896), 0x00005f54615fdfa4632ad3168377000076fad47105f76c09b732149000004b33)
            mstore(add(memPtr_1, 928), 0xaa2b3ab131689746efd100006924590eda0a2889b370382a0000544d2c54a550)
            mstore(add(memPtr_1, 960), 0x4a10f5320160000029870d2b916a40240572870100006dd9e43d305a06fbfc1f)
            mstore(add(memPtr_1, 992), 0x30750000010bd2544e9710e8ec3c072c000067533f42afa759e8ea33cd720000)
            mstore(add(memPtr_1, 1024), 0x304f58091ff661f2dd31eca7000051eae609085177040818ce97000069960e76)
            mstore(add(memPtr_1, 1056), 0xc00b6efa15015751000013efb676d7b06f9b115ec4bd00000f0af534237c7da0)
            mstore(add(memPtr_1, 1088), 0x072ea6d4000033fe2a11db0a6e52d03f878900001d80084bbc85604dda32cce8)
            mstore(add(memPtr_1, 1120), 0x00001f56da6e04f706a33a32ea4c00005fa38465c56a57cf3d55d68d0000573e)
            mstore(add(memPtr_1, 1152), 0x833a2d1a1b2ee7752fcb0000596a191a1a9749e2e501cf5e00006f53e345b2e7)
            mstore(add(memPtr_1, 1184), 0x2cfca758981d000014d0ca65a2a028454e5f6a3700001ea298194ab8573d516f)
            mstore(add(memPtr_1, 1216), 0x8bff000019bb341a3d615bf4aa5811b0000032b16b66954901ad570e4ee20000)
            mstore(add(memPtr_1, 1248), 0x022dae743caf52ffef27abcd0000258d0b16354802aca00cb53000004fab0a0b)
            mstore(add(memPtr_1, 1280), 0xa352313a093d30220000087a3e69aab93671677a26b7000035daca6d25a76acf)
            mstore(add(memPtr_1, 1312), 0x5102f99700006cd0e608c1fc5c6b9d674c1200004c91c412ba5a280db31b53a2)
            mstore(add(memPtr_1, 1344), 0x000010828e771e0525bfb2256e9900006089e87e11f37569e872653b000050be)
            mstore(add(memPtr_1, 1376), 0x7f4cd7036d1d5276173600007e2d6501ce0e1d731c71b4f90000502a373308fe)
            mstore(add(memPtr_1, 1408), 0x59b4b95c872a000068edd808c382381b8e1dae1900007a4cef31842e2c461155)
            mstore(add(memPtr_1, 1440), 0x4b0a00007d7ba2771c7f4ddf3c303fb500001ee99a4e5bd32dfa205bfc770000)
            mstore(add(memPtr_1, 1472), 0x35f9cc2e1cc87aaf2b3ba01e0000470548082b555800aa63ad1e00002ef9ad51)
            mstore(add(memPtr_1, 1504), 0xc3390b4b9f04764f000053c74177b4ac2cd0800ce3a6000073eda60ab10a02e8)
            mstore(add(memPtr_1, 1536), 0x28561649000029b57b49b4477532c5023d470000337d5d752ef71f3b1c1aa8cb)
            mstore(add(memPtr_1, 1568), 0x00002e9f84362bba7da6ac331a0500002187a958e0d349bb650f35050000212c)
            mstore(add(memPtr_1, 1600), 0x07010298245c99494c31000009965126ff2e5847e07424c700003396007edd69)
            mstore(add(memPtr_1, 1632), 0x4f66f774b5b200000986551937e955ad321f3749000013ffb2629a352d4a1816)
            mstore(add(memPtr_1, 1664), 0x43c4000056ee0266a8182703dd558f4300000b6bf81d45cc46372746c4480000)
            mstore(add(memPtr_1, 1696), 0x2eb2905bb91e3f92e74b238f00004651f57309dd3679e82af11200005fe9c924)
            mstore(add(memPtr_1, 1728), 0x26e33d1e2842e71900002ad1b40cd6240167e25891b200000fb6e860285533a8)
            mstore(add(memPtr_1, 1760), 0x7c27e4e100001ef79c7d44c13c80bb1f285f00006c34eb1fb7ac0a4021602110)
            mstore(add(memPtr_1, 1792), 0x000064dc93029b4027d80d328dda000042610c0081c214251b494711000070ca)
            mstore(add(memPtr_1, 1824), 0xc139aaef16109050513d00002166967f5e3f29c3823399da00002b2d9f463512)
            mstore(add(memPtr_1, 1856), 0x447a6e5e1dac000054ae3a4f04365f6bc446f0ad0000045d7e64d95952ad2645)
            mstore(add(memPtr_1, 1888), 0x57b600001b731830dbcb37bbd01559f300000b61311b06a825f6cf4dd7ae0000)
            mstore(add(memPtr_1, 1920), 0x655dfa3ee1804d4460697fd600002cd3515f70cf7130c52ee9ff00002e78d340)
            mstore(add(memPtr_1, 1952), 0xfe8149e334197e7f00003f15e4206f323cfc120bfce4000040a7ed29993b48e1)
            mstore(add(memPtr_1, 1984), 0x176d987f00003685c170e173406e1311c4aa00006cb8f05646c634890e7465f5)
            mstore(add(memPtr_1, 2016), 0x00001bd9640efe8e4aa2d663389400000949c20913531f5187608f4b00004272)
            mstore(add(memPtr_1, 2048), 0x030ff45732c74f11d2d300003b07f676ccae5e189e2a2550000078fc476febaa)
            mstore(add(memPtr_1, 2080), 0x23db4b50fa0c00006b96d879c91946570d4496c9000046963666df685601b77e)
            mstore(add(memPtr_1, 2112), 0x01740000040dcb0616e83385f56c0dba00004985291900993c5c6b7248aa0000)
            mstore(add(memPtr_1, 2144), 0x6fb5fd1f82e057ea2675cd1f000040227e5b0e8e3d809769017a00004534a560)
            mstore(add(memPtr_1, 2176), 0x5d2121f2dc2e88c000000ab2e224d17303900b3259350000108408471a6677c9)
            mstore(add(memPtr_1, 2208), 0x242ea5a500006148d063e2ae08babe391726000067562838c59b1461a665aa02)
            mstore(add(memPtr_1, 2240), 0x0000269d021bfd53090dc2210190000048c3275ef5ec28700d55281400004f34)
            mstore(add(memPtr_1, 2272), 0x686c27c6033d0704b81f000049cc2020ea1563babd04fe3e00001dfc5313b83b)
            mstore(add(memPtr_1, 2304), 0x79aa145d0247000056873477a75276ef510f420600004f7cc9345bd32770b30d)
            mstore(add(memPtr_1, 2336), 0x2d5f000039712f0838af2a2b76066e550000204ad64b842e695a751b23600000)
            mstore(add(memPtr_1, 2368), 0x481e2b6097b55509cd6d968700000511ff3aa5e737c0526bd5b9000039b11b1f)
            mstore(add(memPtr_1, 2400), 0x484c4c10fa0b3062000078debd453a1a748d9361e7b6000011506464bf5f535d)
            mstore(add(memPtr_1, 2432), 0xa441bedd00000c1adb61acd814463e2a9ea70000159ca61b20a235762d317ac8)
            mstore(add(memPtr_1, 2464), 0x00004cd81c1e33295ac01b78edaa00004106c017454801317006bdd30000253c)
            mstore(add(memPtr_1, 2496), 0xba283f611c2c162a251400000589f9689ab975bac155ef71000014128e57a0a0)
            mstore(add(memPtr_1, 2528), 0x74923e254d33000008979763c1c03b311f4240d5000061af2a0af8927098a47d)
            mstore(add(memPtr_1, 2560), 0xdd0500006e42b41c1e412a19c21a54f5000027368d74e76f3508bb2962930000)
            mstore(add(memPtr_1, 2592), 0x7987ff5d9ebc01184c2db812000047a17b3e913f3042264b364e000037aa4122)
            mstore(add(memPtr_1, 2624), 0x41456432955d6f0f000006ec47414ec215f4d80f06c100006942643469ca08af)
            mstore(add(memPtr_1, 2656), 0x341f9cfc00002365e977f2c573a94b4ef7de0000551d3c4b7637010eee024466)
            mstore(add(memPtr_1, 2688), 0x00001dfa7907ed3c3f38990c1b7a00006d7fe30b6acc4907d93cb76a00004fb9)
            mstore(add(memPtr_1, 2720), 0xb46eef574a658a6113030000111a8674753540964a55da1b0000316be510f0aa)
            mstore(add(memPtr_1, 2752), 0x59e1df286c4000005136ab39c8301a14ad21973900003b8e061f56854399524e)
            mstore(add(memPtr_1, 2784), 0xcaca000037159d4617d103868366f1bf00003be5b460897c382c6942f4f20000)
            mstore(add(memPtr_1, 2816), 0x17481a581b53400cd6579a1f00000b4536311c48654ec841d706000036e27e27)
            mstore(add(memPtr_1, 2848), 0xc4ae5d6e5b2359eb00002670334ec3b9034d9c1f8947000044334a5a78676d48)
            mstore(add(memPtr_1, 2880), 0x2130dd7f00006ea36d6745492b6542038227000004e08f25679a414abe2bf714)
            mstore(add(memPtr_1, 2912), 0x00004808bc189ab85912951bdd4a00004b771973c252702a720f0b97000009aa)
            mstore(add(memPtr_1, 2944), 0x375089ce55804a38a32300007260af0c1daf3e686d1c53fd0000383e032f5633)
            mstore(add(memPtr_1, 2976), 0x4c09cd3820300000726c116ec7d95d9ba00d29800000294b6e3811884004af36)
            mstore(add(memPtr_1, 3008), 0x23fa0000376e381118282e72dc04725700002c9a4b47ce7959fdd75ada040000)
            mstore(add(memPtr_1, 3040), 0x5c77cb692e4464a98e08b9a700007981c071e43119b3af3936a5000000972f16)
            mstore(add(memPtr_1, 3072), 0xb1bd0f07f862f5b20000292f480dfbd01675a57ad4e0000041e67369dbe617fa)
            mstore(add(memPtr_1, 3104), 0x981675050000554b8d09b08b1b5f56353ce1000045f93616041b19da6339393c)
            mstore(add(memPtr_1, 3136), 0x00002294cc762f762fc7894b5af6000067aa3b44d95f2f8f722ee96400007df0)
            mstore(add(memPtr_1, 3168), 0xcb28cbab020d7215883900006a9d4a3b06a20245896ff36f00002f67b3571456)
            mstore(add(memPtr_1, 3200), 0x65ff1225b08a000022225b5680305fc5ed5d181800005256e121a0ab0cafb063)
            mstore(add(memPtr_1, 3232), 0x43e10000601035295fd112e8d519b37f00002b36915e3f5608c5d86370650000)
            mstore(add(memPtr_1, 3264), 0x35593f4edad43e63f274b06c00001dc87b00f05e69e8ea22f06500000bd4c331)
            mstore(add(memPtr_1, 3296), 0x052d344ad004aecc000020e9847eefa379947209c15f00006e54bd7e8af215b2)
            mstore(add(memPtr_1, 3328), 0x713c25d900004fc19f7a08716f5f031a16f3000024e37b01550f5361031fe1d6)
            mstore(add(memPtr_1, 3360), 0x00001cc62b05d79028897a2d9fe900003657d4675aca762be80f497e00001d22)
            mstore(add(memPtr_1, 3392), 0x536c0aef4089fa34444a0000715f0a18853772c78d0eb25000003ae6d113d512)
            mstore(add(memPtr_1, 3424), 0x5f174b1175f400004090965b33b2132f8a62184500000caa3b4f10286b2ed76d)
            mstore(add(memPtr_1, 3456), 0x49d800007dfa1124ac4f3736971ee7f10000348b2030cfd96f1e912f21730000)
            mstore(add(memPtr_1, 3488), 0x61427d57744d12bfde4bc4ec00001552d636be805b27916e2f9d00003b888e28)
            mstore(add(memPtr_1, 3520), 0x6bb437a64316aa0600004da2214921815362ce2cad7000004d98a010a76552b0)
            mstore(add(memPtr_1, 3552), 0x703228fe000011071761494d3a6e0a7a8fb300000f00306f389c3b20682659e1)
            mstore(add(memPtr_1, 3584), 0x000012401a1e96b45a860309543600002678b05fd90e725482569ca900005b8a)
            mstore(add(memPtr_1, 3616), 0xf70867d2334ad5248b3200005af6212006f31b7c567b43f1000022c63a77782f)
            mstore(add(memPtr_1, 3648), 0x4e87226ed4e40000060f021bf950193f6618ca9300001e6a5e64da1f24599d28)
            mstore(add(memPtr_1, 3680), 0xf48000002e7b2563e6b159a1594f2c0b00002ceb7c1b05e2134ab24ec5870000)
            mstore(add(memPtr_1, 3712), 0x59ae61308d5e633cb97a15b800002fbaf61c5c83799491438f2800006793054f)
            mstore(add(memPtr_1, 3744), 0x52a329a28a73359c00000ec3a663837e30f1575b7b2e00001e38a666d34904d6)
            mstore(add(memPtr_1, 3776), 0xa01399f400005edecb2f0a32093d26673b5a00004da8ea190cb83557dd296f86)
            mstore(add(memPtr_1, 3808), 0x000034ffa750d5cf5ee1c6430000000001cb9b7f5495247e0b49ff1900004c87)
            mstore(add(memPtr_1, 3840), 0xa17e0edb5b2cb87839f9000056569e008b6c15b0727a66f100005b162801d126)
            mstore(add(memPtr_1, 3872), 0x66145d210d3c00005e4a770e593a22052d146c3a0000791f2a2ebd0870333619)
            mstore(add(memPtr_1, 3904), 0x1b11000056fac27186c7346265314b7a0000513ba05122f968c0587d11950000)
            mstore(add(memPtr_1, 3936), 0x7f4b053eca2c6c9eb66969170000058cd210ca146d873b2d55dc00003e9d2641)
            mstore(add(memPtr_1, 3968), shl(128, 0x15d569a8dd6bcf7b00003c4b056f15ed))
            mstore(add(memPtr_1, 4000), /** @src -1:-1:-1 */ 0)
        }
        /// @src 2:27973:29181  "assembly (\"memory-safe\") {..."
        function usr$root(usr$dst, usr$rec)
        {
            mstore(usr$dst, or(mload(usr$dst), and(mul(shr(144, mload(usr$rec)), 0x01000000000000000000000000010000000000), 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff0000000000)))
        }
        /// @ast-id 615 @src 2:27823:29251  "function _buildTerminal65K() pure returns (bytes memory image) {..."
        function fun_buildTerminal65K() -> var_image_592_mpos
        {
            /// @src 2:27892:27928  "image = _imageBuffer65K(K_JOIN_SIZE)"
            var_image_592_mpos := /** @src 2:27900:27928  "_imageBuffer65K(K_JOIN_SIZE)" */ fun_imageBuffer65K()
            /// @src 2:27954:27967  "K_JOIN_PACKED"
            let expr_mpos := /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ copy_literal_to_memory_9babe31082f56ec808efe8064638647e3624c49fe23b42c6752a837f16a2f208()
            /// @src 2:27973:29181  "assembly (\"memory-safe\") {..."
            let usr$dst := add(var_image_592_mpos, 32)
            let usr$dst_1 := usr$dst
            let usr$src := add(expr_mpos, 32)
            let usr$rec := add(expr_mpos, 400)
            let usr$n := 64
            for { } usr$n { }
            {
                let usr$dst_2 := usr$dst
                usr$n := add(usr$n, not(0))
                mcopy(usr$dst, usr$src, 362)
                mstore(usr$dst, add(mload(usr$dst), mul(usr$n, 220855883148720058626172497826009951289742641539783474300954086884769792)))
                let usr$cursor := add(usr$dst, 30)
                let usr$bump := mul(usr$n, 2361183241434822619136)
                let usr$k := 0
                for { } 1 { usr$k := add(usr$k, 1) }
                {
                    let usr$cursor_1 := usr$cursor
                    if iszero(lt(usr$k, 3)) { break }
                    usr$root(usr$cursor, usr$rec)
                    usr$rec := add(usr$rec, 14)
                    usr$cursor := add(usr$cursor, 84)
                    let usr$ptr := add(usr$cursor_1, 50)
                    mstore(usr$ptr, add(mload(usr$ptr), usr$bump))
                }
                usr$root(add(usr$cursor, not(0)), usr$rec)
                usr$rec := add(usr$rec, 14)
                usr$dst := add(usr$dst, 362)
                let usr$end := add(usr$dst_2, 330)
                mstore(usr$end, add(mload(usr$end), mul(usr$n, 9223372036854788096)))
            }
            mcopy(usr$dst, add(expr_mpos, 394), 6)
            /// @src 2:29186:29248  "if (keccak256(image) != K_JOIN_HASH) revert HelperCallFailed()"
            if /** @src 2:29190:29221  "keccak256(image) != K_JOIN_HASH" */ iszero(eq(/** @src 2:29190:29206  "keccak256(image)" */ keccak256(/** @src 1:10638:18583  "hex\"6100003561080035611000356118003561200035627fe00161280035817a000000000000000000000000000000000000000000000000000000838982020660cf1b8489830206609e1b178488830206606d1b178487830206603c1b178486830206600b1b17610c305282020661002052817a000000000000000000000000000000000000000000000000000000838982020660cf1b8489830206609e1b178488830206606d1b178487830206603c1b178486830206600b1b17610c705282020661001852817a000000000000000000000000000000000000000000000000000000838982020660cf1b8489830206609e1b178488830206606d1b178487830206603c1b178486830206600b1b17610c1052820206610008527a000000000000000000000000000000000000000000000000000000828882020660cf1b8388830206609e1b178387830206606d1b178386830206603c1b178385830206600b1b17610c5052020661000052612c086008f35f64c331282700007df91e3101472d50ee47a88e00002bf0884b093277ee8a29b11f0000745a5c4edeba2a225e5d3e2e0000615c0134d6cf0375515b5c35000062006626918c0bc414642c4d00001e2ef74fd5c624f764590aae000072ea3a594e751ca8a1670cd300000ca66b300a3b598b467e8af600002ec4af22e09961b3c1209c7f00002409825e53842580771b6ecf00004a0e985cff681d57fc4529be000062e339218c7d3386dc3d27fb0000683bfe52c15e560ed17e426000002d07a15db4324b84e11026190000463e052d1ea328fcec342f8e0000243e5e222bcf2a9468435a49000009207b4d966272cba804e70e00004f11dd6b3b1d404b4030d8f600000748b132499f77f40106c5b400002064f814a4e4332b984b2dff00000e27fa43716b6b2c44179c7d000031f01f3b050e37b4105f54c0000063c8123c6e967f93653da0c600005bdfd744daf335015a1c2fc800002f0a1c501bc869c76c6e5b83000076a31e0cee9b7ae8462160f8000062351c2fc43946223453d3bf000077bdad72f166728e2f2aeb1500000d59595349614006bc63a36900006754db4fb8353d5b71438605000042edc72c96a06fe2e42dab7f00004824073027cc0e04ea0480f50000622c485e4a6e4a4a4356678f0000487dcd20005d06ae7f1637d3000075a18d2195934a49270ebfaa00005f54615fdfa4632ad3168377000076fad47105f76c09b732149000004b33aa2b3ab131689746efd100006924590eda0a2889b370382a0000544d2c54a5504a10f5320160000029870d2b916a40240572870100006dd9e43d305a06fbfc1f30750000010bd2544e9710e8ec3c072c000067533f42afa759e8ea33cd720000304f58091ff661f2dd31eca7000051eae609085177040818ce97000069960e76c00b6efa15015751000013efb676d7b06f9b115ec4bd00000f0af534237c7da0072ea6d4000033fe2a11db0a6e52d03f878900001d80084bbc85604dda32cce800001f56da6e04f706a33a32ea4c00005fa38465c56a57cf3d55d68d0000573e833a2d1a1b2ee7752fcb0000596a191a1a9749e2e501cf5e00006f53e345b2e72cfca758981d000014d0ca65a2a028454e5f6a3700001ea298194ab8573d516f8bff000019bb341a3d615bf4aa5811b0000032b16b66954901ad570e4ee20000022dae743caf52ffef27abcd0000258d0b16354802aca00cb53000004fab0a0ba352313a093d30220000087a3e69aab93671677a26b7000035daca6d25a76acf5102f99700006cd0e608c1fc5c6b9d674c1200004c91c412ba5a280db31b53a2000010828e771e0525bfb2256e9900006089e87e11f37569e872653b000050be7f4cd7036d1d5276173600007e2d6501ce0e1d731c71b4f90000502a373308fe59b4b95c872a000068edd808c382381b8e1dae1900007a4cef31842e2c4611554b0a00007d7ba2771c7f4ddf3c303fb500001ee99a4e5bd32dfa205bfc77000035f9cc2e1cc87aaf2b3ba01e0000470548082b555800aa63ad1e00002ef9ad51c3390b4b9f04764f000053c74177b4ac2cd0800ce3a6000073eda60ab10a02e828561649000029b57b49b4477532c5023d470000337d5d752ef71f3b1c1aa8cb00002e9f84362bba7da6ac331a0500002187a958e0d349bb650f35050000212c07010298245c99494c31000009965126ff2e5847e07424c700003396007edd694f66f774b5b200000986551937e955ad321f3749000013ffb2629a352d4a181643c4000056ee0266a8182703dd558f4300000b6bf81d45cc46372746c44800002eb2905bb91e3f92e74b238f00004651f57309dd3679e82af11200005fe9c92426e33d1e2842e71900002ad1b40cd6240167e25891b200000fb6e860285533a87c27e4e100001ef79c7d44c13c80bb1f285f00006c34eb1fb7ac0a4021602110000064dc93029b4027d80d328dda000042610c0081c214251b494711000070cac139aaef16109050513d00002166967f5e3f29c3823399da00002b2d9f463512447a6e5e1dac000054ae3a4f04365f6bc446f0ad0000045d7e64d95952ad264557b600001b731830dbcb37bbd01559f300000b61311b06a825f6cf4dd7ae0000655dfa3ee1804d4460697fd600002cd3515f70cf7130c52ee9ff00002e78d340fe8149e334197e7f00003f15e4206f323cfc120bfce4000040a7ed29993b48e1176d987f00003685c170e173406e1311c4aa00006cb8f05646c634890e7465f500001bd9640efe8e4aa2d663389400000949c20913531f5187608f4b00004272030ff45732c74f11d2d300003b07f676ccae5e189e2a2550000078fc476febaa23db4b50fa0c00006b96d879c91946570d4496c9000046963666df685601b77e01740000040dcb0616e83385f56c0dba00004985291900993c5c6b7248aa00006fb5fd1f82e057ea2675cd1f000040227e5b0e8e3d809769017a00004534a5605d2121f2dc2e88c000000ab2e224d17303900b3259350000108408471a6677c9242ea5a500006148d063e2ae08babe391726000067562838c59b1461a665aa020000269d021bfd53090dc2210190000048c3275ef5ec28700d55281400004f34686c27c6033d0704b81f000049cc2020ea1563babd04fe3e00001dfc5313b83b79aa145d0247000056873477a75276ef510f420600004f7cc9345bd32770b30d2d5f000039712f0838af2a2b76066e550000204ad64b842e695a751b23600000481e2b6097b55509cd6d968700000511ff3aa5e737c0526bd5b9000039b11b1f484c4c10fa0b3062000078debd453a1a748d9361e7b6000011506464bf5f535da441bedd00000c1adb61acd814463e2a9ea70000159ca61b20a235762d317ac800004cd81c1e33295ac01b78edaa00004106c017454801317006bdd30000253cba283f611c2c162a251400000589f9689ab975bac155ef71000014128e57a0a074923e254d33000008979763c1c03b311f4240d5000061af2a0af8927098a47ddd0500006e42b41c1e412a19c21a54f5000027368d74e76f3508bb29629300007987ff5d9ebc01184c2db812000047a17b3e913f3042264b364e000037aa412241456432955d6f0f000006ec47414ec215f4d80f06c100006942643469ca08af341f9cfc00002365e977f2c573a94b4ef7de0000551d3c4b7637010eee02446600001dfa7907ed3c3f38990c1b7a00006d7fe30b6acc4907d93cb76a00004fb9b46eef574a658a6113030000111a8674753540964a55da1b0000316be510f0aa59e1df286c4000005136ab39c8301a14ad21973900003b8e061f56854399524ecaca000037159d4617d103868366f1bf00003be5b460897c382c6942f4f2000017481a581b53400cd6579a1f00000b4536311c48654ec841d706000036e27e27c4ae5d6e5b2359eb00002670334ec3b9034d9c1f8947000044334a5a78676d482130dd7f00006ea36d6745492b6542038227000004e08f25679a414abe2bf71400004808bc189ab85912951bdd4a00004b771973c252702a720f0b97000009aa375089ce55804a38a32300007260af0c1daf3e686d1c53fd0000383e032f56334c09cd3820300000726c116ec7d95d9ba00d29800000294b6e3811884004af3623fa0000376e381118282e72dc04725700002c9a4b47ce7959fdd75ada0400005c77cb692e4464a98e08b9a700007981c071e43119b3af3936a5000000972f16b1bd0f07f862f5b20000292f480dfbd01675a57ad4e0000041e67369dbe617fa981675050000554b8d09b08b1b5f56353ce1000045f93616041b19da6339393c00002294cc762f762fc7894b5af6000067aa3b44d95f2f8f722ee96400007df0cb28cbab020d7215883900006a9d4a3b06a20245896ff36f00002f67b357145665ff1225b08a000022225b5680305fc5ed5d181800005256e121a0ab0cafb06343e10000601035295fd112e8d519b37f00002b36915e3f5608c5d8637065000035593f4edad43e63f274b06c00001dc87b00f05e69e8ea22f06500000bd4c331052d344ad004aecc000020e9847eefa379947209c15f00006e54bd7e8af215b2713c25d900004fc19f7a08716f5f031a16f3000024e37b01550f5361031fe1d600001cc62b05d79028897a2d9fe900003657d4675aca762be80f497e00001d22536c0aef4089fa34444a0000715f0a18853772c78d0eb25000003ae6d113d5125f174b1175f400004090965b33b2132f8a62184500000caa3b4f10286b2ed76d49d800007dfa1124ac4f3736971ee7f10000348b2030cfd96f1e912f2173000061427d57744d12bfde4bc4ec00001552d636be805b27916e2f9d00003b888e286bb437a64316aa0600004da2214921815362ce2cad7000004d98a010a76552b0703228fe000011071761494d3a6e0a7a8fb300000f00306f389c3b20682659e1000012401a1e96b45a860309543600002678b05fd90e725482569ca900005b8af70867d2334ad5248b3200005af6212006f31b7c567b43f1000022c63a77782f4e87226ed4e40000060f021bf950193f6618ca9300001e6a5e64da1f24599d28f48000002e7b2563e6b159a1594f2c0b00002ceb7c1b05e2134ab24ec587000059ae61308d5e633cb97a15b800002fbaf61c5c83799491438f2800006793054f52a329a28a73359c00000ec3a663837e30f1575b7b2e00001e38a666d34904d6a01399f400005edecb2f0a32093d26673b5a00004da8ea190cb83557dd296f86000034ffa750d5cf5ee1c6430000000001cb9b7f5495247e0b49ff1900004c87a17e0edb5b2cb87839f9000056569e008b6c15b0727a66f100005b162801d12666145d210d3c00005e4a770e593a22052d146c3a0000791f2a2ebd08703336191b11000056fac27186c7346265314b7a0000513ba05122f968c0587d119500007f4b053eca2c6c9eb66969170000058cd210ca146d873b2d55dc00003e9d264115d569a8dd6bcf7b00003c4b056f15ed000000000000000000000000000000000000\"" */ usr$dst_1, mload(/** @src 2:29190:29206  "keccak256(image)" */ var_image_592_mpos)), /** @src 1:10535:10601  "0x4c46be3ae5336010116608a5c964eebd9a27a6c83f4b2f29e7ab482f74bfa107" */ 0x4c46be3ae5336010116608a5c964eebd9a27a6c83f4b2f29e7ab482f74bfa107))
            /// @src 2:29186:29248  "if (keccak256(image) != K_JOIN_HASH) revert HelperCallFailed()"
            {
                /// @src 2:29230:29248  "HelperCallFailed()"
                mstore(/** @src 2:27973:29181  "assembly (\"memory-safe\") {..." */ 0, /** @src 2:29230:29248  "HelperCallFailed()" */ shl(230, 0x024535d7))
                revert(/** @src 2:27973:29181  "assembly (\"memory-safe\") {..." */ 0, /** @src 2:29230:29248  "HelperCallFailed()" */ 4)
            }
        }
        /// @ast-id 520 @src 2:20834:21231  "function _createKernel65K(bytes memory code, bytes32 expected) returns (address target) {..."
        function fun_createKernel65K(var_code_mpos) -> var_target
        {
            /// @src 2:20943:20954  "code.length"
            let expr := /** @src 1:10638:18583  "hex\"6100003561080035611000356118003561200035627fe00161280035817a000000000000000000000000000000000000000000000000000000838982020660cf1b8489830206609e1b178488830206606d1b178487830206603c1b178486830206600b1b17610c305282020661002052817a000000000000000000000000000000000000000000000000000000838982020660cf1b8489830206609e1b178488830206606d1b178487830206603c1b178486830206600b1b17610c705282020661001852817a000000000000000000000000000000000000000000000000000000838982020660cf1b8489830206609e1b178488830206606d1b178487830206603c1b178486830206600b1b17610c1052820206610008527a000000000000000000000000000000000000000000000000000000828882020660cf1b8388830206609e1b178387830206606d1b178386830206603c1b178385830206600b1b17610c5052020661000052612c086008f35f64c331282700007df91e3101472d50ee47a88e00002bf0884b093277ee8a29b11f0000745a5c4edeba2a225e5d3e2e0000615c0134d6cf0375515b5c35000062006626918c0bc414642c4d00001e2ef74fd5c624f764590aae000072ea3a594e751ca8a1670cd300000ca66b300a3b598b467e8af600002ec4af22e09961b3c1209c7f00002409825e53842580771b6ecf00004a0e985cff681d57fc4529be000062e339218c7d3386dc3d27fb0000683bfe52c15e560ed17e426000002d07a15db4324b84e11026190000463e052d1ea328fcec342f8e0000243e5e222bcf2a9468435a49000009207b4d966272cba804e70e00004f11dd6b3b1d404b4030d8f600000748b132499f77f40106c5b400002064f814a4e4332b984b2dff00000e27fa43716b6b2c44179c7d000031f01f3b050e37b4105f54c0000063c8123c6e967f93653da0c600005bdfd744daf335015a1c2fc800002f0a1c501bc869c76c6e5b83000076a31e0cee9b7ae8462160f8000062351c2fc43946223453d3bf000077bdad72f166728e2f2aeb1500000d59595349614006bc63a36900006754db4fb8353d5b71438605000042edc72c96a06fe2e42dab7f00004824073027cc0e04ea0480f50000622c485e4a6e4a4a4356678f0000487dcd20005d06ae7f1637d3000075a18d2195934a49270ebfaa00005f54615fdfa4632ad3168377000076fad47105f76c09b732149000004b33aa2b3ab131689746efd100006924590eda0a2889b370382a0000544d2c54a5504a10f5320160000029870d2b916a40240572870100006dd9e43d305a06fbfc1f30750000010bd2544e9710e8ec3c072c000067533f42afa759e8ea33cd720000304f58091ff661f2dd31eca7000051eae609085177040818ce97000069960e76c00b6efa15015751000013efb676d7b06f9b115ec4bd00000f0af534237c7da0072ea6d4000033fe2a11db0a6e52d03f878900001d80084bbc85604dda32cce800001f56da6e04f706a33a32ea4c00005fa38465c56a57cf3d55d68d0000573e833a2d1a1b2ee7752fcb0000596a191a1a9749e2e501cf5e00006f53e345b2e72cfca758981d000014d0ca65a2a028454e5f6a3700001ea298194ab8573d516f8bff000019bb341a3d615bf4aa5811b0000032b16b66954901ad570e4ee20000022dae743caf52ffef27abcd0000258d0b16354802aca00cb53000004fab0a0ba352313a093d30220000087a3e69aab93671677a26b7000035daca6d25a76acf5102f99700006cd0e608c1fc5c6b9d674c1200004c91c412ba5a280db31b53a2000010828e771e0525bfb2256e9900006089e87e11f37569e872653b000050be7f4cd7036d1d5276173600007e2d6501ce0e1d731c71b4f90000502a373308fe59b4b95c872a000068edd808c382381b8e1dae1900007a4cef31842e2c4611554b0a00007d7ba2771c7f4ddf3c303fb500001ee99a4e5bd32dfa205bfc77000035f9cc2e1cc87aaf2b3ba01e0000470548082b555800aa63ad1e00002ef9ad51c3390b4b9f04764f000053c74177b4ac2cd0800ce3a6000073eda60ab10a02e828561649000029b57b49b4477532c5023d470000337d5d752ef71f3b1c1aa8cb00002e9f84362bba7da6ac331a0500002187a958e0d349bb650f35050000212c07010298245c99494c31000009965126ff2e5847e07424c700003396007edd694f66f774b5b200000986551937e955ad321f3749000013ffb2629a352d4a181643c4000056ee0266a8182703dd558f4300000b6bf81d45cc46372746c44800002eb2905bb91e3f92e74b238f00004651f57309dd3679e82af11200005fe9c92426e33d1e2842e71900002ad1b40cd6240167e25891b200000fb6e860285533a87c27e4e100001ef79c7d44c13c80bb1f285f00006c34eb1fb7ac0a4021602110000064dc93029b4027d80d328dda000042610c0081c214251b494711000070cac139aaef16109050513d00002166967f5e3f29c3823399da00002b2d9f463512447a6e5e1dac000054ae3a4f04365f6bc446f0ad0000045d7e64d95952ad264557b600001b731830dbcb37bbd01559f300000b61311b06a825f6cf4dd7ae0000655dfa3ee1804d4460697fd600002cd3515f70cf7130c52ee9ff00002e78d340fe8149e334197e7f00003f15e4206f323cfc120bfce4000040a7ed29993b48e1176d987f00003685c170e173406e1311c4aa00006cb8f05646c634890e7465f500001bd9640efe8e4aa2d663389400000949c20913531f5187608f4b00004272030ff45732c74f11d2d300003b07f676ccae5e189e2a2550000078fc476febaa23db4b50fa0c00006b96d879c91946570d4496c9000046963666df685601b77e01740000040dcb0616e83385f56c0dba00004985291900993c5c6b7248aa00006fb5fd1f82e057ea2675cd1f000040227e5b0e8e3d809769017a00004534a5605d2121f2dc2e88c000000ab2e224d17303900b3259350000108408471a6677c9242ea5a500006148d063e2ae08babe391726000067562838c59b1461a665aa020000269d021bfd53090dc2210190000048c3275ef5ec28700d55281400004f34686c27c6033d0704b81f000049cc2020ea1563babd04fe3e00001dfc5313b83b79aa145d0247000056873477a75276ef510f420600004f7cc9345bd32770b30d2d5f000039712f0838af2a2b76066e550000204ad64b842e695a751b23600000481e2b6097b55509cd6d968700000511ff3aa5e737c0526bd5b9000039b11b1f484c4c10fa0b3062000078debd453a1a748d9361e7b6000011506464bf5f535da441bedd00000c1adb61acd814463e2a9ea70000159ca61b20a235762d317ac800004cd81c1e33295ac01b78edaa00004106c017454801317006bdd30000253cba283f611c2c162a251400000589f9689ab975bac155ef71000014128e57a0a074923e254d33000008979763c1c03b311f4240d5000061af2a0af8927098a47ddd0500006e42b41c1e412a19c21a54f5000027368d74e76f3508bb29629300007987ff5d9ebc01184c2db812000047a17b3e913f3042264b364e000037aa412241456432955d6f0f000006ec47414ec215f4d80f06c100006942643469ca08af341f9cfc00002365e977f2c573a94b4ef7de0000551d3c4b7637010eee02446600001dfa7907ed3c3f38990c1b7a00006d7fe30b6acc4907d93cb76a00004fb9b46eef574a658a6113030000111a8674753540964a55da1b0000316be510f0aa59e1df286c4000005136ab39c8301a14ad21973900003b8e061f56854399524ecaca000037159d4617d103868366f1bf00003be5b460897c382c6942f4f2000017481a581b53400cd6579a1f00000b4536311c48654ec841d706000036e27e27c4ae5d6e5b2359eb00002670334ec3b9034d9c1f8947000044334a5a78676d482130dd7f00006ea36d6745492b6542038227000004e08f25679a414abe2bf71400004808bc189ab85912951bdd4a00004b771973c252702a720f0b97000009aa375089ce55804a38a32300007260af0c1daf3e686d1c53fd0000383e032f56334c09cd3820300000726c116ec7d95d9ba00d29800000294b6e3811884004af3623fa0000376e381118282e72dc04725700002c9a4b47ce7959fdd75ada0400005c77cb692e4464a98e08b9a700007981c071e43119b3af3936a5000000972f16b1bd0f07f862f5b20000292f480dfbd01675a57ad4e0000041e67369dbe617fa981675050000554b8d09b08b1b5f56353ce1000045f93616041b19da6339393c00002294cc762f762fc7894b5af6000067aa3b44d95f2f8f722ee96400007df0cb28cbab020d7215883900006a9d4a3b06a20245896ff36f00002f67b357145665ff1225b08a000022225b5680305fc5ed5d181800005256e121a0ab0cafb06343e10000601035295fd112e8d519b37f00002b36915e3f5608c5d8637065000035593f4edad43e63f274b06c00001dc87b00f05e69e8ea22f06500000bd4c331052d344ad004aecc000020e9847eefa379947209c15f00006e54bd7e8af215b2713c25d900004fc19f7a08716f5f031a16f3000024e37b01550f5361031fe1d600001cc62b05d79028897a2d9fe900003657d4675aca762be80f497e00001d22536c0aef4089fa34444a0000715f0a18853772c78d0eb25000003ae6d113d5125f174b1175f400004090965b33b2132f8a62184500000caa3b4f10286b2ed76d49d800007dfa1124ac4f3736971ee7f10000348b2030cfd96f1e912f2173000061427d57744d12bfde4bc4ec00001552d636be805b27916e2f9d00003b888e286bb437a64316aa0600004da2214921815362ce2cad7000004d98a010a76552b0703228fe000011071761494d3a6e0a7a8fb300000f00306f389c3b20682659e1000012401a1e96b45a860309543600002678b05fd90e725482569ca900005b8af70867d2334ad5248b3200005af6212006f31b7c567b43f1000022c63a77782f4e87226ed4e40000060f021bf950193f6618ca9300001e6a5e64da1f24599d28f48000002e7b2563e6b159a1594f2c0b00002ceb7c1b05e2134ab24ec587000059ae61308d5e633cb97a15b800002fbaf61c5c83799491438f2800006793054f52a329a28a73359c00000ec3a663837e30f1575b7b2e00001e38a666d34904d6a01399f400005edecb2f0a32093d26673b5a00004da8ea190cb83557dd296f86000034ffa750d5cf5ee1c6430000000001cb9b7f5495247e0b49ff1900004c87a17e0edb5b2cb87839f9000056569e008b6c15b0727a66f100005b162801d12666145d210d3c00005e4a770e593a22052d146c3a0000791f2a2ebd08703336191b11000056fac27186c7346265314b7a0000513ba05122f968c0587d119500007f4b053eca2c6c9eb66969170000058cd210ca146d873b2d55dc00003e9d264115d569a8dd6bcf7b00003c4b056f15ed000000000000000000000000000000000000\"" */ mload(/** @src 2:20943:20954  "code.length" */ var_code_mpos)
            /// @src 2:20960:21141  "assembly (\"memory-safe\") {..."
            mstore(var_code_mpos, or(0x61000080600a5f395ff3, shl(56, expr)))
            var_target := create(0, add(var_code_mpos, 22), add(expr, 10))
            mstore(var_code_mpos, expr)
            /// @src 2:21150:21201  "target == address(0) || target.codehash != expected"
            let expr_1 := /** @src 2:21150:21170  "target == address(0)" */ iszero(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ and(/** @src 2:21150:21170  "target == address(0)" */ var_target, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ sub(shl(160, 1), 1)))
            /// @src 2:21150:21201  "target == address(0) || target.codehash != expected"
            if iszero(expr_1)
            {
                expr_1 := /** @src 2:21174:21201  "target.codehash != expected" */ iszero(eq(/** @src 2:21174:21189  "target.codehash" */ extcodehash(var_target), /** @src 1:10535:10601  "0x4c46be3ae5336010116608a5c964eebd9a27a6c83f4b2f29e7ab482f74bfa107" */ 0x4c46be3ae5336010116608a5c964eebd9a27a6c83f4b2f29e7ab482f74bfa107))
            }
            /// @src 2:21146:21228  "if (target == address(0) || target.codehash != expected) revert HelperCallFailed()"
            if expr_1
            {
                /// @src 2:21210:21228  "HelperCallFailed()"
                mstore(/** @src 2:20960:21141  "assembly (\"memory-safe\") {..." */ 0, /** @src 2:29230:29248  "HelperCallFailed()" */ shl(230, 0x024535d7))
                /// @src 2:21210:21228  "HelperCallFailed()"
                revert(/** @src 2:20960:21141  "assembly (\"memory-safe\") {..." */ 0, /** @src 2:21210:21228  "HelperCallFailed()" */ 4)
            }
        }
        /// @ast-id 554 @src 2:25876:26108  "function _imageBuffer65K(uint256 size) pure returns (bytes memory image) {..."
        function fun_imageBuffer65K() -> var_image_mpos
        {
            /// @src 2:25955:26106  "assembly (\"memory-safe\") {..."
            var_image_mpos := mload(0x40)
            mstore(var_image_mpos, /** @src 1:10497:10502  "23174" */ 0x5a86)
            /// @src 2:25955:26106  "assembly (\"memory-safe\") {..."
            mstore(0x40, add(var_image_mpos, 23232))
        }
    }
    /// @use-src 2:"src/DFX.sol", 6:"src/ZKNOX_shake_compact.sol", 7:"src/ZKNOX_shake_fast.sol"
    object "DFX_434_deployed" {
        code {
 if eq(shr(224,calldataload(0)),0xface6501) { if iszero(eq(address(),loadimmutable("88"))) { revert(0,0) }  verbatim_0i_0o(hex"366102841861497c5777fff0000000ff000000ff0000000000000000fffff000f0ff7ffff3affff3afff3afff3affff3afff3afff3affff3afff3afff3affff3afff3b7fffe760ffe76ffe76ffe760ffe76ffe76ffe760ffe76ffe76ffe760ffe76ffe76790fff000000000ff000000000000000ffffff000000000000ffff7b010000000000100000000000100000000000000000000001000000007bff0000ff0000ff0000ff0000ff000000ff000000ff0000ff00000f007d0100000000000000000000001000000000000000000000010000000000007d0fffff00ffff000fff00000000000f00000fff000fffff000000000000007df00000ff0000000000ffff00fffff000fff00000000000000000000000007e0ff000000ff000f0fff000000000000000f0000000000000000000000000007e0fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7f01000100000000000000000010000000000000000001000000000001000100007ffff000fffff000000f000000000000ffffff00000000000000000000000000007a0fffff00000000000fffff00000000000fffff00000000000fffff7b040700080000000004070008000000000407000800000000040700088e600235805f35188c1662010001021886818a1677010000000000000000000000100000000000000000000000098e16816afff00000ff00000fff0f00168e0289160187828c168d0974fff00fff00000000ffff000000fffff0ffffff00001601911685028416018060141c831682036020528083168203595280602c1c8316820359528e01808e03168f60203580601e35188d1662010001021887818b1677010000000000000000000000100000000000000000000000098f16816afff00000ff00000fff0f00168f028a160188828d168e0974fff00fff00000000ffff000000fffff0ffffff00001601911686028516018060141c8416830359528084168303595280602c1c8416830359528f01808f0316178f603e3580603c35188d1662010001021887818b1677010000000000000000000000100000000000000000000000098f16816afff00000ff00000fff0f00168f028a160188828d168e0974fff00fff00000000ffff000000fffff0ffffff00001601911686028516018060141c8416830359528084167c03ff87e80100000003ff87e80100000003ff87e80100000003ff87e8019303595280602c1c8416830359528f01808f0316178f605c3580605a35188d1662010001021887818b1677010000000000000000000000100000000000000000000000098f16816afff00000ff00000fff0f00168f028a160188828d168e0974fff00fff00000000ffff000000fffff0ffffff00001601911686028516018060141c8416830359528084168303595280602c1c8416830359528f01808f0316178f607a3580607835188d1662010001021887818b1677010000000000000000000000100000000000000000000000098f16816afff00000ff00000fff0f00168f028a160188828d168e0974fff00fff00000000ffff000000fffff0ffffff00001601911686028516018060141c8416830359528084168303595280602c1c8416830359528f01808f0316178f60983580609635188d1662010001021887818b1677010000000000000000000000100000000000000000000000098f16816afff00000ff00000fff0f00168f028a160188828d168e0974fff00fff00000000ffff000000fffff0ffffff00001601911686028516018060141c8416830359528084168303595280602c1c8416830359528f01808f0316178f60b6358060b435188d1662010001021887818b1677010000000000000000000000100000000000000000000000098f16816afff00000ff00000fff0f00168f028a160188828d168e0974fff00fff00000000ffff000000fffff0ffffff00001601911686028516018060141c8416830359528084168303595280602c1c8416830359528f01808f0316178f60d4358060d235188d1662010001021887818b1677010000000000000000000000100000000000000000000000098f16816afff00000ff00000fff0f00168f028a160188828d168e0974fff00fff00000000ffff000000fffff0ffffff00001601911686028516018060141c8416830359528084168303595280602c1c84167a87e001000000000087e001000000000087e001000000000087e001930359528f01808f0316178f60f2358060f035188d1662010001021887818b1677010000000000000000000000100000000000000000000000098f16816afff00000ff00000fff0f00168f028a160188828d168e0974fff00fff00000000ffff000000fffff0ffffff00001601911686028516018060141c8416830359528084168303595280602c1c8416830359528f01808f0316178f610110358061010e35188d1662010001021887818b1677010000000000000000000000100000000000000000000000098f16816afff00000ff00000fff0f00168f028a160188828d168e0974fff00fff00000000ffff000000fffff0ffffff00001601911686028516018060141c8416830359528084168303595280602c1c8416830359528f01808f0316178f61012e358061012c35188d1662010001021887818b1677010000000000000000000000100000000000000000000000098f16816afff00000ff00000fff0f00168f028a160188828d168e0974fff00fff00000000ffff000000fffff0ffffff00001601911686028516018060141c8416830359528084168303595280602c1c84167fc706397163ade60df3b00b13dfbf6ecb4cda4e10229172acf1094a6e0087e0010359528f01808f0316178f61014c358061014a35188d1662010001021887818b1677010000000000000000000000100000000000000000000000098f16816afff00000ff00000fff0f00168f028a160188828d168e0974fff00fff00000000ffff000000fffff0ffffff00001601911686028516018060141c84167fc706397163ade60df3b00b13dfbf6ecb4cda4e10229172acf1094a6e0087e0010359528084168303595280602c1c8416830359528f01808f0316178f61016a358061016835188d1662010001021887818b1677010000000000000000000000100000000000000000000000098f16816afff00000ff00000fff0f00168f028a160188828d168e0974fff00fff00000000ffff000000fffff0ffffff00001601911686028516018060141c8416830359528084168303595280602c1c8416830359528f01808f0316178f610188358061018635188d1662010001021887818b1677010000000000000000000000100000000000000000000000098f16816afff00000ff00000fff0f00168f028a160188828d168e0974fff00fff00000000ffff000000fffff0ffffff00001601911686028516018060141c8416830359528084168303595280602c1c8416830359528f01808f0316178f6101a635806101a435188d1662010001021887818b1677010000000000000000000000100000000000000000000000098f16816afff00000ff00000fff0f00168f028a160188828d168e0974fff00fff00000000ffff000000fffff0ffffff00001601911686028516018060141c8416830359528084168303595280602c1c8416830359528f01808f0316178f6101c435806101c235188d1662010001021887818b1677010000000000000000000000100000000000000000000000098f16816afff00000ff00000fff0f00168f028a160188828d168e0974fff00fff00000000ffff000000fffff0ffffff00001601911686028516018060141c8416830359528084168303595280602c1c8416830359528f01808f0316178f6101e235806101e035188d1662010001021887818b1677010000000000000000000000100000000000000000000000098f16816afff00000ff00000fff0f00168f028a160188828d168e0974fff00fff00000000ffff000000fffff0ffffff00001601911686028516018060141c8416830359528084168303595280602c1c8416830359528f01808f0316178f61020035806101fe35188d1662010001021887818b1677010000000000000000000000100000000000000000000000098f16816afff00000ff00000fff0f00168f028a160188828d168e0974fff00fff00000000ffff000000fffff0ffffff00001601911686028516018060141c8416830359528084168303595280602c1c8416830359528f01808f0316178f61021e358061021c35188d1662010001021887818b1677010000000000000000000000100000000000000000000000098f16816afff00000ff00000fff0f00168f028a160188828d168e0974fff00fff00000000ffff000000fffff0ffffff00001601911686028516018060141c8416830359528084168303595280602c1c8416830359528f01808f0316178f61023c358061023a35188d1662010001021887818b1677010000000000000000000000100000000000000000000000098f16816afff00000ff00000fff0f00168f028a160188828d168e0974fff00fff00000000ffff000000fffff0ffffff00001601911686028516018060141c8416830359528084168303595280602c1c8416830359528f01808f0316178f61025a358061025835188d1662010001021887818b1677010000000000000000000000100000000000000000000000098f16816afff00000ff00000fff0f00168f028a160188828d168e0974fff00fff00000000ffff000000fffff0ffffff00001601911686028516018060141c8416830359528084168303595280602c1c8416830359528f01808f03161761027a358060a81c1786817fff00ff000000ff000000000000000000000000000000ff000000ff0000000000167e010000000000000010000000000000000000000100010000000000100000000971ffff000000000000000f00000000000fffff169077ff000000000000000000000000000000ffff0000ff00ff00167810000000100000000001000000000000000000000010001000027a0fffff00000000000f000000000000000ffff00000000000000000161780830359527fffffffffffffff3affffffffffffff3affffffffffffff3affffffffffffff3b01807a0ffe7600000000000ffe7600000000000ffe7600000000000ffe760316177f800000800008000080000080000800008000008000080000800000800008000016614973575b7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7bffffffff00000000ffffffff00000000ffffffff00000000ffffffff7fffffffff00000000ffffffff00000000ffffffff00000000ffffffff000000007a7fe0010000000000000000000000000000000000000000000000006020518480610420516792e0bb0900ca208702851684098516828101920361022051826106205180830366100200601404410292016772f78cfd503a13e5028483820389168809891684810194039201871686098716848101940383610120516107205180820391016103205161052051808203910180830367a3e89edfe6bbef2f028285036540100380c02902818193680105b47d13dbfcd77f0201956703fffff7fdff8fe80201936801421cc0abf17b06e002039167040080180501103a0201888385038d168c098d168881019803610520529661042052878782018c168b098c168681019603610720529461062052018816870988168082036103205201602052038416830984168181019103936040518680610440516792e0bb0900ca208702871686098316828101920361024051826106405180830366100200601404410292016772f78cfd503a13e502848382038b168a09871684810194039201891688098516848101940383610140516107405180820391016103405161054051808203910180830367a3e89edfe6bbef2f028285036540100380c02902818193680105b47d13dbfcd77f0201956703fffff7fdff8fe80201936801421cc0abf17b06e002039167040080180501103a0201888385038f168e098b168881019803610540529661044052878782018e168d098a168681019603610740529461064052018a1689098616808203610340520160405203861685098216818101910360c0516108ed02886104c051610d450280830392016102c051826106c051808303670ee1dd5992a9f75902920167ab95710516638eba02848382038d168c098916848101940392018b168a0987168481019403836101c0516107c05180820391016103c0516105c0518082039101808303678352147e7b75e0840282850367023bceef44332e440281819368016c006a428fcf6ec20201956733ffb8862217799a020193679aa3beba671c524c0203916738775664aa7dd6220201888385037fffffffff00000000ffffffff00000000ffffffff00000000ffffffff00000000167a7fe001000000000000000000000000000000000000000000000000098d1688810198036105c052966104c052878782017fffffffff00000000ffffffff00000000ffffffff00000000ffffffff00000000168f098c1686810196036107c052946106c052018c168b0988168082036103c0520160c05203881687098416818101910360a0516108ed028a6104a051610d450280830392016102a051826106a051808303670ee1dd5992a9f75902920167ab95710516638eba02848382038f168e098b16848101940392018d168c0989168481019403836101a0516107a05180820391016103a0516105a0518082039101808303678352147e7b75e0840282850367023bceef44332e440281819368016c006a428fcf6ec20201956733ffb8862217799a020193679aa3beba671c524c0203916738775664aa7dd6220201888385037fffffffff00000000ffffffff00000000ffffffff00000000ffffffff00000000167a7fe001000000000000000000000000000000000000000000000000098f1688810198036105a052966104a052878782017fffffffff00000000ffffffff00000000ffffffff00000000ffffffff00000000167a7fe001000000000000000000000000000000000000000000000000098e1686810196036107a052946106a052018e168d098a168082036103a052016102a052038a168909861680820360a0520197610100516108ed028b61050051610d45028083039201610300518261070051808303670ee1dd5992a9f75902920167ab95710516638eba028483820388168f098c168481019403920186168d098a168481019403836102005161080051808203910161040051610600518082039101808303678352147e7b75e0840282850367023bceef44332e440281819368016c006a428fcf6ec20201956733ffb8862217799a020193679aa3beba671c524c0203916738775664aa7dd6220201888385038c167a7fe001000000000000000000000000000000000000000000000000097bffffffff00000000ffffffff00000000ffffffff00000000ffffffff168881019803610600529661050052878782018b167a7fe001000000000000000000000000000000000000000000000000098f1686810196036108005294610700520187168e098b1680820361040052015f520383168a09871681810191036060516108ed028d61046051610d45028083039201610260518261066051808303670ee1dd5992a9f75902920167ab95710516638eba02848382038a167a7fe001000000000000000000000000000000000000000000000000098e168481019403920188168f098c168481019403836101605161076051808203910161036051610560518082039101808303678352147e7b75e0840282850367023bceef44332e440281819368016c006a428fcf6ec20201956733ffb8862217799a020193679aa3beba671c524c0203916738775664aa7dd6220201888385038e167a7fe001000000000000000000000000000000000000000000000000097bffffffff00000000ffffffff00000000ffffffff00000000ffffffff168881019803610560529661046052878782018d167a7fe001000000000000000000000000000000000000000000000000097bffffffff00000000ffffffff00000000ffffffff00000000ffffffff1686810196036107605294610660520189167a7fe001000000000000000000000000000000000000000000000000098d168082036103605201610260520385168c098916808203606052019960e0516108ed028e6104e051610d450280830392016102e051826106e051808303670ee1dd5992a9f75902920167ab95710516638eba02848382038b1688098f1684810194039201891686098d168481019403836101e0516107e05180820391016103e0516105e0518082039101808303678352147e7b75e0840282850367023bceef44332e440281819368016c006a428fcf6ec20201956733ffb8862217799a020193679aa3beba671c524c0203916738775664aa7dd6220201888385038f168c097bffffffff00000000ffffffff00000000ffffffff00000000ffffffff1688810198036105e052966104e052878782018e168b097bffffffff00000000ffffffff00000000ffffffff00000000ffffffff1686810196036107e052946106e052018a1687098e168082036103e052016102e05203861683098a1680820360e05201986080516108ed028f61048051610d45028083039201610280518261068051808303670ee1dd5992a9f75902920167ab95710516638eba02848382038c1689098716848101940392018a16870985168481019403836101805161078051808203910161038051610580518082039101808303678352147e7b75e0840282850367023bceef44332e440281819368016c006a428fcf6ec20201956733ffb8862217799a020193679aa3beba671c524c0203916738775664aa7dd6220201888385037fffffffff00000000ffffffff00000000ffffffff00000000ffffffff00000000168d098b168881019803610580529661048052878782018f168c098a168681019603610780529461068052018b1688098616808203610380520161028052038716840982168082036080520194610740517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6107c05167e504113a466f273e028316850983168082039101610780517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff610800518181672e7c48b534bbc489028467f5bafcd3bef61609020187168909871685810161048702950360d30292675352d20dddd3591c029067bb5724526650ef7102018516870985168083036102bf0292016102a502610720517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6107a051671afbeec5b990d8c5028716890987168082039101610760517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6107e05181816744a8dbad99af1092028467acad2df2222ca6e702018b168d098b16858101611fa902950360ef029267f5bafcd3bef616090290672e7c48b534bbc489020189168b098916828101610ff20292036116a8029381810161080052036107e052938082036107c052016107a052818101610780520361076052818103610740520161072052610620517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6106a0516731f99e038da762bf028316850983168181019103610660517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6106e0518181674e6b302f356cfcd602846725693e04aeafa28d02018716890987168581016119890295036100150292679eee044334c4aac30290674a020def77c2119602018516870985168281016118ed02920361119a02610640517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6106c0516731f99e038da762bf028716890987168082039101610680517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff610700518181674a020def77c211960284679eee044334c4aac302018b168d098b1685810161053002950361027102926725693e04aeafa28d0290674e6b302f356cfcd6020189168b098916828101610322029203610f3e029381810361070052016106e052938181036106c052016106a052818101610680520361066052808203610640520161062052610520517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6105a051675f70bd707aa3c7fe028316850983168181019103610560517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6105e051818167481564c907784c06028467e3936f149e49691f020187168909871685810161160e0295036106c802926796d193372aa43abb029067d780446217fd3b200201851687098516828101610cf7029203610d1602610540517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6105c051675f70bd707aa3c7fe028716890987168082039101610580517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff61060051818167d780446217fd3b2002846796d193372aa43abb02018b168d098b1685810161018402950361037d029267e3936f149e49691f029067481564c907784c06020189168b0989168281016103910292036099029381810361060052016105e052938181036105c052016105a052808203610580520161056052808203610540520161052052610420517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6104a05167d67c3f62e0394893028316850983168181019103610460517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6104e051818167c791e8eb16f3e6cd028467c21d0fbfb5cdf4130201871689098716858101610bc3029503610deb029267adad5bfba43114fe029067724c502f733c70370201851687098516828101610c2202920361052f02610440517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6104c05167d67c3f62e0394893028716890987168082039101610480517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff61050051818167724c502f733c7037028467adad5bfba43114fe02018b168d098b168581016101d1029503610168029267c21d0fbfb5cdf413029067c791e8eb16f3e6cd020189168b09891682810161044c0292036105a5029381810161050052036104e052938181016104c052036104a052808203610480520161046052808203610440520161042052610320517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6103a0516722164d4f272f2d7f028316850983168181019103610360517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6103e051818167da96c1fb51505d76028467d183b74acb443b7a02018716890987168581016118f70295036101d102926744a8dbad99af10920290679eee044334c4aac30201851687098516828101610833029203610a5702610340517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6103c0516722164d4f272f2d7f028716890987168082039101610380517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff610400518181679eee044334c4aac302846744a8dbad99af109202018b168d098b16858101610270029503610175029267d183b74acb443b7a029067da96c1fb51505d76020189168b098916828101610117029203610c22029381810361040052016103e052938181036103c052016103a0528181036103805201610360528082036103405201610320526020517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6102a051677fde288a66487d54028316850983168181019103610260517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6102e051818167f5bafcd3bef616090284674a020def77c2119602018716890987168581016105110295036113a20292674e6b302f356cfcd60290675352d20dddd3591c020185168709851682810161129e0292036105d1026040517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff60c051677fde288a66487d54028716890987168082039101610280517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff5f518181675352d20dddd3591c0284674e6b302f356cfcd602018b168d098b168581016102b9029503601d0292674a020def77c21196029067f5bafcd3bef61609020189168b0989168281016111a702920360cd029381810161030052036102e052938181036102c052016102a0528082036102805201610260528181036102405201610220528e7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff60a0516701ba56922fded3570283168509831681810191036060517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff60e05181816796d193372aa43abb028467c791e8eb16f3e6cd02018716890987168581016115140295036118a90292678db3afd08cc38fcc029067e3936f149e49691f0201851687098516828101610f3e029203610523028c7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8c6701ba56922fded3570287168909871680820391016080517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8b818167e3936f149e49691f0284678db3afd08cc38fcc02018b168d098b16858101601502950361010d029267c791e8eb16f3e6cd02906796d193372aa43abb020189168b09891682810161052b0292036104c3029381810161020052036101e052938181036101c052016101a0528082036101805201610160528082036101405201610120528b7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8f67e111febd8b655e420283168509831681810191038e7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8e818167c21d0fbfb5cdf413028467b7ea9b36f887b3fd02018716890987168581016102a5029503610ff9029267d780446217fd3b200290675252a4045bceeb05020185168709851682810160d3029203611137028d7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8d67e111febd8b655e420287168909871680820391018b7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8c8181675252a4045bceeb05028467d780446217fd3b2002018b168d098b168581016116a8029503610424029267b7ea9b36f887b3fd029067c21d0fbfb5cdf413020189168b09891682810160ef02920361021d0293818101610100520360e0529380820360c0520160a0528082036080520160605290818103604052016020526108006020f35b60015f5260205ff35b36605d14614e93573660a014614999576108006020602037614d3f565b670100000000007fe060881b5f526107f860086005602035811c61081f5260403582815f1a61080151861682816106805e5e828160011a61080251861682816106b85e5e828160021a61080351861682816106b05e5e828160031a61080451861682816106a85e5e828160041a61080551861682816106a05e5e8281831a61080651861682816106d85e5e828160061a61080751861682816106d05e5e828160071a61080851861682816106c85e5e8281811a61080951861682816106c05e5e828160091a61080a51861682816106f85e5e8281600a1a61080b51861682816106f05e5e8281600b1a61080c51861682816106e85e5e8281600c1a61080d51861682816106e05e5e8281600d1a61080e51861682816107185e5e8281600e1a61080f51861682816107105e5e8281600f1a61081051861682816107085e5e828160101a61081151861682816107005e5e828160111a61081251861682816107385e5e828160121a61081351861682816107305e5e828160131a61081451861682816107285e5e828160141a61081551861682816107205e5e828160151a61081651861682816107585e5e828160161a61081751861682816107505e5e828160171a61081851861682816107485e5e606035821c61081f5260803583815f1a61080151871682816107405e5e838160011a61080251871682816107785e5e838160021a61080351871682816107705e5e838160031a61080451871682816107685e5e838160041a61080551871682816107605e5e8381841a61080651871682816107985e5e838160061a61080751871682816107905e5e838160071a61080851871682816107885e5e8381811a61080951871682816107805e5e838160091a61080a51871682816107b85e5e8381600a1a61080b51871682816107b05e5e8381600b1a61080c51871682816107a85e5e8381600c1a61080d51871682816107a05e5e8381600d1a61080e51871682816107d85e5e8381600e1a61080f51871682816107d05e5e8381600f1a61081051871682816107c85e5e838160101a61081151871682816107c05e5e838160111a61081251871682816107f85e5e838160121a61081351871682816107f05e5e838160131a61081451871682816107e85e5e838160141a61081551871682816107e05e5e838160151a61081651871660200182816108185e5e838160161a61081751871660200182816108105e5e838160171a61081851871660200182816108085e5e838160181a61081951871660200182816108005e5e5b7b037f200700000000037f200700000000037f200700000000037f2007602051810160205260405181016040526060518101606052608051810160805260a051810160a05260c051810160c05260e051810160e0526101005101610100527c03ff00080000000003ff00080000000003ff00080000000003ff000800610120518101610120526101405181016101405261016051810161016052610180518101610180526101a05181016101a0526101c05181016101c0526101e05181016101e05261020051810161020052610220518101610220526102405181016102405261026051810161026052610280518101610280526102a05181016102a0526102c05181016102c0526102e05181016102e0526103005101610300527fc70639716326060cf3b00b13df378eca4cda4e10220992abf1094a6e0000000061042051810161042052610440510161044052613156565b600160573560d01c8060081c810381601f1a818317658080808080801660378211179060031b602035811b906101b8035f19901b196037351617176151d257806520202020202016614ff65760031b61518660ff361904614f1384601a1a355f85601a1a828060081c81810387011818851681610100031b6151d2578503565b505952614f3f84601b1a355f85601b1a828060081c81810387011818851681610100031b6151d2578503565b505952614f6b84601c1a355f85601c1a828060081c81810387011818851681610100031b6151d2578503565b505952614f9784601d1a355f85601d1a828060081c81810387011818851681610100031b6151d2578503565b505952614fc384601e1a355f85601e1a828060081c81810387011818851681610100031b6151d2578503565b505952614fef84601f1a355f85601f1a828060081c81810387011818851681610100031b6151d2578503565b505952595ff35b61518960ff36190461500d83601a1a5f86601a1a85565b50595261501f83601b1a5f86601b1a85565b50595261503183601c1a5f86601c1a85565b50595261504383601d1a5f86601d1a85565b50595261505583601e1a5f86601e1a85565b50595261506783601f1a5f86601f1a85565b505952595ff35b3591828060081c81810387011818851681610100031b6151d25761518603565b878260011a1b175b878260021a1b175b878260031a1b175b878260041a1b175b878260051a1b175b878260061a1b175b878260071a1b175b878260081a1b175b878260091a1b175b8782600a1a1b175b8782600b1a1b175b8782600c1a1b175b8782600d1a1b175b8782600e1a1b175b8782600f1a1b175b878260101a1b175b878260111a1b175b878260121a1b175b878260131a1b175b878260141a1b175b878260151a1b175b878260161a1b175b878260171a1b175b878260181a1b175b878260191a1b175b8782601a1a1b175b8782601b1a1b175b8782601c1a1b175b8782601d1a1b175b8782601e1a1b175b8782601f1a1b175b91565b602083106151c85788929091856151a260f85f8661506e565b5090501791601e900390601e9003856151bf8260031b5f8561506e565b50925050501791565b9160031b9161506e565b60015f5260205ff3") stop() }
 if eq(shr(224,calldataload(0)),0xface6502) { if iszero(eq(address(),loadimmutable("86"))) { revert(0,0) }  verbatim_0i_0o(hex"5f5f5f5f5f5f5f7b07fe00100000000007fe00100000000007fe00100000000007fe00107fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7b02ff40060000000002ff40060000000002ff40060000000002ff40067bffffffff00000000ffffffff00000000ffffffff00000000ffffffff7fffffffff00000000ffffffff00000000ffffffff00000000ffffffff000000007a7fe001000000000000000000000000000000000000000000000000846712613e2ac835bfde610718358801610758356107983588016107d8356107f8356107383585810195038761077835868101960389836718f93e1d94e907160282676d30cf5974be84b602018d168c098d1692676d8e7ec4942788b8029067ac4894cca1feee7602018b168a098b166107b8358581019503898486038b836735be5529cdc926ad02826797adb23d33e887b902018f168e098f1692679ec5761ffd130cc802906791f62a66ad56904802018d168c098d16928a8f830382038b028e168d098e166107f8520161077852888d8303820389028c168b098c166107b85201610738520185838503828403888267345e05188a185d02028267629a6dd640b4889f02018c168b098c166107d8526766f49657acbe88470290677c1da06fe0b7561302018916880989166107585201910180820161071852030283168209831661079852846793c9492ab81bb97d610618358801610658356106983588016106d8356106f835610638358581019503876106783586810196038983673b2236174164328802826772c29bc16b234dfc02018d168c098d169267dc919eae8864c41f0290678ed3c7d44d83c05402018b168a098b166106b8358581019503898486038b836787560c7471035ff40282673473145c30e3887f02018f168e098f169267bfceb02c6dbb1deb0290675f07050332c2b24602018d168c098d16928a8f830382038b028e168d098e166106f8520161067852888d8303820389028c168b098c166106b85201610638520185838503828403888267b50984f72ac0c9db028267d360fc98641fdf2e02018c168b098c166106d85267aea405a420fcfefc0290673327b7879275963f020189168809891661065852019101808201610618520302831682098316610698528467ae1024ad0af96c44610518358801610558356105983588016105d8356105f8356105383585810195038761057835868101960389836799ca1d53c0b58de1028267c73aef2d55770b1602018d168c098d1692676b1c5e4157996baa029067de894a9592cf90bd02018b168a098b166105b8358581019503898486038b836738a103cfb1e4e1d3028267a6e2053388d7d6e302018f168e098f169267e3a10e7c5cfa4dd8029067f3f5b58575f279b102018d168c098d16928a8f830382038b028e168d098e166105f8520161057852888d8303820389028c168b098c166105b8520161053852018583850382840388826745c31a3b088db55b028267a9fd5200857d664d02018c168b098c166105d852676ba99d9010c91a230290670d42eaa02233548f020189168809891661055852019101808201610518520302831682098316610598528467beeff47f3fe70340610418358801610458356104983588016104d8356104f8356104383585810195038761047835868101960389836789c598528971bf5b0282671102b08a1d263d5402018d168c098d169267be23655d10796c390290679cf7569bb840e0c602018b168a098b166104b8358581019503898486038b8367588163a7e73284d10282679e7b5b99efc4c55002018f168e098f1692677ac50a4d092db95a029067c0b603ff93dd001702018d168c098d16928a8f830382038b028e168d098e166104f8520161047852888d8303820389028c168b098c166104b852016104385201858385038284038882676d83f4220097e9f8028267ec5e8fcb35addd0a02018c168b098c166104d85267eb54f967aff936ec02906728cf337b40692bc90201891688098916610458520191018082016104185203028316820983166104985284678cfe3a74a0b34b90610318358801610358356103983588016103d8356103f835610338358581019503876103783586810196038983678ed3c7d44d83c054028267dc919eae8864c41f02018d168c098d1692676d30cf5974be84b602906718f93e1d94e9071602018b168a098b166103b8358581019503898486038b836740314fd39244f2160282675f07050332c2b24602018f168e098f169267ca41aad63236e95402906797adb23d33e887b902018d168c098d16928a8f830382038b028e168d098e166103f8520161037852888d8303820389028c168b098c166103b85201610338520185838503828403888267ccd848786d8a79c2028267aea405a420fcfefc02018c168b098c166103d85267629a6dd640b4889f029067cba1fae775e7b2ff0201891688098916610358520191018082016103185203028316820983166103985284671eb51b09581ffd4e610218358801610258356102983588016102d8356102f835610238358581019503876102783586810196038983676d8e7ec4942788b802826753b76b335e01218b02018d168c098d16926778a9f38b8efcb00d0290673473145c30e3887f02018b168a098b166102b8358581019503898486038b836791f62a66ad5690480282679ec5761ffd130cc802018f168e098f1692673b223617416432880290678d3d643e94dcc20502018d168c098d16928a8f830382038b028e168d098e166102f8520161027852888d8303820389028c168b098c166102b852016102385201858385038284038882677c1da06fe0b75613028267990b69a8534187ba02018c168b098c166102d85267b50984f72ac0c9db029067d360fc98641fdf2e020189168809891661025852019101808201610218520302831682098316610298528467eef89a48a0f3b3aa610118358801610158356101983588016101d8356101f83561013835858101950387610178358681019603898367e3a10e7c5cfa4dd80282670c0a4a7a8a0d965002018d168c098d16926789c598528971bf5b029067eefd4f75e2d9d2ad02018b168a098b166101b8358581019503898486038b836794e3a1bea866a457028267de894a9592cf90bd02018f168e098f1692679e7b5b99efc4c550029067588163a7e73284d102018d168c098d16928a8f830382038b028e168d098e166101f8520161017852888d8303820389028c168b098c166101b852016101385201858385038284038882676ba99d9010c91a230282670d42eaa02233548f02018c168b098c166101d8526713a17034ca5232f70290676d83f4220097e9f802018916880989169f500191018082019f5003028316820983169c50849067254dc526ae2142f393926018358801605835609835880160d83560f83560383585810195038860783586810196038a8367be23655d10796c390282676308a96447bf2f3b02018a168b098c169267c73aef2d55770b1602906799ca1d53c0b58de10201881689098a1660b83585810195038a8486038c8367c0b603ff93dd00170282677ac50a4d092db95a02018c168d098e169267c75efc304e1b2e2e029067a6e2053388d7d6e302018a168b098c16928b8f830382038f028b168c098d169f50019e50898d830382038d0289168a098b169c50019e50018683850382840389826728cf337b40692bc902826714ab06985006d915020189168a098b169f5067a9fd5200857d664d029067ba3ce5c4f7725aa602018616870988169e50019101818103910195021609168b80820391016103985161059851610498517ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe000000006106985161029851858103950161079851858501818401838a0381830380820167668cf871024fb1e802880191670200200400c0280902820161029852670200200400c02808020161069852019203888101980396018181017f86635e06a0d5185080859ea9cc040ba799a9a75b4ecc021507d6dc92000000000167ff00000200801c07026098520367016d1f44f6ff35e0020161049852038181019103808303671ffbffbff7fe7fb00282850167525c176120194411027ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe0000000001936603fffff7fdff9002810191673ffbff7fe7fafef00201936707fa4b82ec2403280283038082016101985203610798526763421cc0abf17b0702018082016103985203610598528980820391016103185161051851610418517ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe000000006106185161021851858103950161071851858501818401838a0381830380820167668cf871024fb1e802880191670200200400c0280902820161021852670200200400c02808020161061852019203888101980396018181017f86635e0648eb17a080859ea9741a0af799a9a75af6e2016507d6dc91a815ff500167ff00000200801c07026018520367016d1f44f6ff35e0020161041852038181019103808303671ffbffbff7fe7fb00282850167525c176120194411027ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe0000000001936603fffff7fdff9002810191673ffbff7fe7fafef00201936707fa4b82ec2403280283038082016101185203610718526763421cc0abf17b0702018082016103185203610518526101b85180820391016103b8516105b8516104b8517ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe000000006106b8516102b85185810395016107b851858501818401838a0381830380820167668cf871024fb1e802880191670200200400c028090282016102b852670200200400c0280802016106b852019203888101980396018181017f86635e06a0d5185080859ea9cc040ba799a9a75b4ecc021507d6dc92000000000167ff00000200801c070260b8520367016d1f44f6ff35e002016104b852038181019103808303671ffbffbff7fe7fb00282850167525c176120194411027ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe0000000001936603fffff7fdff9002810191673ffbff7fe7fafef00201936707fa4b82ec2403280283038082016101b852036107b8526763421cc0abf17b0702018082016103b852036105b8526101f85180820391016103f8516105f8516104f8517ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe000000006106f8516102f85185810395016107f851858501818401838a0381830380820167668cf871024fb1e802880191670200200400c028090282016102f852670200200400c0280802016106f852019203888101980396018181017f86635e06a0d5185080859ea9cc040ba799a9a75b4ecc021507d6dc92000000000167ff00000200801c070260f8520367016d1f44f6ff35e002016104f852038181019103808303671ffbffbff7fe7fb00282850167525c176120194411027ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe0000000001936603fffff7fdff9002810191673ffbff7fe7fafef00201936707fa4b82ec2403280283038082016101f852036107f8526763421cc0abf17b0702018082016103f852036105f8526101785180820391016103785161057851610478517ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe000000006106785161027851858103950161077851858501818401838a0381830380820167668cf871024fb1e802880191670200200400c0280902820161027852670200200400c02808020161067852019203888101980396018181017f86635e06a0d5185080859ea9cc040ba799a9a75b4ecc021507d6dc92000000000167ff00000200801c07026078520367016d1f44f6ff35e0020161047852038181019103808303671ffbffbff7fe7fb00282850167525c176120194411027ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe0000000001936603fffff7fdff9002810191673ffbff7fe7fafef00201936707fa4b82ec2403280283038082016101785203610778526763421cc0abf17b0702018082016103785203610578526101d85180820391016103d8516105d8516104d8517ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe000000006106d8516102d85185810395016107d851858501818401838a0381830380820167668cf871024fb1e802880191670200200400c028090282016102d852670200200400c0280802016106d852019203888101980396018181017f86635e06a0d5185080859ea9cc040ba799a9a75b4ecc021507d6dc92000000000167ff00000200801c070260d8520367016d1f44f6ff35e002016104d852038181019103808303671ffbffbff7fe7fb00282850167525c176120194411027ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe0000000001936603fffff7fdff9002810191673ffbff7fe7fafef00201936707fa4b82ec2403280283038082016101d852036107d8526763421cc0abf17b0702018082016103d852036105d8526101385180820391016103385161053851610438517ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe000000006106385161023851858103950161073851858501818401838a0381830380820167668cf871024fb1e802880191670200200400c0280902820161023852670200200400c02808020161063852019203888101980396018181017f86635e06a0d5185080859ea9cc040ba799a9a75b4ecc021507d6dc92000000000167ff00000200801c07026038520367016d1f44f6ff35e0020161043852038181019103808303671ffbffbff7fe7fb00282850167525c176120194411027ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe0000000001936603fffff7fdff9002810191673ffbff7fe7fafef00201936707fa4b82ec2403280283038082016101385203610738526763421cc0abf17b07020180820161033852036105385281810391016103585161055851610458517ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe000000006106585161025851858103950161075851858501818401838a0381830380820167668cf871024fb1e802880191670200200400c0280902820161025852670200200400c02808020161065852019203888101980396018181017f86635e06a0d5185080859ea9cc040ba799a9a75b4ecc021507d6dc92000000000167ff00000200801c07026058520367016d1f44f6ff35e0020161045852038181019103808303671ffbffbff7fe7fb00282850167525c176120194411027ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe0000000001936603fffff7fdff9002810191673ffbff7fe7fafef00201936707fa4b82ec2403280283038082016101585203610758526763421cc0abf17b07020181810391017ff800000000000000f800000000000000f800000000000000f8000000000000007ef800000000000000f800000000000000f800000000000000f800000000000078100000000000000000100000000000010000000000000000017ef000f000f000f000f000f000f000f000f000f000f000f000f000f000f000f0610818358081607f1c186faaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa166f8000000000000000000000000000000102188081603e1c1877cccccccccccccccc0000000000000000cccccccccccccccc166740000000000000010218808160281c187aff00ff0000000000ff00ff0000000000ff00ff0000000000ff00ff16650100000000010218808160141c187d0f0f00000f0f00000f0f00000f0f00000f0f00000f0f00000f0f00000f0f166210000102187f0808080808080808080808080808080808080808080808080808080808080808609851861660b6517df800000000000000f800000000000000f800000000000000f80000000000160160d4517bf800000000000000f800000000000000f800000000000000f80000001660f25179f800000000000000f800000000000000f800000000000000f8001601016101975186166101b5517cf800000000000000f800000000000000f800000000000000f80000000016016101d3517af800000000000000f800000000000000f800000000000000f80000166101f15178f800000000000000f800000000000000f800000000000000f8160101018260031b821618810160185187166036517df800000000000000f800000000000000f800000000000000f8000000000016016054517bf800000000000000f800000000000000f800000000000000f80000001660725179f800000000000000f800000000000000f800000000000000f800160101610117518716610135517cf800000000000000f800000000000000f800000000000000f8000000001601610153517af800000000000000f800000000000000f800000000000000f80000166101715178f800000000000000f800000000000000f800000000000000f8160101018360011c83161882018060081c851686025f528160081c8516860260085284168502601052831684026018526102985186166102b6517df800000000000000f800000000000000f800000000000000f8000000000016016102d4517bf800000000000000f800000000000000f800000000000000f8000000166102f25179f800000000000000f800000000000000f800000000000000f8001601016103975186166103b5517cf800000000000000f800000000000000f800000000000000f80000000016016103d3517af800000000000000f800000000000000f800000000000000f80000166103f15178f800000000000000f800000000000000f800000000000000f8160101018283018216188101610218518716610236517df800000000000000f800000000000000f800000000000000f800000000001601610254517bf800000000000000f800000000000000f800000000000000f8000000166102725179f800000000000000f800000000000000f800000000000000f800160101610317518716610335517cf800000000000000f800000000000000f800000000000000f80000000016018960281c7af800000000000000f800000000000000f800000000000000f80000166103715178f800000000000000f800000000000000f800000000000000f8160101018360031c83161882018060081c851686026020528160081c8516860260285284168502603052831684026038526104985186166104b6517df800000000000000f800000000000000f800000000000000f8000000000016016104d4517bf800000000000000f800000000000000f800000000000000f8000000166104f25179f800000000000000f800000000000000f800000000000000f8001601016105975186166105b5517cf800000000000000f800000000000000f800000000000000f80000000016016105d3517af800000000000000f800000000000000f800000000000000f80000166105f15178f800000000000000f800000000000000f800000000000000f8160101018260021b8216188101610418518716610436517df800000000000000f800000000000000f800000000000000f800000000001601610454517bf800000000000000f800000000000000f800000000000000f8000000166104725179f800000000000000f800000000000000f800000000000000f800160101610517518716610535517cf800000000000000f800000000000000f800000000000000f80000000016018a60281c7af800000000000000f800000000000000f800000000000000f80000166105715178f800000000000000f800000000000000f800000000000000f8160101018360021c83161882018060081c851686026040528160081c8516860260485284168502605052831684026058526106985186166106b6517df800000000000000f800000000000000f800000000000000f8000000000016016106d4517bf800000000000000f800000000000000f800000000000000f8000000166106f25179f800000000000000f800000000000000f800000000000000f8001601016107975186166107b5517cf800000000000000f800000000000000f800000000000000f80000000016016107d3517af800000000000000f800000000000000f800000000000000f80000166107f15178f800000000000000f800000000000000f800000000000000f8160101018282161881019160041c8116610618518716610636517df800000000000000f800000000000000f800000000000000f800000000001601610654517bf800000000000000f800000000000000f800000000000000f8000000166106725179f800000000000000f800000000000000f800000000000000f800160101610717518716610735517cf800000000000000f800000000000000f800000000000000f8000000001601610753517af800000000000000f800000000000000f800000000000000f80000166107715178f800000000000000f800000000000000f800000000000000f81601010118018060081c831684026060528160081c8316840260685282168302607052160260785260805ff3") stop() }

            {
                /// @src 2:1109:15495  "contract DFX is ISigVerifier {..."
                mstore(64, memoryguard(0x80))
                if iszero(lt(calldatasize(), 4))
                {
                    switch shr(224, calldataload(0))
                    case 0x024ad318 {
                        if callvalue() { revert(0, 0) }
                        if slt(add(calldatasize(), 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc), 96) { revert(0, 0) }
                        let offset := calldataload(4)
                        if gt(offset, 0xffffffffffffffff) { revert(0, 0) }
                        let value0, value1 := abi_decode_bytes_calldata(add(4, offset), calldatasize())
                        let offset_1 := calldataload(68)
                        if gt(offset_1, 0xffffffffffffffff) { revert(0, 0) }
                        let value3, value4 := abi_decode_bytes_calldata(add(4, offset_1), calldatasize())
                        /// @src 2:7561:7835  "assembly (\"memory-safe\") {..."
                        if xor(value4, 3309)
                        {
                            mstore(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0, /** @src 2:7561:7835  "assembly (\"memory-safe\") {..." */ 0xffffffff)
                            mstore(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 32, 0)
                            /// @src 2:7561:7835  "assembly (\"memory-safe\") {..."
                            return(28, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 32)
                        }
                        /// @src 2:7854:7856  "pk"
                        fun_validate(value0, value1)
                        /// @src 2:7990:8271  "assembly (\"memory-safe\") {..."
                        let var_transcript_mpos := mload(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 64)
                        /// @src 2:7990:8271  "assembly (\"memory-safe\") {..."
                        mstore(var_transcript_mpos, 98)
                        mstore(add(var_transcript_mpos, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 96), 0)
                        /// @src 2:7990:8271  "assembly (\"memory-safe\") {..."
                        mstore(add(var_transcript_mpos, 98), /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ calldataload(36))
                        /// @src 2:7990:8271  "assembly (\"memory-safe\") {..."
                        mstore(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 64, /** @src 2:7990:8271  "assembly (\"memory-safe\") {..." */ add(var_transcript_mpos, 130))
                        /// @src 2:8417:8586  "assembly (\"memory-safe\") {..."
                        mstore(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0, /** @src 2:8417:8586  "assembly (\"memory-safe\") {..." */ shl(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 224, /** @src 2:8417:8586  "assembly (\"memory-safe\") {..." */ xor(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0xffffffff, /** @src 2:8417:8586  "assembly (\"memory-safe\") {..." */ mul(iszero(iszero(/** @ast-id 433 */ /** @ast-id 433 */ fun_verifyTranscript65(/** @src 2:8297:8343  "_verifyTranscript65(pk, transcript, signature)" */ var_transcript_mpos, value3))), /** @src 2:8417:8586  "assembly (\"memory-safe\") {..." */ 0xfdb52ce7))))
                        return(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0, 32)
                    }
                    case 0x067874cf {
                        if callvalue() { revert(0, 0) }
                        if slt(add(calldatasize(), 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc), 128) { revert(0, 0) }
                        let offset_2 := calldataload(4)
                        if gt(offset_2, 0xffffffffffffffff) { revert(0, 0) }
                        let value0_1, value1_1 := abi_decode_bytes_calldata(add(4, offset_2), calldatasize())
                        let offset_3 := calldataload(36)
                        if gt(offset_3, 0xffffffffffffffff) { revert(0, 0) }
                        let value2, value3_1 := abi_decode_bytes_calldata(add(4, offset_3), calldatasize())
                        let offset_4 := calldataload(68)
                        if gt(offset_4, 0xffffffffffffffff) { revert(0, 0) }
                        let value4_1, value5 := abi_decode_bytes_calldata(add(4, offset_4), calldatasize())
                        let offset_5 := calldataload(100)
                        if gt(offset_5, 0xffffffffffffffff) { revert(0, 0) }
                        let value6, value7 := abi_decode_bytes_calldata(add(4, offset_5), calldatasize())
                        /// @src 2:5834:6012  "assembly (\"memory-safe\") {..."
                        if xor(value5, 3309)
                        {
                            mstore(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0, 0x4be6321b)
                            /// @src 2:5834:6012  "assembly (\"memory-safe\") {..."
                            revert(28, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 4)
                        }
                        /// @src 2:6031:6033  "pk"
                        fun_validate(value0_1, value1_1)
                        /// @src 2:6235:6881  "assembly (\"memory-safe\") {..."
                        if gt(value7, 255)
                        {
                            mstore(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0, 0xccd79ec5)
                            /// @src 2:6235:6881  "assembly (\"memory-safe\") {..."
                            revert(28, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 4)
                        }
                        /// @src 2:6235:6881  "assembly (\"memory-safe\") {..."
                        let var_transcript_mpos_1 := mload(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 64)
                        /// @src 2:6235:6881  "assembly (\"memory-safe\") {..."
                        mstore(add(var_transcript_mpos_1, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 96), /** @src 2:6235:6881  "assembly (\"memory-safe\") {..." */ shl(240, value7))
                        calldatacopy(add(var_transcript_mpos_1, 98), value6, value7)
                        calldatacopy(add(add(var_transcript_mpos_1, value7), 98), value2, value3_1)
                        let _1 := add(value7, value3_1)
                        mstore(var_transcript_mpos_1, add(66, _1))
                        mstore(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 64, /** @src 2:6235:6881  "assembly (\"memory-safe\") {..." */ add(add(var_transcript_mpos_1, _1), 98))
                        /// @src 2:6963:7073  "assembly (\"memory-safe\") {..."
                        mstore(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0, /** @src 2:6963:7073  "assembly (\"memory-safe\") {..." */ iszero(iszero(/** @ast-id 433 */ /** @ast-id 433 */ fun_verifyTranscript65(/** @src 2:6907:6953  "_verifyTranscript65(pk, transcript, signature)" */ var_transcript_mpos_1, value4_1))))
                        /// @src 2:6963:7073  "assembly (\"memory-safe\") {..."
                        return(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0, 32)
                    }
                    case 0x218ebfa3 {
                        if callvalue() { revert(0, 0) }
                        if slt(add(calldatasize(), 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc), 32) { revert(0, 0) }
                        let offset_6 := calldataload(4)
                        if gt(offset_6, 0xffffffffffffffff) { revert(0, 0) }
                        let value0_2, value1_2 := abi_decode_bytes_calldata(add(4, offset_6), calldatasize())
                        /// @src 2:5182:5196  "BadKeyLength()"
                        mstore(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0, /** @src 2:5182:5196  "BadKeyLength()" */ 0x75c73d00000000000000000000000000000000000000000000000000000000)
                        revert(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0, 4)
                    }
                    case 0xac7e2e2d {
                        if callvalue() { revert(0, 0) }
                        if slt(add(calldatasize(), 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc), 0) { revert(0, 0) }
                        let memPos := mload(64)
                        mstore(memPos, and(/** @src 2:3253:3289  "address public immutable f1600Helper" */ loadimmutable("84"), /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0xffffffffffffffffffffffffffffffffffffffff))
                        return(memPos, 32)
                    }
                }
                revert(0, 0)
            }
            function abi_decode_bytes_calldata(offset, end) -> arrayPos, length
            {
                if iszero(slt(add(offset, 0x1f), end)) { revert(0, 0) }
                length := calldataload(offset)
                if gt(length, 0xffffffffffffffff) { revert(0, 0) }
                arrayPos := add(offset, 0x20)
                if gt(add(add(offset, length), 0x20), end) { revert(0, 0) }
            }
            /// @ast-id 344 @src 2:8598:8780  "function _validate(bytes calldata pk) private view {..."
            function fun_validate(var_pk_offset, var_pk_length)
            {
                /// @src 2:8663:8683  "f1600Helper.codehash"
                let expr := extcodehash(/** @src 2:8663:8674  "f1600Helper" */ loadimmutable("84"))
                /// @src 2:8659:8721  "if (f1600Helper.codehash != selectedHash65) revert BadHelper()"
                if /** @src 2:8663:8701  "f1600Helper.codehash != selectedHash65" */ iszero(eq(expr, /** @src 2:8687:8701  "selectedHash65" */ loadimmutable("81")))
                /// @src 2:8659:8721  "if (f1600Helper.codehash != selectedHash65) revert BadHelper()"
                {
                    /// @src 2:8710:8721  "BadHelper()"
                    mstore(0, 0x49b2b89a00000000000000000000000000000000000000000000000000000000)
                    revert(0, 4)
                }
                /// @src 2:8731:8773  "if (pk.length != 0) revert BadPubKeyBlob()"
                if /** @src 2:8735:8749  "pk.length != 0" */ iszero(iszero(var_pk_length))
                /// @src 2:8731:8773  "if (pk.length != 0) revert BadPubKeyBlob()"
                {
                    /// @src 2:8758:8773  "BadPubKeyBlob()"
                    mstore(/** @src 2:8748:8749  "0" */ 0x00, /** @src 2:8758:8773  "BadPubKeyBlob()" */ 0x222dc00300000000000000000000000000000000000000000000000000000000)
                    revert(/** @src 2:8748:8749  "0" */ 0x00, /** @src 2:8758:8773  "BadPubKeyBlob()" */ 4)
                }
            }
            /// @src 2:9528:13038  "assembly (\"memory-safe\") {..."
            function usr$verifyMarker(usr$status)
            {
                if eq(usr$status, 32)
                {
                    returndatacopy(0, 0, 32)
                    if eq(mload(0), 1) { leave }
                }
                mstore(0, 0x914d75c0)
                revert(28, 4)
            }
            function usr$decode(usr$first, usr$maskPtr, usr$src, usr$kernel) -> usr$ptr
            {
                calldatacopy(usr$maskPtr, add(usr$src, 3216), 93)
                mstore(usr$maskPtr, 0xface650100000000000000000000000000000000000000000000000000000000)
                let usr$success := staticcall(gas(), usr$kernel, usr$maskPtr, 93, usr$maskPtr, 192)
                let usr$status := mul(usr$success, returndatasize())
                if xor(usr$status, 192)
                {
                    usr$verifyMarker(usr$status)
                    leave
                }
                let _1 := add(usr$first, 10272)
                calldatacopy(_1, usr$src, 3248)
                mstore(add(usr$first, 10288), 0xface6501)
                let usr$success_1 := staticcall(gas(), usr$kernel, add(usr$first, 10316), 644, usr$first, 2048)
                let usr$status_1 := mul(usr$success_1, returndatasize())
                if xor(usr$status_1, 2048)
                {
                    usr$verifyMarker(usr$status_1)
                    leave
                }
                mstore(add(usr$first, 10928), 0xface6501)
                let usr$success_2 := staticcall(gas(), usr$kernel, add(usr$first, 10956), 644, add(usr$first, 2048), 2048)
                let usr$status_2 := mul(usr$success_2, returndatasize())
                if xor(usr$status_2, 2048)
                {
                    usr$verifyMarker(usr$status_2)
                    leave
                }
                mstore(add(usr$first, 11568), 0xface6501)
                let usr$success_3 := staticcall(gas(), usr$kernel, add(usr$first, 11596), 644, add(usr$first, 4096), 2048)
                let usr$status_3 := mul(usr$success_3, returndatasize())
                if xor(usr$status_3, 2048)
                {
                    usr$verifyMarker(usr$status_3)
                    leave
                }
                mstore(add(usr$first, 12208), 0xface6501)
                let usr$success_4 := staticcall(gas(), usr$kernel, add(usr$first, 12236), 644, add(usr$first, 6144), 2048)
                let usr$status_4 := mul(usr$success_4, returndatasize())
                if xor(usr$status_4, 2048)
                {
                    usr$verifyMarker(usr$status_4)
                    leave
                }
                mstore(add(usr$first, 12848), 0xface6501)
                let usr$success_5 := staticcall(gas(), usr$kernel, add(usr$first, 12876), 644, add(usr$first, 8192), 2048)
                let usr$status_5 := mul(usr$success_5, returndatasize())
                if xor(usr$status_5, 2048)
                {
                    usr$verifyMarker(usr$status_5)
                    leave
                }
                mstore(64, add(usr$first, 18736))
                calldatacopy(_1, usr$src, 48)
                let _2 := add(usr$first, 10240)
                mstore(_2, 48)
                usr$ptr := _2
            }
            /// @ast-id 433 @src 2:8855:15493  "function _verifyTranscript65(bytes calldata pk, bytes memory transcript, bytes calldata signature)..."
            function fun_verifyTranscript65(var_transcript_mpos, var_signature_offset) -> var
            {
                /// @src 2:9000:9004  "bool"
                var := /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0
                /// @src 2:9441:9448  "bool ok"
                let var_ok := /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0
                /// @src 2:9475:9486  "f1600Helper"
                let _1 := loadimmutable("84")
                /// @src 2:9509:9518  "forward65"
                let _2 := loadimmutable("88")
                /// @src 2:9528:13038  "assembly (\"memory-safe\") {..."
                let var_preimage := mload(0x40)
                let var_zs := add(var_preimage, 832)
                let var_z := add(var_preimage, 640)
                let var_slot := usr$decode(var_zs, var_z, var_signature_offset, _2)
                /// @src 2:13047:13074  "if (slot == 0) return false"
                if /** @src 2:13051:13060  "slot == 0" */ iszero(var_slot)
                /// @src 2:13047:13074  "if (slot == 0) return false"
                {
                    /// @src 2:13062:13074  "return false"
                    var := /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0
                    /// @src 2:13062:13074  "return false"
                    leave
                }
                /// @src 2:13099:13144  "_prepareChallenge65K(slot, challenge, helper)"
                let var_size := /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0
                /// @src 2:15759:15769  "size = 128"
                var_size := /** @src 2:15766:15769  "128" */ 0x80
                /// @src 2:15788:15799  "bool refill"
                let var_refill := /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0
                /// @src 2:15788:15799  "bool refill"
                var_refill := /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0
                /// @src 2:16018:20344  "assembly (\"memory-safe\") {..."
                let usr$p := add(var_slot, 1848)
                let var_ok_1 := staticcall(gas(), _1, add(var_slot, 32), 48, usr$p, 136)
                let var_ok_2 := and(var_ok_1, eq(returndatasize(), 136))
                if var_ok_2
                {
                    calldatacopy(add(var_slot, 1984), calldatasize(), /** @src 2:9528:13038  "assembly (\"memory-safe\") {..." */ 0x40)
                    /// @src 2:16018:20344  "assembly (\"memory-safe\") {..."
                    let usr$signWord := mload(usr$p)
                    let usr$samples, usr$next := usr$filterDraws(add(var_slot, 1856))
                    mstore(add(var_slot, 2048), add(xor(usr$samples, 0x0303030303030303030303030303030303030303030303030000000000000000), 0x0404040404040404040404040404040404040404040404040000000000000000))
                    mstore(add(var_slot, 2080), and(or(or(mul(byte(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0, /** @src 2:16018:20344  "assembly (\"memory-safe\") {..." */ usr$signWord), 0x0804020100804020100000000000000000000000000000000000000000000000), mul(byte(1, usr$signWord), 0x080402010080402010000000000000000000000000000000)), mul(byte(2, usr$signWord), 0x08040201008040201000000000000000)), 0x0808080808080808080808080808080808080808080808080000000000000000))
                    let usr$samples_1, usr$next_1 := usr$filterDraws_3739(add(usr$next, 24))
                    mstore(add(var_slot, 2112), add(xor(usr$samples_1, 0x0303030303030303030303030303030303030303030303030300000000000000), 0x0404040404040404040404040404040404040404040000000000000000000000))
                    mstore(add(var_slot, 2144), or(and(or(or(mul(byte(3, usr$signWord), 0x0804020100804020100000000000000000000000000000000000000000000000), mul(byte(4, usr$signWord), 0x080402010080402010000000000000000000000000000000)), mul(byte(5, usr$signWord), 0x08040201008040201000000000000000)), 0x0808080808080808080808080808080808080808080808080000000000000000), and(shr(141, usr$signWord), 0x0800000000000000)))
                    var_refill := gt(usr$next_1, add(var_slot, 1959))
                }
                /// @src 2:20401:20520  "assembly (\"memory-safe\") {..."
                if iszero(var_ok_2)
                {
                    mstore(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0, 0x914d75c0)
                    /// @src 2:20401:20520  "assembly (\"memory-safe\") {..."
                    revert(28, 4)
                }
                /// @src 2:20525:20756  "if (refill) {..."
                if var_refill
                {
                    /// @src 2:20547:20558  "size = 2048"
                    var_size := /** @src 2:20554:20558  "2048" */ 0x0800
                    /// @src 2:20599:20700  "assembly (\"memory-safe\") {..."
                    let var_cNtt_mpos := add(var_slot, 2016)
                    mstore(var_cNtt_mpos, /** @src 2:9528:13038  "assembly (\"memory-safe\") {..." */ 0x40)
                    /// @src 2:20709:20749  "_refillBall(challenge, 49, helper, cNtt)"
                    fun_refillBall(var_slot, _1, var_cNtt_mpos)
                }
                /// @src 2:13155:13472  "assembly (\"memory-safe\") {..."
                let _3 := add(var_slot, 2016)
                mstore(_3, 0xface650100000000000000000000000000000000000000000000000000000000)
                let var_ok_3 := staticcall(gas(), _2, _3, add(var_size, /** @src 2:16018:20344  "assembly (\"memory-safe\") {..." */ 32), /** @src 2:13155:13472  "assembly (\"memory-safe\") {..." */ var_slot, 2048)
                if iszero(and(var_ok_3, eq(returndatasize(), 2048)))
                {
                    mstore(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0, 0x914d75c0)
                    /// @src 2:13155:13472  "assembly (\"memory-safe\") {..."
                    revert(28, 4)
                }
                /// @src 2:13726:13985  "assembly (\"memory-safe\") {..."
                let _4 := add(/** @src 2:9528:13038  "assembly (\"memory-safe\") {..." */ var_preimage, /** @src 2:13726:13985  "assembly (\"memory-safe\") {..." */ 4960)
                var_ok := staticcall(gas(), /** @src 2:13706:13716  "terminal65" */ loadimmutable("35"), /** @src 2:13726:13985  "assembly (\"memory-safe\") {..." */ var_zs, 12288, _4, 11272)
                if iszero(and(var_ok, eq(returndatasize(), 11272)))
                {
                    mstore(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0, 0x914d75c0)
                    /// @src 2:13726:13985  "assembly (\"memory-safe\") {..."
                    revert(28, 4)
                }
                /// @src 2:13994:14061  "assembly (\"memory-safe\") { mcopy(add(zs,15400),add(zs,4128),3080) }"
                mcopy(add(/** @src 2:9528:13038  "assembly (\"memory-safe\") {..." */ var_preimage, /** @src 2:13994:14061  "assembly (\"memory-safe\") { mcopy(add(zs,15400),add(zs,4128),3080) }" */ 16232), _4, 3080)
                /// @src 2:14084:14092  "matrix65"
                let _5 := loadimmutable("86")
                /// @src 2:21486:25755  "assembly (\"memory-safe\") {..."
                let usr$root := sload(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0)
                /// @src 2:21486:25755  "assembly (\"memory-safe\") {..."
                let usr$table := add(/** @src 2:9528:13038  "assembly (\"memory-safe\") {..." */ var_preimage, /** @src 2:21486:25755  "assembly (\"memory-safe\") {..." */ 19344)
                extcodecopy(usr$root, usr$table, 18269, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 224)
                /// @src 2:21486:25755  "assembly (\"memory-safe\") {..."
                let _6 := mload(var_z)
                let _7 := add(/** @src 2:9528:13038  "assembly (\"memory-safe\") {..." */ var_preimage, /** @src 2:21486:25755  "assembly (\"memory-safe\") {..." */ 2904)
                mstore(_7, _6)
                let usr$success := staticcall(gas(), usr$root, var_zs, 18480, var_zs, 2072)
                let _8 := and(usr$success, eq(returndatasize(), 2072))
                mstore(var_zs, or(0xface650200000000000000000000000000000000000000000000000000000000, and(mload(var_zs), 0xffffffffffffffff)))
                let usr$success_1 := staticcall(gas(), _5, var_zs, 2104, add(var_preimage, /** @src 2:9528:13038  "assembly (\"memory-safe\") {..." */ 0x40), /** @src 2:15766:15769  "128" */ 0x80)
                /// @src 2:21486:25755  "assembly (\"memory-safe\") {..."
                let _9 := and(_8, and(usr$success_1, eq(returndatasize(), /** @src 2:15766:15769  "128" */ 0x80)))
                /// @src 2:21486:25755  "assembly (\"memory-safe\") {..."
                let usr$row := mload(usr$table)
                mstore(_7, mload(add(/** @src 2:9528:13038  "assembly (\"memory-safe\") {..." */ var_preimage, /** @src 2:21486:25755  "assembly (\"memory-safe\") {..." */ 672)))
                let usr$success_2 := staticcall(gas(), usr$row, var_zs, 18480, var_zs, 2072)
                let _10 := and(_9, and(usr$success_2, eq(returndatasize(), 2072)))
                mstore(var_zs, or(0xface650200000000000000000000000000000000000000000000000000000000, and(mload(var_zs), 0xffffffffffffffff)))
                let usr$success_3 := staticcall(gas(), _5, var_zs, 2104, add(var_preimage, 192), /** @src 2:15766:15769  "128" */ 0x80)
                /// @src 2:21486:25755  "assembly (\"memory-safe\") {..."
                let var_ok_4 := and(and(_10, and(usr$success_3, eq(returndatasize(), /** @src 2:15766:15769  "128" */ 0x80))), /** @src 2:21476:21480  "true" */ 0x01)
                /// @src 2:21486:25755  "assembly (\"memory-safe\") {..."
                let usr$row_1 := mload(add(/** @src 2:9528:13038  "assembly (\"memory-safe\") {..." */ var_preimage, /** @src 2:21486:25755  "assembly (\"memory-safe\") {..." */ 19376))
                let _11 := add(/** @src 2:9528:13038  "assembly (\"memory-safe\") {..." */ var_preimage, /** @src 2:21486:25755  "assembly (\"memory-safe\") {..." */ 704)
                mstore(_7, mload(_11))
                let usr$success_4 := staticcall(gas(), usr$row_1, var_zs, 18480, var_zs, 2072)
                let var_ok_5 := and(var_ok_4, and(usr$success_4, eq(returndatasize(), 2072)))
                mstore(var_zs, or(0xface650200000000000000000000000000000000000000000000000000000000, and(mload(var_zs), 0xffffffffffffffff)))
                let usr$success_5 := staticcall(gas(), _5, var_zs, 2104, add(var_preimage, 320), /** @src 2:15766:15769  "128" */ 0x80)
                /// @src 2:21486:25755  "assembly (\"memory-safe\") {..."
                let var_ok_6 := and(var_ok_5, and(usr$success_5, eq(returndatasize(), /** @src 2:15766:15769  "128" */ 0x80)))
                /// @src 2:21486:25755  "assembly (\"memory-safe\") {..."
                let usr$row_2 := mload(add(/** @src 2:9528:13038  "assembly (\"memory-safe\") {..." */ var_preimage, /** @src 2:21486:25755  "assembly (\"memory-safe\") {..." */ 19408))
                mstore(_7, mload(add(/** @src 2:9528:13038  "assembly (\"memory-safe\") {..." */ var_preimage, /** @src 2:21486:25755  "assembly (\"memory-safe\") {..." */ 736)))
                let usr$success_6 := staticcall(gas(), usr$row_2, var_zs, 18480, var_zs, 2072)
                let var_ok_7 := and(var_ok_6, and(usr$success_6, eq(returndatasize(), 2072)))
                mstore(var_zs, or(0xface650200000000000000000000000000000000000000000000000000000000, and(mload(var_zs), 0xffffffffffffffff)))
                let usr$success_7 := staticcall(gas(), _5, var_zs, 2104, add(var_preimage, 448), /** @src 2:15766:15769  "128" */ 0x80)
                /// @src 2:21486:25755  "assembly (\"memory-safe\") {..."
                let var_ok_8 := and(var_ok_7, and(usr$success_7, eq(returndatasize(), /** @src 2:15766:15769  "128" */ 0x80)))
                /// @src 2:21486:25755  "assembly (\"memory-safe\") {..."
                let usr$row_3 := mload(add(/** @src 2:9528:13038  "assembly (\"memory-safe\") {..." */ var_preimage, /** @src 2:21486:25755  "assembly (\"memory-safe\") {..." */ 19440))
                mstore(_7, mload(add(/** @src 2:9528:13038  "assembly (\"memory-safe\") {..." */ var_preimage, /** @src 2:21486:25755  "assembly (\"memory-safe\") {..." */ 768)))
                let usr$success_8 := staticcall(gas(), usr$row_3, var_zs, 18480, var_zs, 2072)
                let var_ok_9 := and(var_ok_8, and(usr$success_8, eq(returndatasize(), 2072)))
                mstore(var_zs, or(0xface650200000000000000000000000000000000000000000000000000000000, and(mload(var_zs), 0xffffffffffffffff)))
                let usr$success_9 := staticcall(gas(), _5, var_zs, 2104, add(var_preimage, 576), /** @src 2:15766:15769  "128" */ 0x80)
                /// @src 2:21486:25755  "assembly (\"memory-safe\") {..."
                let var_ok_10 := and(var_ok_9, and(usr$success_9, eq(returndatasize(), /** @src 2:15766:15769  "128" */ 0x80)))
                /// @src 2:21486:25755  "assembly (\"memory-safe\") {..."
                let usr$row_4 := mload(add(/** @src 2:9528:13038  "assembly (\"memory-safe\") {..." */ var_preimage, /** @src 2:21486:25755  "assembly (\"memory-safe\") {..." */ 19472))
                mstore(_7, mload(add(/** @src 2:9528:13038  "assembly (\"memory-safe\") {..." */ var_preimage, /** @src 2:21486:25755  "assembly (\"memory-safe\") {..." */ 800)))
                let usr$success_10 := staticcall(gas(), usr$row_4, var_zs, 18480, var_zs, 2072)
                let var_ok_11 := and(var_ok_10, and(usr$success_10, eq(returndatasize(), 2072)))
                mstore(var_zs, or(0xface650200000000000000000000000000000000000000000000000000000000, and(mload(var_zs), 0xffffffffffffffff)))
                let usr$success_11 := staticcall(gas(), _5, var_zs, 2104, _11, /** @src 2:15766:15769  "128" */ 0x80)
                /// @src 2:25760:25794  "if (!ok) revert HelperCallFailed()"
                if /** @src 2:25764:25767  "!ok" */ iszero(/** @src 2:21486:25755  "assembly (\"memory-safe\") {..." */ and(var_ok_11, and(usr$success_11, eq(returndatasize(), /** @src 2:15766:15769  "128" */ 0x80))))
                /// @src 2:25760:25794  "if (!ok) revert HelperCallFailed()"
                {
                    /// @src 2:25776:25794  "HelperCallFailed()"
                    mstore(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0, /** @src 2:20369:20394  "HelperCallFailed.selector" */ 0x914d75c000000000000000000000000000000000000000000000000000000000)
                    /// @src 2:25776:25794  "HelperCallFailed()"
                    revert(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0, /** @src 2:21486:25755  "assembly (\"memory-safe\") {..." */ 4)
                }
                /// @src 2:14113:14208  "assembly (\"memory-safe\") {..."
                let _12 := add(var_transcript_mpos, /** @src 2:16018:20344  "assembly (\"memory-safe\") {..." */ 32)
                /// @src 2:14113:14208  "assembly (\"memory-safe\") {..."
                mcopy(_12, add(/** @src 2:9528:13038  "assembly (\"memory-safe\") {..." */ var_preimage, /** @src 2:14113:14208  "assembly (\"memory-safe\") {..." */ 19504), /** @src 2:9528:13038  "assembly (\"memory-safe\") {..." */ 0x40)
                /// @src 2:14367:14384  "transcript.length"
                let expr := /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ mload(/** @src 2:14367:14384  "transcript.length" */ var_transcript_mpos)
                /// @src 2:14363:14874  "if (transcript.length == 800) {..."
                switch /** @src 2:14367:14391  "transcript.length == 800" */ eq(expr, /** @src 2:21486:25755  "assembly (\"memory-safe\") {..." */ 800)
                case /** @src 2:14363:14874  "if (transcript.length == 800) {..." */ 0 {
                    /// @src 2:14564:14864  "assembly (\"memory-safe\") {..."
                    var_ok := staticcall(gas(), _1, _12, expr, var_preimage, /** @src 2:9528:13038  "assembly (\"memory-safe\") {..." */ 0x40)
                    /// @src 2:14564:14864  "assembly (\"memory-safe\") {..."
                    if iszero(and(var_ok, eq(returndatasize(), /** @src 2:16018:20344  "assembly (\"memory-safe\") {..." */ 136)))
                    /// @src 2:14564:14864  "assembly (\"memory-safe\") {..."
                    {
                        mstore(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0, 0x914d75c0)
                        /// @src 2:14564:14864  "assembly (\"memory-safe\") {..."
                        revert(28, 4)
                    }
                }
                default /// @src 2:14363:14874  "if (transcript.length == 800) {..."
                {
                    /// @src 6:3959:3980  "uint256[25] memory st"
                    let zero_array_uint256_memory_ptr_mpos := /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ allocate_and_zero_memory_array_array_uint256()
                    /// @src 6:4012:4018  "helper"
                    fun_absorbCompact(zero_array_uint256_memory_ptr_mpos, var_transcript_mpos, _1)
                    /// @ast-id 2359 @src 6:4199:4822  "function _squeezePrefixCompact(uint256[25] memory st, uint256 outPtr, uint256 off) pure {..."
                    let /// @ast-id 2359
                    var_off := /** @src 2:16018:20344  "assembly (\"memory-safe\") {..." */ 32
                    /// @src 6:4313:4814  "for (;; off = (off - 1) & ~uint256(31)) {..."
                    for { }
                    /** @src 2:21476:21480  "true" */ 0x01
                    /// @src 6:4313:4814  "for (;; off = (off - 1) & ~uint256(31)) {..."
                    {
                        /// @src 6:4321:4351  "off = (off - 1) & ~uint256(31)"
                        var_off := /** @src 6:4327:4351  "(off - 1) & ~uint256(31)" */ and(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ add(/** @src 6:4328:4335  "off - 1" */ var_off, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ not(0)), /** @src 6:4339:4351  "~uint256(31)" */ 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0)
                    }
                    /// @src 6:4321:4351  "off = (off - 1) & ~uint256(31)"
                    {
                        /// @src 6:4390:4662  "assembly (\"memory-safe\") {..."
                        let usr$s := add(zero_array_uint256_memory_ptr_mpos, shl(2, var_off))
                        /// @src 6:4715:4771  "assembly (\"memory-safe\") { mstore(add(outPtr, off), w) }"
                        mstore(add(var_preimage, var_off), /** @src 6:4679:4701  "_reverseFourCompact(w)" */ fun_reverseFourCompact(/** @src 6:4390:4662  "assembly (\"memory-safe\") {..." */ or(or(shl(/** @src 2:21486:25755  "assembly (\"memory-safe\") {..." */ 192, /** @src 6:4390:4662  "assembly (\"memory-safe\") {..." */ mload(usr$s)), shl(/** @src 2:15766:15769  "128" */ 0x80, /** @src 6:4390:4662  "assembly (\"memory-safe\") {..." */ mload(add(usr$s, /** @src 2:16018:20344  "assembly (\"memory-safe\") {..." */ 32)))), /** @src 6:4390:4662  "assembly (\"memory-safe\") {..." */ or(shl(/** @src 2:9528:13038  "assembly (\"memory-safe\") {..." */ 0x40, /** @src 6:4390:4662  "assembly (\"memory-safe\") {..." */ mload(add(usr$s, /** @src 2:9528:13038  "assembly (\"memory-safe\") {..." */ 0x40))), /** @src 6:4390:4662  "assembly (\"memory-safe\") {..." */ mload(add(usr$s, 96))))))
                        /// @src 6:4784:4803  "if (off == 0) break"
                        if /** @src 6:4788:4796  "off == 0" */ iszero(var_off)
                        /// @src 6:4784:4803  "if (off == 0) break"
                        {
                            /// @src 6:4798:4803  "break"
                            break
                        }
                    }
                }
                /// @src 2:14907:15460  "assembly (\"memory-safe\") {..."
                let var_ok_12 := staticcall(gas(), _1, var_preimage, /** @src 2:9528:13038  "assembly (\"memory-safe\") {..." */ 832, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0, /** @src 2:16018:20344  "assembly (\"memory-safe\") {..." */ 48)
                /// @src 2:14907:15460  "assembly (\"memory-safe\") {..."
                if iszero(and(var_ok_12, eq(returndatasize(), /** @src 2:16018:20344  "assembly (\"memory-safe\") {..." */ 136)))
                /// @src 2:14907:15460  "assembly (\"memory-safe\") {..."
                {
                    mstore(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0, 0x914d75c0)
                    /// @src 2:14907:15460  "assembly (\"memory-safe\") {..."
                    revert(28, 4)
                }
                /// @src 2:15470:15486  "return matchHash"
                var := /** @src 2:14907:15460  "assembly (\"memory-safe\") {..." */ iszero(or(xor(mload(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0), /** @src 2:14907:15460  "assembly (\"memory-safe\") {..." */ calldataload(var_signature_offset)), xor(mload(16), calldataload(add(var_signature_offset, 16)))))
            }
            /// @src 2:16018:20344  "assembly (\"memory-safe\") {..."
            function usr$filterDraws(usr$start) -> usr$window, usr$cursor
            {
                usr$cursor := usr$start
                usr$window := mload(usr$start)
                for { } 1 { }
                {
                    let usr$rejected := and(0x8080808080808080808080808080808080808080808080808080808080808080, and(usr$window, sub(0xcfd0d1d2d3d4d5d6d7d8d9dadbdcdddedfe0e1e2e3e4e5e6ffffffffffffffff, usr$window)))
                    if iszero(usr$rejected) { leave }
                    mstore(usr$cursor, usr$window)
                    usr$cursor := add(1, usr$cursor)
                    usr$window := xor(usr$window, and(xor(usr$window, mload(usr$cursor)), xor(usr$rejected, add(usr$rejected, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ not(0)))))
                    /// @src 2:16018:20344  "assembly (\"memory-safe\") {..."
                    let usr$rejected_1 := and(0x8080808080808080808080808080808080808080808080808080808080808080, and(usr$window, sub(0xcfd0d1d2d3d4d5d6d7d8d9dadbdcdddedfe0e1e2e3e4e5e6ffffffffffffffff, usr$window)))
                    if iszero(usr$rejected_1) { leave }
                    mstore(usr$cursor, usr$window)
                    usr$cursor := add(1, usr$cursor)
                    usr$window := xor(usr$window, and(xor(usr$window, mload(usr$cursor)), xor(usr$rejected_1, add(usr$rejected_1, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ not(0)))))
                }
            }
            /// @src 2:16018:20344  "assembly (\"memory-safe\") {..."
            function usr$filterDraws_3739(usr$start) -> usr$window, usr$cursor
            {
                usr$cursor := usr$start
                usr$window := mload(usr$start)
                for { } 1 { }
                {
                    let usr$rejected := and(0x8080808080808080808080808080808080808080808080808080808080808080, and(usr$window, sub(0xe7e8e9eaebecedeeeff0f1f2f3f4f5f6f7f8f9fafbfcfdfeffffffffffffffff, usr$window)))
                    if iszero(usr$rejected) { leave }
                    mstore(usr$cursor, usr$window)
                    usr$cursor := add(1, usr$cursor)
                    usr$window := xor(usr$window, and(xor(usr$window, mload(usr$cursor)), xor(usr$rejected, add(usr$rejected, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ not(0)))))
                    /// @src 2:16018:20344  "assembly (\"memory-safe\") {..."
                    let usr$rejected_1 := and(0x8080808080808080808080808080808080808080808080808080808080808080, and(usr$window, sub(0xe7e8e9eaebecedeeeff0f1f2f3f4f5f6f7f8f9fafbfcfdfeffffffffffffffff, usr$window)))
                    if iszero(usr$rejected_1) { leave }
                    mstore(usr$cursor, usr$window)
                    usr$cursor := add(1, usr$cursor)
                    usr$window := xor(usr$window, and(xor(usr$window, mload(usr$cursor)), xor(usr$rejected_1, add(usr$rejected_1, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ not(0)))))
                }
            }
            function allocate_and_zero_memory_array_array_uint256() -> memPtr
            {
                let size := /** @src -1:-1:-1 */ 0
                /// @src 2:1109:15495  "contract DFX is ISigVerifier {..."
                if gt(25, 0xffffffffffffffff)
                {
                    mstore(/** @src -1:-1:-1 */ 0, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 35408467139433450592217433187231851964531694900788300625387963629091585785856)
                    mstore(4, 0x41)
                    revert(/** @src -1:-1:-1 */ 0, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0x24)
                }
                size := shl(5, 25)
                let memPtr_1 := mload(64)
                let newFreePtr := add(memPtr_1, and(add(size, 31), 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0))
                if or(gt(newFreePtr, 0xffffffffffffffff), lt(newFreePtr, memPtr_1))
                {
                    mstore(/** @src -1:-1:-1 */ 0, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 35408467139433450592217433187231851964531694900788300625387963629091585785856)
                    mstore(4, 0x41)
                    revert(/** @src -1:-1:-1 */ 0, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0x24)
                }
                mstore(64, newFreePtr)
                memPtr := memPtr_1
                let size_1 := /** @src -1:-1:-1 */ 0
                /// @src 2:1109:15495  "contract DFX is ISigVerifier {..."
                if gt(25, 0xffffffffffffffff)
                {
                    mstore(/** @src -1:-1:-1 */ 0, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 35408467139433450592217433187231851964531694900788300625387963629091585785856)
                    mstore(4, 0x41)
                    revert(/** @src -1:-1:-1 */ 0, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0x24)
                }
                size_1 := size
                calldatacopy(memPtr_1, calldatasize(), size)
            }
            /// @ast-id 2787 @src 6:16309:18167  "function _refillBall(bytes memory seed, uint256 weight, address helper, uint256[] memory poly) view {..."
            function fun_refillBall(var_seed_mpos, var_helper, var_poly_mpos)
            {
                /// @src 6:16419:16452  "weight > 64 || seed.length == 800"
                let expr := /** @src 6:16419:16430  "weight > 64" */ 0
                /// @src 6:16419:16452  "weight > 64 || seed.length == 800"
                expr := /** @src 6:16434:16452  "seed.length == 800" */ eq(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ mload(/** @src 6:16434:16445  "seed.length" */ var_seed_mpos), /** @src 6:16449:16452  "800" */ 0x0320)
                /// @src 6:16415:16479  "if (weight > 64 || seed.length == 800) revert BatchUnsupported()"
                if expr
                {
                    /// @src 6:16461:16479  "BatchUnsupported()"
                    mstore(/** @src 6:16419:16430  "weight > 64" */ 0, /** @src 6:16461:16479  "BatchUnsupported()" */ 0x73f346d400000000000000000000000000000000000000000000000000000000)
                    revert(/** @src 6:16419:16430  "weight > 64" */ 0, /** @src 6:16461:16479  "BatchUnsupported()" */ 4)
                }
                /// @src 6:16485:16506  "uint256[25] memory st"
                let zero_array_uint256_mpos := /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ allocate_and_zero_memory_array_array_uint256()
                /// @src 6:16537:16543  "helper"
                fun_absorbCompact(zero_array_uint256_mpos, var_seed_mpos, var_helper)
                /// @src 6:16550:16559  "uint256 i"
                let var_i := /** @src 6:16419:16430  "weight > 64" */ 0
                /// @src 6:16565:16578  "uint256 signs"
                let var_signs := /** @src 6:16419:16430  "weight > 64" */ 0
                /// @src 6:16584:16595  "uint256 pos"
                let var_pos := /** @src 6:16419:16430  "weight > 64" */ 0
                /// @src 6:16632:16977  "assembly (\"memory-safe\") {..."
                let var_rate := add(var_poly_mpos, 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff58)
                let var_ok := staticcall(gas(), var_helper, add(var_seed_mpos, 32), mload(var_seed_mpos), var_rate, 136)
                let var_ok_1 := and(var_ok, eq(returndatasize(), 136))
                calldatacopy(add(var_poly_mpos, 32), calldatasize(), 2048)
                var_i := 207
                let var_signs_1 := mload(add(var_poly_mpos, 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff40))
                var_pos := add(var_poly_mpos, 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff60)
                /// @src 6:17034:17153  "assembly (\"memory-safe\") {..."
                if iszero(var_ok_1)
                {
                    mstore(/** @src 6:16419:16430  "weight > 64" */ 0, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0x914d75c0)
                    /// @src 6:17034:17153  "assembly (\"memory-safe\") {..."
                    revert(28, 4)
                }
                /// @src 6:17158:17197  "signs = _reverseLaneCompact(signs) << 3"
                var_signs := /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ and(shl(/** @src 6:17196:17197  "3" */ 0x03, /** @src 6:1476:1498  "_reverseFourCompact(w)" */ fun_reverseFourCompact(var_signs_1)), /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0x07fffffffffffffff8)
                /// @src 6:17203:18165  "while (true) {..."
                for { }
                /** @src 6:16419:16452  "weight > 64 || seed.length == 800" */ 1
                /// @src 6:17203:18165  "while (true) {..."
                { }
                {
                    /// @src 6:17226:18035  "assembly (\"memory-safe\") {..."
                    let usr$endRate := add(/** @src 6:16632:16977  "assembly (\"memory-safe\") {..." */ var_poly_mpos, /** @src 6:17226:18035  "assembly (\"memory-safe\") {..." */ 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0)
                    mstore(/** @src 6:16419:16430  "weight > 64" */ 0, /** @src 6:17226:18035  "assembly (\"memory-safe\") {..." */ 0x0100000000007fe00000000000000000000000000000000000)
                    for { }
                    lt(var_pos, usr$endRate)
                    {
                        var_pos := add(var_pos, /** @src 6:16419:16452  "weight > 64 || seed.length == 800" */ 1)
                    }
                    /// @src 6:17226:18035  "assembly (\"memory-safe\") {..."
                    {
                        let usr$j := byte(/** @src 6:16419:16430  "weight > 64" */ 0, /** @src 6:17226:18035  "assembly (\"memory-safe\") {..." */ mload(var_pos))
                        if iszero(gt(usr$j, var_i))
                        {
                            let usr$pj := add(add(var_poly_mpos, shl(/** @src 6:17196:17197  "3" */ 0x03, /** @src 6:17226:18035  "assembly (\"memory-safe\") {..." */ xor(usr$j, /** @src 6:17196:17197  "3" */ 0x03))), /** @src 6:16632:16977  "assembly (\"memory-safe\") {..." */ 32)
                            /// @src 6:17226:18035  "assembly (\"memory-safe\") {..."
                            mcopy(add(add(var_poly_mpos, shl(/** @src 6:17196:17197  "3" */ 0x03, /** @src 6:17226:18035  "assembly (\"memory-safe\") {..." */ xor(var_i, /** @src 6:17196:17197  "3" */ 0x03))), /** @src 6:16632:16977  "assembly (\"memory-safe\") {..." */ 32), /** @src 6:17226:18035  "assembly (\"memory-safe\") {..." */ usr$pj, /** @src 6:16632:16977  "assembly (\"memory-safe\") {..." */ 8)
                            /// @src 6:17226:18035  "assembly (\"memory-safe\") {..."
                            mcopy(usr$pj, and(var_signs, /** @src 6:16632:16977  "assembly (\"memory-safe\") {..." */ 8), 8)
                            /// @src 6:17226:18035  "assembly (\"memory-safe\") {..."
                            var_signs := shr(/** @src 6:16419:16452  "weight > 64 || seed.length == 800" */ 1, /** @src 6:17226:18035  "assembly (\"memory-safe\") {..." */ var_signs)
                            var_i := add(var_i, /** @src 6:16419:16452  "weight > 64 || seed.length == 800" */ 1)
                            /// @src 6:17226:18035  "assembly (\"memory-safe\") {..."
                            if eq(var_i, /** @src 6:16632:16977  "assembly (\"memory-safe\") {..." */ 256)
                            /// @src 6:17226:18035  "assembly (\"memory-safe\") {..."
                            { var_pos := usr$endRate }
                        }
                    }
                    /// @src 6:18044:18065  "if (i == 256) return;"
                    if /** @src 6:18048:18056  "i == 256" */ eq(var_i, /** @src 6:16632:16977  "assembly (\"memory-safe\") {..." */ 256)
                    /// @src 6:18044:18065  "if (i == 256) return;"
                    {
                        /// @src 6:18058:18065  "return;"
                        leave
                    }
                    /// @src 6:18091:18097  "helper"
                    fun_f1600Fast170(zero_array_uint256_mpos, var_helper)
                    /// @ast-id 2359 @src 6:4199:4822  "function _squeezePrefixCompact(uint256[25] memory st, uint256 outPtr, uint256 off) pure {..."
                    let /// @ast-id 2359
                    var_off := /** @src 6:3661:3664  "104" */ 0x68
                    /// @src 6:4313:4814  "for (;; off = (off - 1) & ~uint256(31)) {..."
                    for { }
                    /** @src 6:16419:16452  "weight > 64 || seed.length == 800" */ 1
                    /// @src 6:4313:4814  "for (;; off = (off - 1) & ~uint256(31)) {..."
                    {
                        /// @src 6:4321:4351  "off = (off - 1) & ~uint256(31)"
                        var_off := /** @src 6:4327:4351  "(off - 1) & ~uint256(31)" */ and(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ add(/** @src 6:4328:4335  "off - 1" */ var_off, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ not(0)), /** @src 6:17226:18035  "assembly (\"memory-safe\") {..." */ 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0)
                    }
                    /// @src 6:4321:4351  "off = (off - 1) & ~uint256(31)"
                    {
                        /// @src 6:4390:4662  "assembly (\"memory-safe\") {..."
                        let usr$s := add(zero_array_uint256_mpos, shl(2, var_off))
                        /// @src 6:4715:4771  "assembly (\"memory-safe\") { mstore(add(outPtr, off), w) }"
                        mstore(add(add(/** @src 6:16632:16977  "assembly (\"memory-safe\") {..." */ var_poly_mpos, /** @src 6:4715:4771  "assembly (\"memory-safe\") { mstore(add(outPtr, off), w) }" */ var_off), /** @src 6:16632:16977  "assembly (\"memory-safe\") {..." */ 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff58), /** @src 6:4679:4701  "_reverseFourCompact(w)" */ fun_reverseFourCompact(/** @src 6:4390:4662  "assembly (\"memory-safe\") {..." */ or(or(shl(192, mload(usr$s)), shl(128, mload(add(usr$s, /** @src 6:16632:16977  "assembly (\"memory-safe\") {..." */ 32)))), /** @src 6:4390:4662  "assembly (\"memory-safe\") {..." */ or(shl(/** @src 6:16428:16430  "64" */ 0x40, /** @src 6:4390:4662  "assembly (\"memory-safe\") {..." */ mload(add(usr$s, /** @src 6:16428:16430  "64" */ 0x40))), /** @src 6:4390:4662  "assembly (\"memory-safe\") {..." */ mload(add(usr$s, 96))))))
                        /// @src 6:4784:4803  "if (off == 0) break"
                        if /** @src 6:4788:4796  "off == 0" */ iszero(var_off)
                        /// @src 6:4784:4803  "if (off == 0) break"
                        {
                            /// @src 6:4798:4803  "break"
                            break
                        }
                    }
                    /// @src 6:18148:18158  "pos = rate"
                    var_pos := var_rate
                }
            }
            /// @ast-id 2415 @src 6:4972:5948  "function _absorbCompact(uint256[25] memory st, bytes memory input, address helper) view {..."
            function fun_absorbCompact(var_st_mpos, var_input_mpos, var_helper)
            {
                /// @src 6:5214:5225  "uint256 ptr"
                let var_ptr := /** @src -1:-1:-1 */ 0
                /// @src 6:5231:5257  "uint256 len = input.length"
                let var_len := /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ mload(/** @src 6:5245:5257  "input.length" */ var_input_mpos)
                /// @src 6:5263:5325  "assembly (\"memory-safe\") {..."
                var_ptr := add(var_input_mpos, 32)
                /// @src 6:5350:5940  "while (true) {..."
                for { }
                /** @src 6:5357:5361  "true" */ 0x01
                /// @src 6:5350:5940  "while (true) {..."
                { }
                {
                    /// @src 6:5381:5390  "len < 136"
                    let expr := lt(var_len, /** @src 6:5387:5390  "136" */ 0x88)
                    /// @src 6:5377:5766  "if (len < 136) {..."
                    if expr
                    {
                        /// @src 6:5410:5752  "assembly (\"memory-safe\") {..."
                        let usr$dst := mload(0x40)
                        calldatacopy(usr$dst, calldatasize(), /** @src 6:5387:5390  "136" */ 0x88)
                        /// @src 6:5410:5752  "assembly (\"memory-safe\") {..."
                        mcopy(usr$dst, var_ptr, var_len)
                        mstore8(add(usr$dst, var_len), 0x1f)
                        let _1 := add(usr$dst, 104)
                        mstore(_1, xor(mload(_1), 0x80))
                        var_ptr := usr$dst
                    }
                    /// @src 6:5805:5808  "len"
                    fun_xorBlockCompact(var_st_mpos, var_ptr, var_len)
                    /// @src 6:5840:5846  "helper"
                    fun_f1600Fast170(var_st_mpos, var_helper)
                    /// @src 6:5861:5881  "if (len < 136) break"
                    if expr
                    {
                        /// @src 6:5876:5881  "break"
                        break
                    }
                    /// @src 6:5895:5905  "ptr += 136"
                    var_ptr := /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ add(/** @src 6:5895:5905  "ptr += 136" */ var_ptr, /** @src 6:5387:5390  "136" */ 0x88)
                    /// @src 6:5919:5929  "len -= 136"
                    var_len := /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ add(/** @src 6:5919:5929  "len -= 136" */ var_len, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff78)
                }
            }
            /// @ast-id 2832 @src 7:1684:2086  "function f1600Fast170(uint256[25] memory st, address helper) view {..."
            function fun_f1600Fast170(var_st_2813_mpos, var_helper)
            {
                /// @src 7:1769:1908  "assembly (\"memory-safe\") {..."
                let var_ok := staticcall(gas(), var_helper, var_st_2813_mpos, 800, var_st_2813_mpos, 800)
                /// @src 7:1965:2084  "assembly (\"memory-safe\") {..."
                if iszero(/** @src 7:1769:1908  "assembly (\"memory-safe\") {..." */ and(var_ok, eq(returndatasize(), 800)))
                /// @src 7:1965:2084  "assembly (\"memory-safe\") {..."
                {
                    mstore(/** @src -1:-1:-1 */ 0, /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0x914d75c0)
                    /// @src 7:1965:2084  "assembly (\"memory-safe\") {..."
                    revert(28, 4)
                }
            }
            /// @ast-id 2267 @src 6:2337:3419  "function _xorBlockCompact(uint256[25] memory st, uint256 ptr, uint256 remaining) pure {..."
            function fun_xorBlockCompact(var_st_2210_mpos, var_ptr, var_remaining)
            {
                /// @src 6:2469:2478  "uint256 k"
                let var_k := /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0
                /// @src 6:2469:2478  "uint256 k"
                var_k := /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0
                /// @src 6:2464:3306  "for (uint256 k;; k += 32) {..."
                for { }
                /** @src 6:2469:2478  "uint256 k" */ 1
                {
                    /// @src 6:2481:2488  "k += 32"
                    var_k := /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ add(/** @src 6:2481:2488  "k += 32" */ var_k, /** @src 6:2486:2488  "32" */ 0x20)
                }
                /// @src 6:2481:2488  "k += 32"
                {
                    /// @src 6:2573:2595  "_reverseFourCompact(w)"
                    let expr := fun_reverseFourCompact(/** @src 6:2504:2556  "assembly (\"memory-safe\") { w := mload(add(ptr, k)) }" */ mload(add(var_ptr, var_k)))
                    /// @src 6:2609:2994  "assembly (\"memory-safe\") {..."
                    let usr$p := add(var_st_2210_mpos, shl(2, var_k))
                    mstore(usr$p, xor(mload(usr$p), shr(192, expr)))
                    let _1 := add(usr$p, /** @src 6:2486:2488  "32" */ 0x20)
                    /// @src 6:2609:2994  "assembly (\"memory-safe\") {..."
                    mstore(_1, xor(mload(_1), and(shr(128, expr), 18446744073709551615)))
                    let _2 := add(usr$p, 64)
                    mstore(_2, xor(mload(_2), and(shr(64, expr), 18446744073709551615)))
                    let _3 := add(usr$p, 96)
                    mstore(_3, xor(mload(_3), and(expr, 18446744073709551615)))
                    /// @src 6:3007:3025  "if (k == 96) break"
                    if /** @src 6:3011:3018  "k == 96" */ eq(var_k, /** @src 6:2609:2994  "assembly (\"memory-safe\") {..." */ 96)
                    /// @src 6:3007:3025  "if (k == 96) break"
                    {
                        /// @src 6:3020:3025  "break"
                        break
                    }
                    /// @src 6:3187:3296  "if (k + 32 > remaining) {..."
                    if /** @src 6:3191:3209  "k + 32 > remaining" */ gt(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ add(/** @src 6:3191:3197  "k + 32" */ var_k, /** @src 6:2486:2488  "32" */ 0x20), /** @src 6:3191:3209  "k + 32 > remaining" */ var_remaining)
                    /// @src 6:3187:3296  "if (k + 32 > remaining) {..."
                    {
                        /// @src 2:1109:15495  "contract DFX is ISigVerifier {..."
                        let addr := add(var_st_2210_mpos, 512)
                        mstore(addr, /** @src 6:3229:3257  "st[16] ^= 0x8000000000000000" */ xor(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ mload(addr), /** @src 6:3239:3257  "0x8000000000000000" */ 0x8000000000000000))
                        /// @src 6:3275:3282  "return;"
                        leave
                    }
                }
                /// @src 6:1469:1508  "return _reverseFourCompact(w) & _SC_M64"
                let var_v := /** @src 6:1476:1508  "_reverseFourCompact(w) & _SC_M64" */ and(/** @src 6:1476:1498  "_reverseFourCompact(w)" */ fun_reverseFourCompact(/** @src 6:3315:3369  "assembly (\"memory-safe\") { w := mload(add(ptr, 104)) }" */ mload(add(var_ptr, 104))), /** @src 6:2609:2994  "assembly (\"memory-safe\") {..." */ 18446744073709551615)
                /// @src 2:1109:15495  "contract DFX is ISigVerifier {..."
                let addr_1 := add(var_st_2210_mpos, 512)
                mstore(addr_1, /** @src 6:3378:3410  "st[16] ^= _reverseLaneCompact(w)" */ xor(/** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ mload(addr_1), /** @src 6:3378:3410  "st[16] ^= _reverseLaneCompact(w)" */ var_v))
            }
            /// @ast-id 2205 @src 6:1571:2259  "function _reverseFourCompact(uint256 w) pure returns (uint256 v) {..."
            function fun_reverseFourCompact(var_w) -> var_v
            {
                /// @src 6:1625:1634  "uint256 v"
                var_v := /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0
                /// @src 6:1642:1662  "if (w == 0) return 0"
                if /** @src 6:1646:1652  "w == 0" */ iszero(var_w)
                /// @src 6:1642:1662  "if (w == 0) return 0"
                {
                    /// @src 6:1654:1662  "return 0"
                    var_v := /** @src 2:1109:15495  "contract DFX is ISigVerifier {..." */ 0
                    /// @src 6:1654:1662  "return 0"
                    leave
                }
                /// @src 6:1668:2257  "assembly (\"memory-safe\") {..."
                let var_w_1 := xor(var_w, mul(and(xor(shr(8, var_w), var_w), 0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff), 0x101))
                let var_w_2 := xor(var_w_1, mul(and(xor(shr(16, var_w_1), var_w_1), 0xffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff), 0x10001))
                var_v := xor(var_w_2, mul(and(xor(shr(32, var_w_2), var_w_2), 0xffffffff00000000ffffffff00000000ffffffff00000000ffffffff), 0x100000001))
            }
        }
        data ".metadata" hex"a2646970667358221220a7d98089e141745984cf4ebb9b41ab229c1013eac6ebbd98c88dd5ce4f492af364736f6c634300081e0033"
    }
}
