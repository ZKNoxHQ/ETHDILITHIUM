object "DFQ44X2_413" {
    code {
        {
            /// @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..."
            mstore(64, memoryguard(0x0100))
            if callvalue() { revert(0, 0) }
            let programSize := datasize("DFQ44X2_413")
            let argSize := sub(codesize(), programSize)
            let memPtr := /** @src -1:-1:-1 */ 0
            /// @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..."
            memPtr := mload(64)
            let newFreePtr := add(memPtr, and(add(argSize, 31), not(31)))
            if or(gt(newFreePtr, sub(shl(64, 1), 1)), lt(newFreePtr, memPtr))
            {
                mstore(/** @src -1:-1:-1 */ 0, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ shl(224, 0x4e487b71))
                mstore(4, 0x41)
                revert(/** @src -1:-1:-1 */ 0, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0x24)
            }
            mstore(64, newFreePtr)
            codecopy(memPtr, programSize, argSize)
            if slt(sub(add(memPtr, argSize), memPtr), 32)
            {
                revert(/** @src -1:-1:-1 */ 0, 0)
            }
            /// @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..."
            let value := mload(memPtr)
            if iszero(eq(value, and(value, sub(shl(160, 1), 1))))
            {
                revert(/** @src -1:-1:-1 */ 0, 0)
            }
            /// @src 15:3121:3136  "helper.codehash"
            let expr := extcodehash(value)
            /// @src 15:3163:3229  "runtimeHash != F1600_CODEHASH && runtimeHash != ROTATED_CODEHASH44"
            let expr_1 := /** @src 15:3163:3192  "runtimeHash != F1600_CODEHASH" */ iszero(eq(expr, /** @src 15:1210:1276  "0xc81c32521076a8d972e911488f29316721043e88b33e02914caae8432b89c20b" */ 0xc81c32521076a8d972e911488f29316721043e88b33e02914caae8432b89c20b))
            /// @src 15:3163:3229  "runtimeHash != F1600_CODEHASH && runtimeHash != ROTATED_CODEHASH44"
            if expr_1
            {
                expr_1 := /** @src 15:3196:3229  "runtimeHash != ROTATED_CODEHASH44" */ iszero(eq(expr, /** @src 15:1329:1395  "0x06761ae3e9735f6f5975a80c0660d47b5c924fc0a92d922c2d23d0c8c048050b" */ 0x06761ae3e9735f6f5975a80c0660d47b5c924fc0a92d922c2d23d0c8c048050b))
            }
            /// @src 15:3163:3261  "runtimeHash != F1600_CODEHASH && runtimeHash != ROTATED_CODEHASH44 && runtimeHash != V8_CODEHASH44"
            let expr_2 := expr_1
            if expr_1
            {
                expr_2 := /** @src 15:3233:3261  "runtimeHash != V8_CODEHASH44" */ iszero(eq(expr, /** @src 15:1442:1508  "0x6ddf2ced9f45c4a38cc8f93e8a7c3c013e94a45b62c2c3896c7f269bb692b7dd" */ 0x6ddf2ced9f45c4a38cc8f93e8a7c3c013e94a45b62c2c3896c7f269bb692b7dd))
            }
            /// @src 15:3163:3309  "runtimeHash != F1600_CODEHASH && runtimeHash != ROTATED_CODEHASH44 && runtimeHash != V8_CODEHASH44..."
            let expr_3 := expr_2
            if expr_2
            {
                expr_3 := /** @src 15:3281:3309  "runtimeHash != V9_CODEHASH44" */ iszero(eq(expr, /** @src 15:1555:1621  "0xb1b189d5daa3c09b526ca35ff5d782eed073108138a0c6188a3ebb89f47b23f9" */ 0xb1b189d5daa3c09b526ca35ff5d782eed073108138a0c6188a3ebb89f47b23f9))
            }
            /// @src 15:3163:3342  "runtimeHash != F1600_CODEHASH && runtimeHash != ROTATED_CODEHASH44 && runtimeHash != V8_CODEHASH44..."
            let expr_4 := expr_3
            if expr_3
            {
                expr_4 := /** @src 15:3313:3342  "runtimeHash != V10_CODEHASH44" */ iszero(eq(expr, /** @src 15:1669:1735  "0x3e87716e13b86e854910646d73f45764704a412f184c5ed1c6156da2b0cf140e" */ 0x3e87716e13b86e854910646d73f45764704a412f184c5ed1c6156da2b0cf140e))
            }
            /// @src 15:3163:3375  "runtimeHash != F1600_CODEHASH && runtimeHash != ROTATED_CODEHASH44 && runtimeHash != V8_CODEHASH44..."
            let expr_5 := expr_4
            if expr_4
            {
                expr_5 := /** @src 15:3346:3375  "runtimeHash != V11_CODEHASH44" */ iszero(eq(expr, /** @src 15:1783:1849  "0x3887c9b449193b5816638742deb138713fa49577974539fbcc9277daf9bd7722" */ 0x3887c9b449193b5816638742deb138713fa49577974539fbcc9277daf9bd7722))
            }
            /// @src 15:3163:3424  "runtimeHash != F1600_CODEHASH && runtimeHash != ROTATED_CODEHASH44 && runtimeHash != V8_CODEHASH44..."
            let expr_6 := expr_5
            if expr_5
            {
                expr_6 := /** @src 15:3395:3424  "runtimeHash != V12_CODEHASH44" */ iszero(eq(expr, /** @src 15:1897:1963  "0x0ed45f823cd9a23087461dca35288173381ed0b62915045407264162a732ed72" */ 0x0ed45f823cd9a23087461dca35288173381ed0b62915045407264162a732ed72))
            }
            /// @src 15:3163:3457  "runtimeHash != F1600_CODEHASH && runtimeHash != ROTATED_CODEHASH44 && runtimeHash != V8_CODEHASH44..."
            let expr_7 := expr_6
            if expr_6
            {
                expr_7 := /** @src 15:3428:3457  "runtimeHash != V15_CODEHASH44" */ iszero(eq(expr, /** @src 15:2011:2077  "0x03440886b64c40b07f7984f9a69ffefaf038104d2007f2480f372b38a58d9e3c" */ 0x03440886b64c40b07f7984f9a69ffefaf038104d2007f2480f372b38a58d9e3c))
            }
            /// @src 15:3163:3490  "runtimeHash != F1600_CODEHASH && runtimeHash != ROTATED_CODEHASH44 && runtimeHash != V8_CODEHASH44..."
            let expr_8 := expr_7
            if expr_7
            {
                expr_8 := /** @src 15:3461:3490  "runtimeHash != V16_CODEHASH44" */ iszero(eq(expr, /** @src 15:2125:2191  "0x63eabb9d6c6b4fa3fc89423c512c0e856547e02b2837863e8dd81a6a84c88832" */ 0x63eabb9d6c6b4fa3fc89423c512c0e856547e02b2837863e8dd81a6a84c88832))
            }
            /// @src 15:3163:3539  "runtimeHash != F1600_CODEHASH && runtimeHash != ROTATED_CODEHASH44 && runtimeHash != V8_CODEHASH44..."
            let expr_9 := expr_8
            if expr_8
            {
                expr_9 := /** @src 15:3510:3539  "runtimeHash != V17_CODEHASH44" */ iszero(eq(expr, /** @src 15:2239:2305  "0x550a3625f89d1b760cdf66220ad55b3a6b2d575a4a6f7d8d547c30edf8baa977" */ 0x550a3625f89d1b760cdf66220ad55b3a6b2d575a4a6f7d8d547c30edf8baa977))
            }
            /// @src 15:3163:3572  "runtimeHash != F1600_CODEHASH && runtimeHash != ROTATED_CODEHASH44 && runtimeHash != V8_CODEHASH44..."
            let expr_10 := expr_9
            if expr_9
            {
                expr_10 := /** @src 15:3543:3572  "runtimeHash != V18_CODEHASH44" */ iszero(eq(expr, /** @src 15:2353:2419  "0x30fabad0f5439e268ef2af338d92c011f1f06d8ee57fd3de9e61e4f937b75d54" */ 0x30fabad0f5439e268ef2af338d92c011f1f06d8ee57fd3de9e61e4f937b75d54))
            }
            /// @src 15:3163:3605  "runtimeHash != F1600_CODEHASH && runtimeHash != ROTATED_CODEHASH44 && runtimeHash != V8_CODEHASH44..."
            let expr_11 := expr_10
            if expr_10
            {
                expr_11 := /** @src 15:3576:3605  "runtimeHash != V19_CODEHASH44" */ iszero(eq(expr, /** @src 15:2467:2533  "0xc69faed3ed8e270143efe806daf014dc27b24c5387db460c945a5af7511cb946" */ 0xc69faed3ed8e270143efe806daf014dc27b24c5387db460c945a5af7511cb946))
            }
            /// @src 15:3163:3654  "runtimeHash != F1600_CODEHASH && runtimeHash != ROTATED_CODEHASH44 && runtimeHash != V8_CODEHASH44..."
            let expr_12 := expr_11
            if expr_11
            {
                expr_12 := /** @src 15:3625:3654  "runtimeHash != V20_CODEHASH44" */ iszero(eq(expr, /** @src 15:2581:2647  "0xae0a741ae4e522baeb93134dfa0378854516e1b9e06f049761997f800becac11" */ 0xae0a741ae4e522baeb93134dfa0378854516e1b9e06f049761997f800becac11))
            }
            /// @src 15:3163:3739  "runtimeHash != F1600_CODEHASH && runtimeHash != ROTATED_CODEHASH44 && runtimeHash != V8_CODEHASH44..."
            let expr_13 := expr_12
            if expr_12
            {
                expr_13 := /** @src 15:3658:3739  "runtimeHash != 0x884bab6dfcac095c4da5dbe61200523fe64c215d97253910900f2b456452fe51" */ iszero(eq(expr, /** @src 15:3673:3739  "0x884bab6dfcac095c4da5dbe61200523fe64c215d97253910900f2b456452fe51" */ 0x884bab6dfcac095c4da5dbe61200523fe64c215d97253910900f2b456452fe51))
            }
            /// @src 15:3146:3793  "if (..."
            if expr_13
            {
                /// @src 15:3771:3782  "BadHelper()"
                mstore(/** @src -1:-1:-1 */ 0, /** @src 15:3771:3782  "BadHelper()" */ shl(225, 0x24d95c4d))
                revert(/** @src -1:-1:-1 */ 0, /** @src 15:3771:3782  "BadHelper()" */ 4)
            }
            /// @src 15:3802:3830  "selectedHash44 = runtimeHash"
            mstore(128, expr)
            /// @src 15:3840:3860  "f1600Helper = helper"
            mstore(160, value)
            /// @src 15:3917:3942  "forward44 = address(this)"
            mstore(224, /** @src 15:3937:3941  "this" */ address())
            /// @src 15:2581:2647  "0xae0a741ae4e522baeb93134dfa0378854516e1b9e06f049761997f800becac11"
            let memPtr_1 := /** @src -1:-1:-1 */ 0
            /// @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..."
            memPtr_1 := mload(64)
            let newFreePtr_1 := add(memPtr_1, /** @src 15:2581:2647  "0xae0a741ae4e522baeb93134dfa0378854516e1b9e06f049761997f800becac11" */ 4384)
            /// @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..."
            if or(gt(newFreePtr_1, sub(shl(64, 1), 1)), lt(newFreePtr_1, memPtr_1))
            {
                mstore(/** @src -1:-1:-1 */ 0, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ shl(224, 0x4e487b71))
                mstore(4, 0x41)
                revert(/** @src -1:-1:-1 */ 0, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0x24)
            }
            mstore(64, newFreePtr_1)
            /// @src 15:2581:2647  "0xae0a741ae4e522baeb93134dfa0378854516e1b9e06f049761997f800becac11"
            mstore(memPtr_1, 4326)
            let _1 := add(memPtr_1, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 32)
            /// @src 15:2581:2647  "0xae0a741ae4e522baeb93134dfa0378854516e1b9e06f049761997f800becac11"
            mstore(_1, add(shl(224, 0x7c7fe001), 31999))
            mstore(add(memPtr_1, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 64), /** @src 15:2581:2647  "0xae0a741ae4e522baeb93134dfa0378854516e1b9e06f049761997f800becac11" */ add(shl(241, 24577), 0x7d01ff80))
            mstore(add(memPtr_1, 96), add(shl(250, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 1), /** @src 15:2581:2647  "0xae0a741ae4e522baeb93134dfa0378854516e1b9e06f049761997f800becac11" */ 0x7d03ff0008))
            mstore(add(memPtr_1, /** @src 15:3802:3830  "selectedHash44 = runtimeHash" */ 128), /** @src 15:2581:2647  "0xae0a741ae4e522baeb93134dfa0378854516e1b9e06f049761997f800becac11" */ 0x00000000000000000000000000000000000000000000000000007b07fe001000)
            mstore(add(memPtr_1, /** @src 15:3840:3860  "f1600Helper = helper" */ 160), /** @src 15:2581:2647  "0xae0a741ae4e522baeb93134dfa0378854516e1b9e06f049761997f800becac11" */ 0x00000000000000000000000000000000000000000000007b0000000000000000)
            mstore(add(memPtr_1, 192), 0x0000000000000000000000000000000000000000612002356118023561100235)
            mstore(add(memPtr_1, /** @src 15:3917:3942  "forward44 = address(this)" */ 224), /** @src 15:2581:2647  "0xae0a741ae4e522baeb93134dfa0378854516e1b9e06f049761997f800becac11" */ shl(184, 0x61080235610000357b))
            mstore(add(memPtr_1, 256), 0x0000000000878282096100005288838209610008528984820961000e528a8582)
            mstore(add(memPtr_1, 288), shl(144, 0x09610014528b90860961001a527b))
            mstore(add(memPtr_1, 320), 0x0000000000000000000087828209610020528883820961002852898482096100)
            mstore(add(memPtr_1, 352), 0x2e528a858209610034528b90860961003a527b00000000000000000000000000)
            mstore(add(memPtr_1, 384), 0x0000000000000000000000000000008782820961004052888382096100485289)
            mstore(add(memPtr_1, 416), 0x84820961004e528a858209610054528b90860961005a52869086096100605286)
            mstore(add(memPtr_1, 448), 0x908509610068528690840961006e52869083096100745286910961007a526122)
            mstore(add(memPtr_1, 480), 0x006000f3001e0020000000200000002000000020000000200000000000000000)
            mstore(add(memPtr_1, 512), 0x0000000000000053008800000000000000880000000000000088000000000000)
            mstore(add(memPtr_1, 544), shl(163, 0x11000000000000000e6011))
            mstore(add(memPtr_1, 576), 0x0000000000000000000000980088000000000000008800000000000000880000)
            mstore(add(memPtr_1, 608), shl(131, 0x1100000000000000170011))
            mstore(add(memPtr_1, 640), 0x000000000000000000000000000000dd00880000000000000088000000000000)
            mstore(add(memPtr_1, 672), 0x0088000000000000008800000000000000fd0088000000000000008800000000)
            mstore(add(memPtr_1, 704), 0x0000008800000000000000880000000000000107000000000000000000000000)
            mstore(add(memPtr_1, 736), 0x00000000000000000000008800000000000088004e2e92001b2a000000611f00)
            mstore(add(memPtr_1, 768), 0x986e580693005d3a000000129f00fddb79e96c002c550000008a120021af4286)
            mstore(add(memPtr_1, 800), 0xef00cd6e000000001e00163376c4d300d1d500000014ef00207a6842030005f2)
            mstore(add(memPtr_1, 832), 0x000000155800d9577c6601004032000000515a00165d5263a8002d0d0000008b)
            mstore(add(memPtr_1, 864), 0x63005f4b47651600693d00000030580078a448064f00341300000089da006460)
            mstore(add(memPtr_1, 896), 0x13d02b00d0a8000000332d0035a579ca1f00203a0000007b6b00d2753fa1e000)
            mstore(add(memPtr_1, 928), 0xa8dd0000002c6e0005ba25260101379900000074c90007f959e3d9004ac30000)
            mstore(add(memPtr_1, 960), 0x008c1d00235415e99a0040c100000073ac003069132b7e002e2c000000589700)
            mstore(add(memPtr_1, 992), 0x1c6521f24500771f0000003e3800d191659f1c0022280000000c0301161b0ccb)
            mstore(add(memPtr_1, 1024), 0xa70017c2000000622900102c06a7fa00676b000000e429001cf15bc6d2000a20)
            mstore(add(memPtr_1, 1056), 0x0000004c53006ae54cc6a401b55300000005d2000da12c5daa0017cc00000113)
            mstore(add(memPtr_1, 1088), 0x4800666504d9500007660000000ed700ec592a535001d1510000005856002027)
            mstore(add(memPtr_1, 1120), 0x3c6e750006df000001180c000531591580001b1000000029db0039373570a700)
            mstore(add(memPtr_1, 1152), 0x67b00000000e3700879d7ef7ec00312900000021af00e366765b3c0203fb0000)
            mstore(add(memPtr_1, 1184), 0x002bf5000e8c4eed0c008cc600000019cd000ebc71c3c300acf7000000615900)
            mstore(add(memPtr_1, 1216), 0x029128ddc4000a980000005e2a0009571f866b0046f60000006488000e7901a6)
            mstore(add(memPtr_1, 1248), 0xb6004b530000004edc00bb145b754801513d000000f66d000905699ba2004a5e)
            mstore(add(memPtr_1, 1280), 0x000000c6c70014bf427992002237000000190d0151b20d52060020ca00000081)
            mstore(add(memPtr_1, 1312), 0x0400201f37fcb0005a730000001f390035262f164c001b410000013f57005b39)
            mstore(add(memPtr_1, 1344), 0x123aac00468b00000084940018ff2ec07b000bd300000051fa00ed402666d400)
            mstore(add(memPtr_1, 1376), 0x71640000001f6d009cda74b712004a9700000039420017783a2df8000fc50000)
            mstore(add(memPtr_1, 1408), 0x0084160061ba44cc2e00099d00000122ec0014fa35356a01cdc50000003a2d00)
            mstore(add(memPtr_1, 1440), 0x19454b1f290007f2000000ee39002999606303004ed000000048df003e6d2891)
            mstore(add(memPtr_1, 1472), 0xfe002413000000bdda00b54e29998c00052b0000008a210074d736610401489c)
            mstore(add(memPtr_1, 1504), 0x000000161300cd5d3c2e5f008216000000562e0003777edf51000ec700000024)
            mstore(add(memPtr_1, 1536), 0xc10005f16e5bf4001d8c00000039a7002e32071c97007a1800000017d7000314)
            mstore(add(memPtr_1, 1568), 0x1f3df10066970000000be400e51d3009f60063a3000000240e00901e0d5ce300)
            mstore(add(memPtr_1, 1600), 0x70ac000000f62100269727948a00c92a00000064630018c94323ff0140af0000)
            mstore(add(memPtr_1, 1632), 0x00934500126a41b59d003f65000000878c00371f5b24a1004bd9000000556a00)
            mstore(add(memPtr_1, 1664), 0x7abf0afd5e001bef0000006c0400485677f6c20033c40000008288006abd1c76)
            mstore(add(memPtr_1, 1696), 0xe600ddfe000000424e00068559493500358700000059990029f84267a6006f2b)
            mstore(add(memPtr_1, 1728), 0x000000061b022e09638ee200b97d00000028b20032767417fa00ffe500000024)
            mstore(add(memPtr_1, 1760), 0x8f01069c4569ac0021310000008a2400b8c877c9190012550000002c1c004a4c)
            mstore(add(memPtr_1, 1792), 0x4981fd000aec000000596300c5534c6ee800d66b0000000e38003abd55a9f900)
            mstore(add(memPtr_1, 1824), 0x32720000005778003a5522c7970039cd000001491f0064ae5fe93800103e0000)
            mstore(add(memPtr_1, 1856), 0x001b9b00948655370a0041ba0000002e1800100b40a5d600d169000000660a00)
            mstore(add(memPtr_1, 1888), 0x18fb201a4000568100000084a80093fc07588f0012a6000000a62b00226a79e1)
            mstore(add(memPtr_1, 1920), 0x0a00c9a5000000614b001b903442e400109d000000789300046977d06c001d04)
            mstore(add(memPtr_1, 1952), 0x0000008677004baf3c21b3003036000000325a00291535fc1000930f00000097)
            mstore(add(memPtr_1, 1984), 0x71001a476bcf1e0061e3000000eb0000010d39cfcc00b25b000000174e01110f)
            mstore(add(memPtr_1, 2016), 0x48b0ca005b6f0000007ac200153a39853c0110e800000021e300494f36938700)
            mstore(add(memPtr_1, 2048), 0x6c1700000093a10018921fffb400ac160000001bfb000bcd5a8a5b0098ea0000)
            mstore(add(memPtr_1, 2080), 0x00618f002db034f9730001a50000001e3300ba6740f2890055dc0000004b0300)
            mstore(add(memPtr_1, 2112), 0x47004e42d00023de0000004fd60059cb57307c001b3c000000e26b003ce25826)
            mstore(add(memPtr_1, 2144), 0x8400040d000000bea30047dc2eb2c600a8790000006757004f250a09ce0020a1)
            mstore(add(memPtr_1, 2176), 0x000000285301219c5cb317000ed3000001540f002be47313a20070e8000000e8)
            mstore(add(memPtr_1, 2208), 0xc700302c4f2f0d0082850000009b9c0006c1274f1000156200000069e0002623)
            mstore(add(memPtr_1, 2240), 0x2f0b8c001115000000566d00aa9223a151003e7500000114d100261d4690a800)
            mstore(add(memPtr_1, 2272), 0x2625000000edc400ba4a402f1b004ad4000000118a002a313693e90057a30000)
            mstore(add(memPtr_1, 2304), 0x0028670029565fe8ae002a460000001f1b00521e442870004414000000afc600)
            mstore(add(memPtr_1, 2336), 0x3bd5276eff0003b60000010e75005344771b74002406000000484900b679507c)
            mstore(add(memPtr_1, 2368), 0x5c0073f6000000198c0055e16faca5007b5a00000059470002d93b3b45006b26)
            mstore(add(memPtr_1, 2400), 0x000000154700e310748dba002ee80000007ba00075190d85880007f7000000c8)
            mstore(add(memPtr_1, 2432), 0x1c0026053a788d004a570000008c9e00a3e327382e00ca680000000107002f00)
            mstore(add(memPtr_1, 2464), 0x75d4a90039fd0000008d7400012c6958a9005bfd00000094000031664595c000)
            mstore(add(memPtr_1, 2496), 0x611900000009db018eb26edc58000670000000490201154f14c16f0052130000)
            mstore(add(memPtr_1, 2528), 0x001898003cb86c406b00bb470000003d2200390d1bb621000670000001154f00)
            mstore(add(memPtr_1, 2560), 0x490252588e0061190000018eb20009db5bfd8900bb47000000390d003d225ff2)
            mstore(add(memPtr_1, 2592), 0x930052130000003cb800189831007500ca680000002f0000010706722f004a57)
            mstore(add(memPtr_1, 2624), 0x000000a3e3008c9e10e955005bfd000000316600940055e24d0039fd00000001)
            mstore(add(memPtr_1, 2656), 0x2c008d74511355006b26000000e3100015474a4816007b5a00000002d9005947)
            mstore(add(memPtr_1, 2688), 0x1b5e680007f7000000260500c81c414f41002ee80000007519007ba01c3b9700)
            mstore(add(memPtr_1, 2720), 0x03b60000005344010e750aaa660044140000003bd500afc60288490073f60000)
            mstore(add(memPtr_1, 2752), 0x0055e100198c6cd32b002406000000b6790048497c2af2004ad40000002a3100)
            mstore(add(memPtr_1, 2784), 0x118a7b01ed002625000000ba4a00edc4402137002a46000000521e001f1b4e03)
            mstore(add(memPtr_1, 2816), 0xd10057a3000000295600286740a9e000156200000026230069e071a705008285)
            mstore(add(memPtr_1, 2848), 0x00000006c1009b9c583a0b003e75000000261d0114d11d3725001115000000aa)
            mstore(add(memPtr_1, 2880), 0x9200566d0a19d70020a1000001219c0028537c766d00a8790000004f25006757)
            mstore(add(memPtr_1, 2912), 0x3aff750070e8000000302c00e8c756ea1e000ed30000002be401540f19942600)
            mstore(add(memPtr_1, 2944), 0x23de00000059cb004fd66c42b80055dc0000004700004b032d7cd200040d0000)
            mstore(add(memPtr_1, 2976), 0x0047dc00bea3157577001b3c0000003ce200e26b50f58300ac160000000bcd00)
            mstore(add(memPtr_1, 3008), 0x1bfb219569006c1700000018920093a11f90c90001a5000000ba67001e332e18)
            mstore(add(memPtr_1, 3040), 0x110098ea0000002db000618f4d929d00b25b000001110f00174e025e6d0061e3)
            mstore(add(memPtr_1, 3072), 0x000000010d00eb000fa1640110e8000000494f0021e358fbf9005b6f00000015)
            mstore(add(memPtr_1, 3104), 0x3a007ac2086714001d040000004baf008677181c5300109d0000000469007893)
            mstore(add(memPtr_1, 3136), 0x0c70cd00930f0000001a470097716bcc39003036000000291500325a141a8800)
            mstore(add(memPtr_1, 3168), 0x568100000093fc0084a849aef200d16900000018fb00660a6e1d5100c9a50000)
            mstore(add(memPtr_1, 3200), 0x001b9000614b2739f50012a6000000226a00a62b330ba40039cd00000064ae01)
            mstore(add(memPtr_1, 3232), 0x491f53fcac0032720000003a550057782942ae0041ba000000100b002e185a3a)
            mstore(add(memPtr_1, 3264), 0x1600103e0000009486001b9b026aa30012550000004a4c002c1c128013002131)
            mstore(add(memPtr_1, 3296), 0x000000b8c8008a241f772900d66b0000003abd000e382ac133000aec000000c5)
            mstore(add(memPtr_1, 3328), 0x530059637997d8006f2b0000022e0900061b4a53c900358700000029f8005999)
            mstore(add(memPtr_1, 3360), 0x0485ad00ffe5000001069c00248f2d9c0200b97d00000032760028b267ca9000)
            mstore(add(memPtr_1, 3392), 0x1bef0000004856006c0410b83f004bd90000007abf00556a20955900ddfe0000)
            mstore(add(memPtr_1, 3424), 0x00068500424e36706f0033c40000006abd00828806e0e400c92a00000018c900)
            mstore(add(memPtr_1, 3456), 0x646349c2f10070ac000000269700f62176a4d7003f65000000371f00878c414e)
            mstore(add(memPtr_1, 3488), 0x7e0140af000000126a009345661db4007a1800000003140017d7617e19001d8c)
            mstore(add(memPtr_1, 3520), 0x0000002e320039a70c5a9f0063a3000000901e00240e6abcf2006697000000e5)
            mstore(add(memPtr_1, 3552), 0x1d000be478032601489c000000cd5d00161362ba4400052b00000074d7008a21)
            mstore(add(memPtr_1, 3584), 0x3789ff000ec700000005f10024c17fadcc008216000000037700562e74504800)
            mstore(add(memPtr_1, 3616), 0x07f2000000299900ee397300de01cdc50000001945003a2d41fb580024130000)
            mstore(add(memPtr_1, 3648), 0x00b54e00bdda39c881004ed00000003e6d0048df539f9a004a97000000177800)
            mstore(add(memPtr_1, 3680), 0x39427d31d20071640000009cda001f6d1d382200099d00000014fa0122ec0ce4)
            mstore(add(memPtr_1, 3712), 0x59000fc500000061ba008416214244001b410000005b39013f57655024005a73)
            mstore(add(memPtr_1, 3744), 0x0000003526001f395fa87a000bd3000000ed400051fa498a0800468b00000018)
            mstore(add(memPtr_1, 3776), 0xff0084947a3325004a5e00000014bf00c6c74be6ff01513d000000090500f66d)
            mstore(add(memPtr_1, 3808), 0x6f71cb0020ca000000201f00810415413300223700000151b200190d2639f300)
            mstore(add(memPtr_1, 3840), 0x0a980000000957005e2a48d0b600acf7000000029100615933d6aa004b530000)
            mstore(add(memPtr_1, 3872), 0x00bb14004edc2928d60046f60000000e790064881910c7003129000000e36600)
            mstore(add(memPtr_1, 3904), 0x21af64c5620067b0000000879d000e370ff399008cc60000000ebc0019cd4d7d)
            mstore(add(memPtr_1, 3936), 0x710203fb0000000e8c002bf5252e3301d1510000002027005856423770000766)
            mstore(add(memPtr_1, 3968), 0x000000ec59000ed719cbac001b1000000039370029db65b3e10006df00000005)
            mstore(add(memPtr_1, 4000), 0x3101180c2a5360000a200000006ae5004c533a1e2700676b0000001cf100e429)
            mstore(add(memPtr_1, 4032), 0x36d4580017cc000000666501134868965001b5530000000da10005d26094a200)
            mstore(add(memPtr_1, 4064), 0x771f000000d191003e3856349e002e2c0000001c650058974ad4680017c20000)
            mstore(add(memPtr_1, 4096), 0x00102c0062292d886f002228000001161b000c033f172001379900000007f900)
            mstore(add(memPtr_1, 4128), 0x74c95c780900a8dd00000005ba002c6e0c4ea60040c100000030690073ac2583)
            mstore(add(memPtr_1, 4160), 0xab004ac30000002354008c1d737f7400341300000064600089da6c9bfe00693d)
            mstore(add(memPtr_1, 4192), 0x00000078a40030580a11e000203a000000d275007b6b48a7fc00d0a800000035)
            mstore(add(memPtr_1, 4224), 0xa500332d481c6a0005f2000000d95700155839d2e300d1d5000000207a0014ef)
            mstore(add(memPtr_1, 4256), 0x074a96002d0d0000005f4b008b632f0626004032000000165d00515a6a9ac000)
            mstore(add(memPtr_1, 4288), 0x5d3a000000fddb00129f59012c001b2a000000986e00611f327e3600cd6e0000)
            mstore(add(memPtr_1, 4320), 0x00163300001e7fb638002c5500000021af008a12000000000000000000000000)
            mstore(add(memPtr_1, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 4352), /** @src -1:-1:-1 */ 0)
            /// @src 14:884:2306  "assembly (\"memory-safe\") {..."
            let var_image_mpos := mload(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 64)
            /// @src 14:884:2306  "assembly (\"memory-safe\") {..."
            mstore(var_image_mpos, /** @src 13:353:358  "19037" */ 0x4a5d)
            /// @src 14:884:2306  "assembly (\"memory-safe\") {..."
            mstore(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 64, /** @src 14:884:2306  "assembly (\"memory-safe\") {..." */ add(var_image_mpos, 19072))
            let usr$dst := add(var_image_mpos, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 32)
            /// @src 14:884:2306  "assembly (\"memory-safe\") {..."
            mcopy(usr$dst, _1, /** @src 13:125:128  "151" */ 0x97)
            /// @src 14:884:2306  "assembly (\"memory-safe\") {..."
            usr$dst := add(var_image_mpos, 183)
            let usr$src := add(memPtr_1, 183)
            let usr$rec := add(memPtr_1, 756)
            let usr$n := /** @src -1:-1:-1 */ 0
            /// @src 14:884:2306  "assembly (\"memory-safe\") {..."
            for { }
            lt(usr$n, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 64)
            /// @src 14:884:2306  "assembly (\"memory-safe\") {..."
            { usr$n := add(usr$n, 1) }
            {
                mcopy(usr$dst, usr$src, /** @src 13:164:167  "295" */ 0x0127)
                /// @src 14:884:2306  "assembly (\"memory-safe\") {..."
                let usr$w := /** @src -1:-1:-1 */ 0
                /// @src 14:884:2306  "assembly (\"memory-safe\") {..."
                for { }
                lt(usr$w, /** @src 13:280:281  "8" */ 0x08)
                /// @src 14:884:2306  "assembly (\"memory-safe\") {..."
                { usr$w := add(usr$w, 1) }
                {
                    let _2 := add(memPtr_1, mul(usr$w, 34))
                    let usr$ptr := add(usr$dst, shr(240, mload(add(_2, 484))))
                    mstore(usr$ptr, add(mload(usr$ptr), mul(usr$n, mload(add(_2, 486)))))
                }
                usr$root(add(usr$dst, 1), usr$rec)
                let usr$cursor := add(usr$dst, /** @src 13:203:205  "50" */ 0x32)
                /// @src 14:884:2306  "assembly (\"memory-safe\") {..."
                let usr$k := 1
                for { }
                lt(usr$k, /** @src 13:317:318  "4" */ 0x04)
                /// @src 14:884:2306  "assembly (\"memory-safe\") {..."
                { usr$k := add(usr$k, 1) }
                {
                    usr$root(usr$cursor, add(usr$rec, mul(usr$k, 14)))
                    usr$cursor := add(usr$cursor, /** @src 13:240:242  "69" */ 0x45)
                }
                /// @src 14:884:2306  "assembly (\"memory-safe\") {..."
                usr$rec := add(usr$rec, 56)
                usr$dst := add(usr$dst, /** @src 13:164:167  "295" */ 0x0127)
            }
            /// @src 14:884:2306  "assembly (\"memory-safe\") {..."
            mcopy(usr$dst, add(memPtr_1, 478), 6)
            /// @src 2:53929:53940  "code.length"
            let expr_14 := /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ mload(/** @src 2:53929:53940  "code.length" */ var_image_mpos)
            /// @src 2:53946:54127  "assembly (\"memory-safe\") {..."
            mstore(var_image_mpos, or(0x61000080600a5f395ff3, shl(/** @src 14:884:2306  "assembly (\"memory-safe\") {..." */ 56, /** @src 2:53946:54127  "assembly (\"memory-safe\") {..." */ expr_14)))
            let var_target := create(/** @src -1:-1:-1 */ 0, /** @src 2:53946:54127  "assembly (\"memory-safe\") {..." */ add(var_image_mpos, 22), add(expr_14, 10))
            mstore(var_image_mpos, expr_14)
            /// @src 2:54136:54187  "target == address(0) || target.codehash != expected"
            let expr_15 := /** @src 2:54136:54156  "target == address(0)" */ iszero(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ and(/** @src 2:54136:54156  "target == address(0)" */ var_target, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ sub(shl(160, 1), 1)))
            /// @src 2:54136:54187  "target == address(0) || target.codehash != expected"
            if iszero(expr_15)
            {
                expr_15 := /** @src 2:54160:54187  "target.codehash != expected" */ iszero(eq(/** @src 2:54160:54175  "target.codehash" */ extcodehash(var_target), /** @src 13:393:459  "0x3d544ad23d05f68d730c9c1e69756e4559f0e92aea3d1fa374f4f179136cb600" */ 0x3d544ad23d05f68d730c9c1e69756e4559f0e92aea3d1fa374f4f179136cb600))
            }
            /// @src 2:54132:54214  "if (target == address(0) || target.codehash != expected) revert HelperCallFailed()"
            if expr_15
            {
                /// @src 2:54196:54214  "HelperCallFailed()"
                mstore(/** @src -1:-1:-1 */ 0, /** @src 2:54196:54214  "HelperCallFailed()" */ shl(230, 0x024535d7))
                revert(/** @src -1:-1:-1 */ 0, /** @src 13:317:318  "4" */ 0x04)
            }
            /// @src 15:3999:4185  "terminal = _createKernel65(_slabTerminal(Q44_JOIN_PACKED, Q44_JOIN_SIZE, Q44_JOIN_PREFIX, Q44_JOIN_CHUNK, Q44_JOIN_FIRST, Q44_JOIN_STEP, Q44_JOIN_WINDOWS, Q44_JOIN_SHIFT), Q44_JOIN_HASH)"
            mstore(/** @src 15:2581:2647  "0xae0a741ae4e522baeb93134dfa0378854516e1b9e06f049761997f800becac11" */ 192, /** @src 15:4010:4185  "_createKernel65(_slabTerminal(Q44_JOIN_PACKED, Q44_JOIN_SIZE, Q44_JOIN_PREFIX, Q44_JOIN_CHUNK, Q44_JOIN_FIRST, Q44_JOIN_STEP, Q44_JOIN_WINDOWS, Q44_JOIN_SHIFT), Q44_JOIN_HASH)" */ var_target)
            /// @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..."
            let _3 := mload(64)
            let _4 := datasize("DFQ44X2_413_deployed")
            codecopy(_3, dataoffset("DFQ44X2_413_deployed"), _4)
            setimmutable(_3, "72", mload(/** @src 15:3802:3830  "selectedHash44 = runtimeHash" */ 128))
            /// @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..."
            setimmutable(_3, "75", mload(/** @src 15:3840:3860  "f1600Helper = helper" */ 160))
            /// @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..."
            setimmutable(_3, "77", mload(/** @src 15:2581:2647  "0xae0a741ae4e522baeb93134dfa0378854516e1b9e06f049761997f800becac11" */ 192))
            /// @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..."
            setimmutable(_3, "79", mload(/** @src 15:3917:3942  "forward44 = address(this)" */ 224))
            /// @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..."
            return(_3, _4)
        }
        /// @src 14:884:2306  "assembly (\"memory-safe\") {..."
        function usr$root(usr$dst, usr$rec)
        {
            mstore(usr$dst, or(mload(usr$dst), and(shr(/** @src 13:317:318  "4" */ 0x04, /** @src 14:884:2306  "assembly (\"memory-safe\") {..." */ mul(shr(144, mload(usr$rec)), 0x01000000000000000000000000010000000000)), shl(36, 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff))))
        }
    }
    /// @use-src 6:"reference/src/ZKNOX_draw4487.sol", 11:"reference/src/ZKNOX_shake_compact.sol", 12:"reference/src/ZKNOX_shake_fast.sol", 15:"tail/DFQ44X2.sol"
    object "DFQ44X2_413_deployed" {
        code {
if eq(address(), loadimmutable("79")) {
  verbatim_0i_0o(hex"5f3560e01c63face6501146103f15761538556")
  verbatim_0i_0o(hex"5b3661024618612c90577f7ffb0ffec407ffb17ffb0ffec407ffb17ffb0ffec407ffb17ffb0ffec407ffb17fbff62ffd880bff62bff62ffd880bff62bff62ffd880bff62bff62ffd880bff6279ff0000ff0000ff0000ff0000ff0000ff0000ff0000ff0000ff0076fff00000000000000000000000003f3ffff0000000000078ffffff000000000000000fffffffc000000000000000003f007a03ffff3f00003ffc00000000000fff0003ffc000000000000000007b400000000000000000000000000000000000000010000004000040007b400000000001000000000000000004000000000000000000000000007bffffff00000000000003fffffff000000000000000000fff000000007e100000000000000000400000000001000000000000000000000000000000007f3ffffffffc00000000000fc00003f0000003f0000000000000000000000000007fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7a03ffff000000000003ffff000000000003ffff000000000003ffff7b04010008000000000401000800000000040100080000000004010008600235805f35188d166201000102188381881670010000000000040000000000000000100009710fff3ffc0000fc00000000000ffffc03ffff1684828d168a098b1601848272fc000000000000000003fffffff000000000001688098d16019075ffffff00000000000000003ffc0000000000ffffc00016890285160180601a1c831682036020528083168203595280602c1c8316820359528e01808e0318601d3580601b35188e166201000102188481891670010000000000040000000000000000100009710fff3ffc0000fc00000000000ffffc03ffff1685828e168b098c1601858272fc000000000000000003fffffff000000000001689098e16019075ffffff00000000000000003ffc0000000000ffffc000168a0286160180601a1c8416830359528084168303595280602c1c8416830359528f01808f03181760383580603635188e166201000102188481891670010000000000040000000000000000100009710fff3ffc0000fc00000000000ffffc03ffff1685828e168b098c1601858272fc000000000000000003fffffff000000000001689098e16019075ffffff00000000000000003ffc0000000000ffffc000168a0286160180601a1c8416830359528084167c03ff81e80100000003ff81e80100000003ff81e80100000003ff81e8019303595280602c1c8416830359528f01808f03181760533580605135188e166201000102188481891670010000000000040000000000000000100009710fff3ffc0000fc00000000000ffffc03ffff1685828e168b098c1601858272fc000000000000000003fffffff000000000001689098e16019075ffffff00000000000000003ffc0000000000ffffc000168a0286160180601a1c8416830359528084168303595280602c1c8416830359528f01808f031817606e3580606c35188e166201000102188481891670010000000000040000000000000000100009710fff3ffc0000fc00000000000ffffc03ffff1685828e168b098c1601858272fc000000000000000003fffffff000000000001689098e16019075ffffff00000000000000003ffc0000000000ffffc000168a0286160180601a1c8416830359528084168303595280602c1c8416830359528f01808f03181760893580608735188e166201000102188481891670010000000000040000000000000000100009710fff3ffc0000fc00000000000ffffc03ffff1685828e168b098c1601858272fc000000000000000003fffffff000000000001689098e16019075ffffff00000000000000003ffc0000000000ffffc000168a0286160180601a1c8416830359528084168303595280602c1c8416830359528f01808f03181760a4358060a235188e166201000102188481891670010000000000040000000000000000100009710fff3ffc0000fc00000000000ffffc03ffff1685828e168b098c1601858272fc000000000000000003fffffff000000000001689098e16019075ffffff00000000000000003ffc0000000000ffffc000168a0286160180601a1c8416830359528084168303595280602c1c8416830359528f01808f03181760bf358060bd35188e166201000102188481891670010000000000040000000000000000100009710fff3ffc0000fc00000000000ffffc03ffff1685828e168b098c1601858272fc000000000000000003fffffff000000000001689098e16019075ffffff00000000000000003ffc0000000000ffffc000168a0286160180601a1c8416830359528084168303595280602c1c84167a81e001000000000081e001000000000081e001000000000081e001930359528f01808f03181760da358060d835188e166201000102188481891670010000000000040000000000000000100009710fff3ffc0000fc00000000000ffffc03ffff1685828e168b098c1601858272fc000000000000000003fffffff000000000001689098e16019075ffffff00000000000000003ffc0000000000ffffc000168a0286160180601a1c8416830359528084168303595280602c1c8416830359528f01808f03181760f5358060f335188e166201000102188481891670010000000000040000000000000000100009710fff3ffc0000fc00000000000ffffc03ffff1685828e168b098c1601858272fc000000000000000003fffffff000000000001689098e16019075ffffff00000000000000003ffc0000000000ffffc000168a0286160180601a1c8416830359528084168303595280602c1c8416830359528f01808f031817610110358061010e35188e166201000102188481891670010000000000040000000000000000100009710fff3ffc0000fc00000000000ffffc03ffff1685828e168b098c1601858272fc000000000000000003fffffff000000000001689098e16019075ffffff00000000000000003ffc0000000000ffffc000168a0286160180601a1c8416830359528084168303595280602c1c84167fc706397163a7e60df3b00b13dfb96ecb4cda4e10228b72acf1094a6e0081e0010359528f01808f03181761012b358061012935188e166201000102188481891670010000000000040000000000000000100009710fff3ffc0000fc00000000000ffffc03ffff1685828e168b098c1601858272fc000000000000000003fffffff000000000001689098e16019075ffffff00000000000000003ffc0000000000ffffc000168a0286160180601a1c84167fc706397163a7e60df3b00b13dfb96ecb4cda4e10228b72acf1094a6e0081e0010359528084168303595280602c1c8416830359528f01808f031817610146358061014435188e166201000102188481891670010000000000040000000000000000100009710fff3ffc0000fc00000000000ffffc03ffff1685828e168b098c1601858272fc000000000000000003fffffff000000000001689098e16019075ffffff00000000000000003ffc0000000000ffffc000168a0286160180601a1c8416830359528084168303595280602c1c8416830359528f01808f031817610161358061015f35188e166201000102188481891670010000000000040000000000000000100009710fff3ffc0000fc00000000000ffffc03ffff1685828e168b098c1601858272fc000000000000000003fffffff000000000001689098e16019075ffffff00000000000000003ffc0000000000ffffc000168a0286160180601a1c8416830359528084168303595280602c1c8416830359528f01808f03181761017c358061017a35188e166201000102188481891670010000000000040000000000000000100009710fff3ffc0000fc00000000000ffffc03ffff1685828e168b098c1601858272fc000000000000000003fffffff000000000001689098e16019075ffffff00000000000000003ffc0000000000ffffc000168a0286160180601a1c8416830359528084168303595280602c1c8416830359528f01808f031817610197358061019535188e166201000102188481891670010000000000040000000000000000100009710fff3ffc0000fc00000000000ffffc03ffff1685828e168b098c1601858272fc000000000000000003fffffff000000000001689098e16019075ffffff00000000000000003ffc0000000000ffffc000168a0286160180601a1c8416830359528084168303595280602c1c8416830359528f01808f0318176101b235806101b035188e166201000102188481891670010000000000040000000000000000100009710fff3ffc0000fc00000000000ffffc03ffff1685828e168b098c1601858272fc000000000000000003fffffff000000000001689098e16019075ffffff00000000000000003ffc0000000000ffffc000168a0286160180601a1c8416830359528084168303595280602c1c8416830359528f01808f0318176101cd35806101cb35188e166201000102188481891670010000000000040000000000000000100009710fff3ffc0000fc00000000000ffffc03ffff1685828e168b098c1601858272fc000000000000000003fffffff000000000001689098e16019075ffffff00000000000000003ffc0000000000ffffc000168a0286160180601a1c8416830359528084168303595280602c1c8416830359528f01808f0318176101e835806101e635188e166201000102188481891670010000000000040000000000000000100009710fff3ffc0000fc00000000000ffffc03ffff1685828e168b098c1601858272fc000000000000000003fffffff000000000001689098e16019075ffffff00000000000000003ffc0000000000ffffc000168a0286160180601a1c8416830359528084168303595280602c1c8416830359528f01808f031817610203358061020135188e166201000102188481891670010000000000040000000000000000100009710fff3ffc0000fc00000000000ffffc03ffff1685828e168b098c1601858272fc000000000000000003fffffff000000000001689098e16019075ffffff00000000000000003ffc0000000000ffffc000168a0286160180601a1c8416830359528084168303595280602c1c8416830359528f01808f03181761021e358061021c35188e166201000102188481891670010000000000040000000000000000100009710fff3ffc0000fc00000000000ffffc03ffff1685828e168b098c1601858272fc000000000000000003fffffff000000000001689098e16019075ffffff00000000000000003ffc0000000000ffffc000168a0286160180601a1c8416830359528084168303595280602c1c8416830359528f01808f03181761023d358060ac1c1784817eff0000ffff0000000000000000000000000000000ff0003000000000000000167a10000000100010000000000040000000000000000000000100000009710fff000000000003c000000000000003ffff169078ff0000000000000000000000000000000fcff0000ff00ff0001677400000004000000000010000000000000000000000040004027a03ffff000000000003f0000000000000003fff0000000000000000160180830359527f800010000407ffb1800010000407ffb1800010000407ffb1800010000407ffb101807fbffb2ffec80bff62bffb2ffec80bff62bffb2ffec80bff62bffb2ffec80bff620318177f400010000004000040001000000400004000100000040000400010000004000016612c87575b7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7bffffffff00000000ffffffff00000000ffffffff00000000ffffffff7fffffffff00000000ffffffff00000000ffffffff00000000ffffffff000000007a7fe0010000000000000000000000000000000000000000000000006020518480610420516792e0bb0900ca208702851684098516828101920361022051826106205180830366100200601404410292016772f78cfd503a13e5028483820389168809891684810194039201871686098716848101940383610120516107205180820391016103205161052051808203910180830367a3e89edfe6bbef2f028285036540100380c02902818193680105b47d13dbfcd77f0201956703fffff7fdff8fe80201936801421cc0abf17b06e002039167040080180501103a0201888385038d168c098d168881019803610520529661042052878782018c168b098c168681019603610720529461062052018816870988168082036103205201602052038416830984168181019103936040518680610440516792e0bb0900ca208702871686098316828101920361024051826106405180830366100200601404410292016772f78cfd503a13e502848382038b168a09871684810194039201891688098516848101940383610140516107405180820391016103405161054051808203910180830367a3e89edfe6bbef2f028285036540100380c02902818193680105b47d13dbfcd77f0201956703fffff7fdff8fe80201936801421cc0abf17b06e002039167040080180501103a0201888385038f168e098b168881019803610540529661044052878782018e168d098a168681019603610740529461064052018a1689098616808203610340520160405203861685098216818101910360c0516108ed02886104c051610d450280830392016102c051826106c051808303670ee1dd5992a9f75902920167ab95710516638eba02848382038d168c098916848101940392018b168a0987168481019403836101c0516107c05180820391016103c0516105c0518082039101808303678352147e7b75e0840282850367023bceef44332e440281819368016c006a428fcf6ec20201956733ffb8862217799a020193679aa3beba671c524c0203916738775664aa7dd6220201888385037fffffffff00000000ffffffff00000000ffffffff00000000ffffffff00000000167a7fe001000000000000000000000000000000000000000000000000098d1688810198036105c052966104c052878782017fffffffff00000000ffffffff00000000ffffffff00000000ffffffff00000000168f098c1686810196036107c052946106c052018c168b0988168082036103c0520160c05203881687098416818101910360a0516108ed028a6104a051610d450280830392016102a051826106a051808303670ee1dd5992a9f75902920167ab95710516638eba02848382038f168e098b16848101940392018d168c0989168481019403836101a0516107a05180820391016103a0516105a0518082039101808303678352147e7b75e0840282850367023bceef44332e440281819368016c006a428fcf6ec20201956733ffb8862217799a020193679aa3beba671c524c0203916738775664aa7dd6220201888385037fffffffff00000000ffffffff00000000ffffffff00000000ffffffff00000000167a7fe001000000000000000000000000000000000000000000000000098f1688810198036105a052966104a052878782017fffffffff00000000ffffffff00000000ffffffff00000000ffffffff00000000167a7fe001000000000000000000000000000000000000000000000000098e1686810196036107a052946106a052018e168d098a168082036103a052016102a052038a168909861680820360a0520197610100516108ed028b61050051610d45028083039201610300518261070051808303670ee1dd5992a9f75902920167ab95710516638eba028483820388168f098c168481019403920186168d098a168481019403836102005161080051808203910161040051610600518082039101808303678352147e7b75e0840282850367023bceef44332e440281819368016c006a428fcf6ec20201956733ffb8862217799a020193679aa3beba671c524c0203916738775664aa7dd6220201888385038c167a7fe001000000000000000000000000000000000000000000000000097bffffffff00000000ffffffff00000000ffffffff00000000ffffffff168881019803610600529661050052878782018b167a7fe001000000000000000000000000000000000000000000000000098f1686810196036108005294610700520187168e098b1680820361040052015f520383168a09871681810191036060516108ed028d61046051610d45028083039201610260518261066051808303670ee1dd5992a9f75902920167ab95710516638eba02848382038a167a7fe001000000000000000000000000000000000000000000000000098e168481019403920188168f098c168481019403836101605161076051808203910161036051610560518082039101808303678352147e7b75e0840282850367023bceef44332e440281819368016c006a428fcf6ec20201956733ffb8862217799a020193679aa3beba671c524c0203916738775664aa7dd6220201888385038e167a7fe001000000000000000000000000000000000000000000000000097bffffffff00000000ffffffff00000000ffffffff00000000ffffffff168881019803610560529661046052878782018d167a7fe001000000000000000000000000000000000000000000000000097bffffffff00000000ffffffff00000000ffffffff00000000ffffffff1686810196036107605294610660520189167a7fe001000000000000000000000000000000000000000000000000098d168082036103605201610260520385168c098916808203606052019960e0516108ed028e6104e051610d450280830392016102e051826106e051808303670ee1dd5992a9f75902920167ab95710516638eba02848382038b1688098f1684810194039201891686098d168481019403836101e0516107e05180820391016103e0516105e0518082039101808303678352147e7b75e0840282850367023bceef44332e440281819368016c006a428fcf6ec20201956733ffb8862217799a020193679aa3beba671c524c0203916738775664aa7dd6220201888385038f168c097bffffffff00000000ffffffff00000000ffffffff00000000ffffffff1688810198036105e052966104e052878782018e168b097bffffffff00000000ffffffff00000000ffffffff00000000ffffffff1686810196036107e052946106e052018a1687098e168082036103e052016102e05203861683098a1680820360e05201986080516108ed028f61048051610d45028083039201610280518261068051808303670ee1dd5992a9f75902920167ab95710516638eba02848382038c1689098716848101940392018a16870985168481019403836101805161078051808203910161038051610580518082039101808303678352147e7b75e0840282850367023bceef44332e440281819368016c006a428fcf6ec20201956733ffb8862217799a020193679aa3beba671c524c0203916738775664aa7dd6220201888385037fffffffff00000000ffffffff00000000ffffffff00000000ffffffff00000000168d098b168881019803610580529661048052878782018f168c098a168681019603610780529461068052018b1688098616808203610380520161028052038716840982168082036080520194610740517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6107c05167e504113a466f273e028316850983168082039101610780517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff610800518181672e7c48b534bbc489028467f5bafcd3bef61609020187168909871685810161048702950360d30292675352d20dddd3591c029067bb5724526650ef7102018516870985168083036102bf0292016102a502610720517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6107a051671afbeec5b990d8c5028716890987168082039101610760517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6107e05181816744a8dbad99af1092028467acad2df2222ca6e702018b168d098b16858101611fa902950360ef029267f5bafcd3bef616090290672e7c48b534bbc489020189168b098916828101610ff20292036116a8029381810161080052036107e052938082036107c052016107a052818101610780520361076052818103610740520161072052610620517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6106a0516731f99e038da762bf028316850983168181019103610660517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6106e0518181674e6b302f356cfcd602846725693e04aeafa28d02018716890987168581016119890295036100150292679eee044334c4aac30290674a020def77c2119602018516870985168281016118ed02920361119a02610640517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6106c0516731f99e038da762bf028716890987168082039101610680517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff610700518181674a020def77c211960284679eee044334c4aac302018b168d098b1685810161053002950361027102926725693e04aeafa28d0290674e6b302f356cfcd6020189168b098916828101610322029203610f3e029381810361070052016106e052938181036106c052016106a052818101610680520361066052808203610640520161062052610520517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6105a051675f70bd707aa3c7fe028316850983168181019103610560517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6105e051818167481564c907784c06028467e3936f149e49691f020187168909871685810161160e0295036106c802926796d193372aa43abb029067d780446217fd3b200201851687098516828101610cf7029203610d1602610540517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6105c051675f70bd707aa3c7fe028716890987168082039101610580517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff61060051818167d780446217fd3b2002846796d193372aa43abb02018b168d098b1685810161018402950361037d029267e3936f149e49691f029067481564c907784c06020189168b0989168281016103910292036099029381810361060052016105e052938181036105c052016105a052808203610580520161056052808203610540520161052052610420517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6104a05167d67c3f62e0394893028316850983168181019103610460517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6104e051818167c791e8eb16f3e6cd028467c21d0fbfb5cdf4130201871689098716858101610bc3029503610deb029267adad5bfba43114fe029067724c502f733c70370201851687098516828101610c2202920361052f02610440517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6104c05167d67c3f62e0394893028716890987168082039101610480517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff61050051818167724c502f733c7037028467adad5bfba43114fe02018b168d098b168581016101d1029503610168029267c21d0fbfb5cdf413029067c791e8eb16f3e6cd020189168b09891682810161044c0292036105a5029381810161050052036104e052938181016104c052036104a052808203610480520161046052808203610440520161042052610320517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6103a0516722164d4f272f2d7f028316850983168181019103610360517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6103e051818167da96c1fb51505d76028467d183b74acb443b7a02018716890987168581016118f70295036101d102926744a8dbad99af10920290679eee044334c4aac30201851687098516828101610833029203610a5702610340517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6103c0516722164d4f272f2d7f028716890987168082039101610380517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff610400518181679eee044334c4aac302846744a8dbad99af109202018b168d098b16858101610270029503610175029267d183b74acb443b7a029067da96c1fb51505d76020189168b098916828101610117029203610c22029381810361040052016103e052938181036103c052016103a0528181036103805201610360528082036103405201610320526020517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6102a051677fde288a66487d54028316850983168181019103610260517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff6102e051818167f5bafcd3bef616090284674a020def77c2119602018716890987168581016105110295036113a20292674e6b302f356cfcd60290675352d20dddd3591c020185168709851682810161129e0292036105d1026040517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff60c051677fde288a66487d54028716890987168082039101610280517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff5f518181675352d20dddd3591c0284674e6b302f356cfcd602018b168d098b168581016102b9029503601d0292674a020def77c21196029067f5bafcd3bef61609020189168b0989168281016111a702920360cd029381810161030052036102e052938181036102c052016102a0528082036102805201610260528181036102405201610220528e7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff60a0516701ba56922fded3570283168509831681810191036060517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff60e05181816796d193372aa43abb028467c791e8eb16f3e6cd02018716890987168581016115140295036118a90292678db3afd08cc38fcc029067e3936f149e49691f0201851687098516828101610f3e029203610523028c7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8c6701ba56922fded3570287168909871680820391016080517fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8b818167e3936f149e49691f0284678db3afd08cc38fcc02018b168d098b16858101601502950361010d029267c791e8eb16f3e6cd02906796d193372aa43abb020189168b09891682810161052b0292036104c3029381810161020052036101e052938181036101c052016101a0528082036101805201610160528082036101405201610120528b7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8f67e111febd8b655e420283168509831681810191038e7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8e818167c21d0fbfb5cdf413028467b7ea9b36f887b3fd02018716890987168581016102a5029503610ff9029267d780446217fd3b200290675252a4045bceeb05020185168709851682810160d3029203611137028d7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8d67e111febd8b655e420287168909871680820391018b7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8c8181675252a4045bceeb05028467d780446217fd3b2002018b168d098b168581016116a8029503610424029267b7ea9b36f887b3fd029067c21d0fbfb5cdf413020189168b09891682810160ef02920361021d0293818101610100520360e0529380820360c0520160a0528082036080520160605290818103604052016020526108006020f35b60015f5260205ff35b366074146130f3573660a014612cad576108006020602037612f9f565b670100000000007fe060881b5f526107f860086005602035811c61081f5260403582815f1a61080151861682816106f05e5e828160011a61080251861682816106e85e5e828160021a61080351861682816106e05e5e828160031a61080451861682816107185e5e828160041a61080551861682816107105e5e8281831a61080651861682816107085e5e828160061a61080751861682816107005e5e828160071a61080851861682816107385e5e8281811a61080951861682816107305e5e828160091a61080a51861682816107285e5e8281600a1a61080b51861682816107205e5e8281600b1a61080c51861682816107585e5e8281600c1a61080d51861682816107505e5e8281600d1a61080e51861682816107485e5e8281600e1a61080f51861682816107405e5e8281600f1a61081051861682816107785e5e828160101a61081151861682816107705e5e828160111a61081251861682816107685e5e828160121a61081351861682816107605e5e828160131a61081451861682816107985e5e828160141a61081551861682816107905e5e828160151a61081651861682816107885e5e828160161a61081751861682816107805e5e828160171a61081851861682816107b85e5e606035821c61081f5260803583815f1a61080151871682816107b05e5e838160011a61080251871682816107a85e5e838160021a61080351871682816107a05e5e838160031a61080451871682816107d85e5e838160041a61080551871682816107d05e5e8381841a61080651871682816107c85e5e838160061a61080751871682816107c05e5e838160071a61080851871682816107f85e5e8381811a61080951871682816107f05e5e838160091a61080a51871682816107e85e5e8381600a1a61080b51871682816107e05e5e8381600b1a61080c51871660200182816108185e5e8381600c1a61080d51871660200182816108105e5e8381600d1a61080e51871660200182816108085e5e8381600e1a61080f51871660200182816108005e5e5b7b037f200700000000037f200700000000037f200700000000037f2007602051810160205260405181016040526060518101606052608051810160805260a051810160a05260c051810160c05260e051810160e0526101005101610100527c03ff00080000000003ff00080000000003ff00080000000003ff000800610120518101610120526101405181016101405261016051810161016052610180518101610180526101a05181016101a0526101c05181016101c0526101e05181016101e05261020051810161020052610220518101610220526102405181016102405261026051810161026052610280518101610280526102a05181016102a0526102c05181016102c0526102e05181016102e0526103005101610300527fc70639716326060cf3b00b13df378eca4cda4e10220992abf1094a6e000000006104205181016104205261044051016104405261146a565b600160703560e01c8060081c810381601f1a81831763808080801660508211179060031b602035811b604035610100830360ff8411021b1790610280035f19901b196050351617176133ca57806360606060166132095760031b61337560ff36190461317e84601c1a355f85601c1a828060081c81810387011818851681610100031b6133ca578503565b5059526131aa84601d1a355f85601d1a828060081c81810387011818851681610100031b6133ca578503565b5059526131d684601e1a355f85601e1a828060081c81810387011818851681610100031b6133ca578503565b50595261320284601f1a355f85601f1a828060081c81810387011818851681610100031b6133ca578503565b505952595ff35b61337860ff36190461322083601c1a5f86601c1a85565b50595261323283601d1a5f86601d1a85565b50595261324483601e1a5f86601e1a85565b50595261325683601f1a5f86601f1a85565b505952595ff35b3591828060081c81810387011818851681610100031b6133ca5761337503565b878260011a1b175b878260021a1b175b878260031a1b175b878260041a1b175b878260051a1b175b878260061a1b175b878260071a1b175b878260081a1b175b878260091a1b175b8782600a1a1b175b8782600b1a1b175b8782600c1a1b175b8782600d1a1b175b8782600e1a1b175b8782600f1a1b175b878260101a1b175b878260111a1b175b878260121a1b175b878260131a1b175b878260141a1b175b878260151a1b175b878260161a1b175b878260171a1b175b878260181a1b175b878260191a1b175b8782601a1a1b175b8782601b1a1b175b8782601c1a1b175b8782601d1a1b175b8782601e1a1b175b8782601f1a1b175b91565b602083106133c05788925b90918561339260f85f8661325d565b5090501791601e900390601e9003601f811161338357856133b78260031b5f8561325d565b50925050501791565b9160031b9161325d565b60015f5260205ff3")
  verbatim_0i_0o(hex"5b612200610d00612800610d00610860515afa153d612200181761353757610b60610d20610bb0610d00610920515afa153d610b60181761353757610ae06118d0610b286118b0610940515afa153d610ae0181761353757610ae06123f8610b286123d8610960515afa153d610ae0181761353757610c805161081852613457613544565b60c05f610a005e610ca051610818526102c0611000610d205e6102a0611b906118d05e6102a06126b86123f85e61348c613544565b60c05f610ac05e610cc051610818526102c06112e0610d205e6102a0611e506118d05e6102a06129786123f85e6134c1613544565b60c05f610b805e610ce051610818526102c06115c0610d205e6102a06121106118d05e6102a0612c386123f85e6134f6613544565b60c05f610c405e60205f6103406109c0610880515afa153d60881817613537576108a0515f511861352c576108e0515f5260205ff35b610900515f5260205ff35b63914d75c05f526004601cfd5b5f5f5f5f5f5f5f7b07fe00100000000007fe00100000000007fe00100000000007fe00107fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff7b02ff40060000000002ff40060000000002ff40060000000002ff40067bffffffff00000000ffffffff00000000ffffffff00000000ffffffff7fffffffff00000000ffffffff00000000ffffffff00000000ffffffff000000007a7fe001000000000000000000000000000000000000000000000000846712613e2ac835bfde6125985188016125d85161261851880161265851612678516125b8518581019503876125f851868101960389836718f93e1d94e907160282676d30cf5974be84b602018d168c098d1692676d8e7ec4942788b8029067ac4894cca1feee7602018b168a098b16612638518581019503898486038b836735be5529cdc926ad02826797adb23d33e887b902018f168e098f1692679ec5761ffd130cc802906791f62a66ad56904802018d168c098d16928a8f830382038b028e168d098e166107f8520161077852888d8303820389028c168b098c166107b85201610738520185838503828403888267345e05188a185d02028267629a6dd640b4889f02018c168b098c166107d8526766f49657acbe88470290677c1da06fe0b7561302018916880989166107585201910180820161071852030283168209831661079852846793c9492ab81bb97d6124985188016124d85161251851880161255851612578516124b8518581019503876124f85186810196038983673b2236174164328802826772c29bc16b234dfc02018d168c098d169267dc919eae8864c41f0290678ed3c7d44d83c05402018b168a098b16612538518581019503898486038b836787560c7471035ff40282673473145c30e3887f02018f168e098f169267bfceb02c6dbb1deb0290675f07050332c2b24602018d168c098d16928a8f830382038b028e168d098e166106f8520161067852888d8303820389028c168b098c166106b85201610638520185838503828403888267b50984f72ac0c9db028267d360fc98641fdf2e02018c168b098c166106d85267aea405a420fcfefc0290673327b7879275963f020189168809891661065852019101808201610618520302831682098316610698528467ae1024ad0af96c44611b10518801611b50516124185188016124585161247851611b30518581019503876123f851868101960389836799ca1d53c0b58de1028267c73aef2d55770b1602018d168c098d1692676b1c5e4157996baa029067de894a9592cf90bd02018b168a098b16612438518581019503898486038b836738a103cfb1e4e1d3028267a6e2053388d7d6e302018f168e098f169267e3a10e7c5cfa4dd8029067f3f5b58575f279b102018d168c098d16928a8f830382038b028e168d098e166105f8520161057852888d8303820389028c168b098c166105b8520161053852018583850382840388826745c31a3b088db55b028267a9fd5200857d664d02018c168b098c166105d852676ba99d9010c91a230290670d42eaa02233548f020189168809891661055852019101808201610518520302831682098316610598528467beeff47f3fe70340611a10518801611a5051611a90518801611ad051611af051611a3051858101950387611a7051868101960389836789c598528971bf5b0282671102b08a1d263d5402018d168c098d169267be23655d10796c390290679cf7569bb840e0c602018b168a098b16611ab0518581019503898486038b8367588163a7e73284d10282679e7b5b99efc4c55002018f168e098f1692677ac50a4d092db95a029067c0b603ff93dd001702018d168c098d16928a8f830382038b028e168d098e166104f8520161047852888d8303820389028c168b098c166104b852016104385201858385038284038882676d83f4220097e9f8028267ec5e8fcb35addd0a02018c168b098c166104d85267eb54f967aff936ec02906728cf337b40692bc90201891688098916610458520191018082016104185203028316820983166104985284678cfe3a74a0b34b90611910518801611950516119905188016119d0516119f051611930518581019503876119705186810196038983678ed3c7d44d83c054028267dc919eae8864c41f02018d168c098d1692676d30cf5974be84b602906718f93e1d94e9071602018b168a098b166119b0518581019503898486038b836740314fd39244f2160282675f07050332c2b24602018f168e098f169267ca41aad63236e95402906797adb23d33e887b902018d168c098d16928a8f830382038b028e168d098e166103f8520161037852888d8303820389028c168b098c166103b85201610338520185838503828403888267ccd848786d8a79c2028267aea405a420fcfefc02018c168b098c166103d85267629a6dd640b4889f029067cba1fae775e7b2ff0201891688098916610358520191018082016103185203028316820983166103985284671eb51b09581ffd4e610f20518801610f6051610fa05188016118d0516118f051610f4051858101950387610f805186810196038983676d8e7ec4942788b802826753b76b335e01218b02018d168c098d16926778a9f38b8efcb00d0290673473145c30e3887f02018b168a098b16610fc0518581019503898486038b836791f62a66ad5690480282679ec5761ffd130cc802018f168e098f1692673b223617416432880290678d3d643e94dcc20502018d168c098d16928a8f830382038b028e168d098e166102f8520161027852888d8303820389028c168b098c166102b852016102385201858385038284038882677c1da06fe0b75613028267990b69a8534187ba02018c168b098c166102d85267b50984f72ac0c9db029067d360fc98641fdf2e020189168809891661025852019101808201610218520302831682098316610298528467eef89a48a0f3b3aa610e20518801610e6051610ea0518801610ee051610f0051610e4051858101950387610e80518681019603898367e3a10e7c5cfa4dd80282670c0a4a7a8a0d965002018d168c098d16926789c598528971bf5b029067eefd4f75e2d9d2ad02018b168a098b16610ec0518581019503898486038b836794e3a1bea866a457028267de894a9592cf90bd02018f168e098f1692679e7b5b99efc4c550029067588163a7e73284d102018d168c098d16928a8f830382038b028e168d098e166101f8520161017852888d8303820389028c168b098c166101b852016101385201858385038284038882676ba99d9010c91a230282670d42eaa02233548f02018c168b098c166101d8526713a17034ca5232f70290676d83f4220097e9f802018916880989169f500191018082019f5003028316820983169c50849067254dc526ae2142f39392610d20518801610d6051610da0518801610de051610e0051610d4051858101950388610d805186810196038a8367be23655d10796c390282676308a96447bf2f3b02018a168b098c169267c73aef2d55770b1602906799ca1d53c0b58de10201881689098a16610dc05185810195038a8486038c8367c0b603ff93dd00170282677ac50a4d092db95a02018c168d098e169267c75efc304e1b2e2e029067a6e2053388d7d6e302018a168b098c16928b8f830382038f028b168c098d169f50019e50898d830382038d0289168a098b169c50019e50018683850382840389826728cf337b40692bc902826714ab06985006d915020189168a098b169f5067a9fd5200857d664d029067ba3ce5c4f7725aa602018616870988169e50019101818103910195021609168b80820391016103985161059851610498517ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe000000006106985161029851858103950161079851858501818401838a0381830380820167668cf871024fb1e802880191670200200400c0280902820161029852670200200400c02808020161069852019203888101980396018181017f86635e06a0d5185080859ea9cc040ba799a9a75b4ecc021507d6dc92000000000167ff00000200801c07026098520367016d1f44f6ff35e0020161049852038181019103808303671ffbffbff7fe7fb00282850167525c176120194411027ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe0000000001936603fffff7fdff9002810191673ffbff7fe7fafef00201936707fa4b82ec2403280283038082016101985203610798526763421cc0abf17b0702018082016103985203610598528980820391016103185161051851610418517ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe000000006106185161021851858103950161071851858501818401838a0381830380820167668cf871024fb1e802880191670200200400c0280902820161021852670200200400c02808020161061852019203888101980396018181017f86635e0648eb17a080859ea9741a0af799a9a75af6e2016507d6dc91a815ff500167ff00000200801c07026018520367016d1f44f6ff35e0020161041852038181019103808303671ffbffbff7fe7fb00282850167525c176120194411027ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe0000000001936603fffff7fdff9002810191673ffbff7fe7fafef00201936707fa4b82ec2403280283038082016101185203610718526763421cc0abf17b0702018082016103185203610518526101b85180820391016103b8516105b8516104b8517ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe000000006106b8516102b85185810395016107b851858501818401838a0381830380820167668cf871024fb1e802880191670200200400c028090282016102b852670200200400c0280802016106b852019203888101980396018181017f86635e06a0d5185080859ea9cc040ba799a9a75b4ecc021507d6dc92000000000167ff00000200801c070260b8520367016d1f44f6ff35e002016104b852038181019103808303671ffbffbff7fe7fb00282850167525c176120194411027ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe0000000001936603fffff7fdff9002810191673ffbff7fe7fafef00201936707fa4b82ec2403280283038082016101b852036107b8526763421cc0abf17b0702018082016103b852036105b8526101f85180820391016103f8516105f8516104f8517ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe000000006106f8516102f85185810395016107f851858501818401838a0381830380820167668cf871024fb1e802880191670200200400c028090282016102f852670200200400c0280802016106f852019203888101980396018181017f86635e06a0d5185080859ea9cc040ba799a9a75b4ecc021507d6dc92000000000167ff00000200801c070260f8520367016d1f44f6ff35e002016104f852038181019103808303671ffbffbff7fe7fb00282850167525c176120194411027ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe0000000001936603fffff7fdff9002810191673ffbff7fe7fafef00201936707fa4b82ec2403280283038082016101f852036107f8526763421cc0abf17b0702018082016103f852036105f8526101785180820391016103785161057851610478517ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe000000006106785161027851858103950161077851858501818401838a0381830380820167668cf871024fb1e802880191670200200400c0280902820161027852670200200400c02808020161067852019203888101980396018181017f86635e06a0d5185080859ea9cc040ba799a9a75b4ecc021507d6dc92000000000167ff00000200801c07026078520367016d1f44f6ff35e0020161047852038181019103808303671ffbffbff7fe7fb00282850167525c176120194411027ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe0000000001936603fffff7fdff9002810191673ffbff7fe7fafef00201936707fa4b82ec2403280283038082016101785203610778526763421cc0abf17b0702018082016103785203610578526101d85180820391016103d8516105d8516104d8517ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe000000006106d8516102d85185810395016107d851858501818401838a0381830380820167668cf871024fb1e802880191670200200400c028090282016102d852670200200400c0280802016106d852019203888101980396018181017f86635e06a0d5185080859ea9cc040ba799a9a75b4ecc021507d6dc92000000000167ff00000200801c070260d8520367016d1f44f6ff35e002016104d852038181019103808303671ffbffbff7fe7fb00282850167525c176120194411027ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe0000000001936603fffff7fdff9002810191673ffbff7fe7fafef00201936707fa4b82ec2403280283038082016101d852036107d8526763421cc0abf17b0702018082016103d852036105d8526101385180820391016103385161053851610438517ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe000000006106385161023851858103950161073851858501818401838a0381830380820167668cf871024fb1e802880191670200200400c0280902820161023852670200200400c02808020161063852019203888101980396018181017f86635e06a0d5185080859ea9cc040ba799a9a75b4ecc021507d6dc92000000000167ff00000200801c07026038520367016d1f44f6ff35e0020161043852038181019103808303671ffbffbff7fe7fb00282850167525c176120194411027ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe0000000001936603fffff7fdff9002810191673ffbff7fe7fafef00201936707fa4b82ec2403280283038082016101385203610738526763421cc0abf17b07020180820161033852036105385281810391016103585161055851610458517ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe000000006106585161025851858103950161075851858501818401838a0381830380820167668cf871024fb1e802880191670200200400c0280902820161025852670200200400c02808020161065852019203888101980396018181017f86635e06a0d5185080859ea9cc040ba799a9a75b4ecc021507d6dc92000000000167ff00000200801c07026058520367016d1f44f6ff35e0020161045852038181019103808303671ffbffbff7fe7fb00282850167525c176120194411027ffffffffe00000000fffffffe00000000fffffffe00000000fffffffe0000000001936603fffff7fdff9002810191673ffbff7fe7fafef00201936707fa4b82ec2403280283038082016101585203610758526763421cc0abf17b0702018082016103585203610558526108185180607f1c81186faaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa166f80000000000000000000000000000001021880603e1c811877cccccccccccccccc0000000000000000cccccccccccccccc16674000000000000001021880601c1c81187bf0f0f0f000000000f0f0f0f000000000f0f0f0f000000000f0f0f0f016631000000102188060081c81187eff00ff00ff000000ff00ff00ff000000ff00ff00ff000000ff00ff00ff00001661010102188060181c811879ffff000000000000ffff000000000000ffff000000000000ffff16630100000102188060281c81187aff00ff0000000000ff00ff0000000000ff00ff0000000000ff00ff16650100000000010218710800000000000020000000000000000000007378000078000000006000006000000000000000007b800000000000000008000000000000200000000000000000000200007b7e00007e0000000006000006000000001e00001e000000007e00007e797e7e0000000000007e7e0000000000007e7e0000000000007e7e7f28282828282828282828282828282828282828282828282828282828282828287f01010101010101010101010101010101010101010101010101010101010101017f7f000000000000007f000000000000007f000000000000007f000000000000007e7f000000000000007f000000000000007f000000000000007f0000000000007d7f000000000000007f000000000000007f000000000000007f00000000007c7f000000000000007f000000000000007f000000000000007f000000007bffffffff00000000ffffffff00000000ffffffff00000000ffffffff60145181166358000000028516603451821660580283160160745182166158000284160160b4518216625800000285160160201c605451821660580283160160945182166158000284160160d451821663580000000286160160f451821662580000028516018d871618860180880160071c871660580218808a168b02818d168e02185f5260081c808a168b02818d168e021860065260081c808a168b02818d168e0218600c5260201c88166201000102808a168b02908c168d02186012526101145181166358000000028516610134518216605802831601610174518216615800028416016101b4518216625800000285160160201c610154518216605802831601610194518216615800028416016101d45182166358000000028616016101f451821662580000028516018d60041c871618860180880160071c871660580218808a168b02818d168e021860185260081c808a168b02818d168e0218601e5260081c808a168b02818d168e021860245260201c88166201000102808a168b02908c168d0218602a526102145181166358000000028516610234518216605802831601610274518216615800028416016102b4518216625800000285160160201c610254518216605802831601610294518216615800028416016102d45182166358000000028616016102f451821662580000028516018d60021c871618860180880160071c871660580218808a168b02818d168e021860305260081c808a168b02818d168e021860365260081c808a168b02818d168e0218603c5260201c88166201000102808a168b02908c168d02186042526103145181166358000000028516610334518216605802831601610374518216615800028416016103b4518216625800000285160160201c610354518216605802831601610394518216615800028416016103d45182166358000000028616016103f451821662580000028516018d60061c871618860180880160071c871660580218808a168b02818d168e021860485260081c808a168b02818d168e0218604e5260081c808a168b02818d168e021860545260201c88166201000102808a168b02908c168d0218605a526104145181166358000000028516610434518216605802831601610474518216615800028416016104b4518216625800000285160160201c610454518216605802831601610494518216615800028416016104d45182166358000000028616016104f451821662580000028516018d60011c871618860180880160071c871660580218808a168b02818d168e021860605260081c808a168b02818d168e021860665260081c808a168b02818d168e0218606c5260201c88166201000102808a168b02908c168d02186072526105145181166358000000028516610534518216605802831601610574518216615800028416016105b4518216625800000285160160201c610554518216605802831601610594518216615800028416016105d45182166358000000028616016105f451821662580000028516018d60051c871618860180880160071c871660580218808a168b02818d168e021860785260081c808a168b02818d168e0218607e5260081c808a168b02818d168e021860845260201c88166201000102808a168b02908c168d0218608a526106145181166358000000028516610634518216605802831601610674518216615800028416016106b4518216625800000285160160201c610654518216605802831601610694518216615800028416016106d45182166358000000028616016106f451821662580000028516018d60031c871618860180880160071c871660580218808a168b02818d168e021860905260081c808a168b02818d168e021860965260081c808a168b02818d168e0218609c5260201c88166201000102808a168b02908c168d021860a2526107145181166358000000028516610734518216605802831601610774518216615800028416016107b4518216625800000285160160201c610754518216605802831601610794518216615800028416016107d45182166358000000028616016107f451821662580000028516018d60071c871618860180880160071c871660580218808a168b02818d168e021860a85260081c808a168b02818d168e021860ae5260081c808a168b02818d168e021860b45260201c88166201000102808a168b02908c168d021860ba529f56")
  verbatim_0i_0o(hex"5b63c0ffee0750")
 }

            {
                /// @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..."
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
                        /// @src 15:6131:6405  "assembly (\"memory-safe\") {..."
                        if xor(value4, 2420)
                        {
                            mstore(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0, /** @src 15:6131:6405  "assembly (\"memory-safe\") {..." */ 0xffffffff)
                            mstore(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 32, 0)
                            /// @src 15:6131:6405  "assembly (\"memory-safe\") {..."
                            return(28, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 32)
                        }
                        /// @src 15:6424:6426  "pk"
                        fun_validate(value0, value1)
                        /// @src 15:6626:6995  "assembly (\"memory-safe\") {..."
                        mstore(13696, 98)
                        mstore(13792, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0)
                        /// @src 15:6626:6995  "assembly (\"memory-safe\") {..."
                        mstore(13794, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ calldataload(36))
                        /// @src 15:6626:6995  "assembly (\"memory-safe\") {..."
                        mstore(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 64, /** @src 15:6626:6995  "assembly (\"memory-safe\") {..." */ 13826)
                        mstore(2272, /** @src 15:6465:6493  "ISigVerifier.verify.selector" */ 0x024ad31800000000000000000000000000000000000000000000000000000000)
                        /// @src 15:6626:6995  "assembly (\"memory-safe\") {..."
                        mstore(2304, 0xffffffff00000000000000000000000000000000000000000000000000000000)
                        /// @src 15:7135:7382  "assembly (\"memory-safe\") {..."
                        mstore(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0, /** @src 15:7135:7382  "assembly (\"memory-safe\") {..." */ shl(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 224, /** @src 15:7135:7382  "assembly (\"memory-safe\") {..." */ xor(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0xffffffff, /** @src 15:7135:7382  "assembly (\"memory-safe\") {..." */ mul(iszero(iszero(/** @ast-id 412 */ /** @ast-id 412 */ fun_verifyTranscript(/** @src 15:7021:7061  "_verifyTranscript(transcript, signature)" */ value3))), /** @src 15:7135:7382  "assembly (\"memory-safe\") {..." */ 0xfdb52ce7))))
                        return(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0, 32)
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
                        /// @src 15:4649:4827  "assembly (\"memory-safe\") {..."
                        if xor(value5, 2420)
                        {
                            mstore(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0, 0x4be6321b)
                            /// @src 15:4649:4827  "assembly (\"memory-safe\") {..."
                            revert(28, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 4)
                        }
                        /// @src 15:4846:4848  "pk"
                        fun_validate(value0_1, value1_1)
                        /// @src 15:5050:5746  "assembly (\"memory-safe\") {..."
                        if gt(value7, 255)
                        {
                            mstore(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0, 0xccd79ec5)
                            /// @src 15:5050:5746  "assembly (\"memory-safe\") {..."
                            revert(28, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 4)
                        }
                        /// @src 15:5050:5746  "assembly (\"memory-safe\") {..."
                        mstore(13792, shl(240, value7))
                        calldatacopy(13794, value6, value7)
                        calldatacopy(add(13794, value7), value2, value3_1)
                        let _1 := add(value7, value3_1)
                        mstore(13696, add(66, _1))
                        mstore(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 64, /** @src 15:5050:5746  "assembly (\"memory-safe\") {..." */ add(_1, 13794))
                        mstore(2272, 1)
                        mstore(2304, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0)
                        /// @src 15:5822:6006  "assembly (\"memory-safe\") {..."
                        mstore(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0, /** @src 15:5822:6006  "assembly (\"memory-safe\") {..." */ iszero(iszero(/** @ast-id 412 */ /** @ast-id 412 */ fun_verifyTranscript(/** @src 15:5772:5812  "_verifyTranscript(transcript, signature)" */ value4_1))))
                        /// @src 15:5822:6006  "assembly (\"memory-safe\") {..."
                        return(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0, 32)
                    }
                    case 0x218ebfa3 {
                        if callvalue() { revert(0, 0) }
                        if slt(add(calldatasize(), 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc), 32) { revert(0, 0) }
                        let offset_6 := calldataload(4)
                        if gt(offset_6, 0xffffffffffffffff) { revert(0, 0) }
                        let value0_2, value1_2 := abi_decode_bytes_calldata(add(4, offset_6), calldatasize())
                        /// @src 15:4372:4386  "BadKeyLength()"
                        mstore(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0, /** @src 15:4372:4386  "BadKeyLength()" */ 0x75c73d00000000000000000000000000000000000000000000000000000000)
                        revert(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0, 4)
                    }
                    case 0xac7e2e2d {
                        if callvalue() { revert(0, 0) }
                        if slt(add(calldatasize(), 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffc), 0) { revert(0, 0) }
                        let memPos := mload(64)
                        mstore(memPos, and(/** @src 15:2748:2784  "address public immutable f1600Helper" */ loadimmutable("75"), /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0xffffffffffffffffffffffffffffffffffffffff))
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
            /// @ast-id 340 @src 15:7395:7822  "function _validate(bytes calldata pk) private view {..."
            function fun_validate(var_pk_offset, var_pk_length)
            {
                /// @src 15:7593:7763  "assembly (\"memory-safe\") {..."
                if xor(extcodehash(/** @src 15:7473:7484  "f1600Helper" */ loadimmutable("75")), /** @src 15:7511:7525  "selectedHash44" */ loadimmutable("72"))
                /// @src 15:7593:7763  "assembly (\"memory-safe\") {..."
                {
                    mstore(0, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0x49b2b89a)
                    /// @src 15:7593:7763  "assembly (\"memory-safe\") {..."
                    revert(28, 4)
                }
                /// @src 15:7773:7815  "if (pk.length != 0) revert BadPubKeyBlob()"
                if /** @src 15:7777:7791  "pk.length != 0" */ iszero(iszero(var_pk_length))
                /// @src 15:7773:7815  "if (pk.length != 0) revert BadPubKeyBlob()"
                {
                    /// @src 15:7800:7815  "BadPubKeyBlob()"
                    mstore(/** @src 15:7790:7791  "0" */ 0x00, /** @src 15:7800:7815  "BadPubKeyBlob()" */ 0x222dc00300000000000000000000000000000000000000000000000000000000)
                    revert(/** @src 15:7790:7791  "0" */ 0x00, /** @src 15:7800:7815  "BadPubKeyBlob()" */ 4)
                }
            }
            /// @src 15:8484:11647  "assembly (\"memory-safe\") {..."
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
            function usr$decode(usr$src, usr$kernel) -> usr$ptr
            {
                calldatacopy(3200, add(usr$src, 2304), 116)
                mstore(3200, 0xface650100000000000000000000000000000000000000000000000000000000)
                let usr$success := staticcall(gas(), usr$kernel, 3200, 116, 3200, 128)
                let usr$status := mul(usr$success, returndatasize())
                if xor(usr$status, 128)
                {
                    usr$verifyMarker(usr$status)
                    leave
                }
                calldatacopy(7776, usr$src, 2336)
                mstore(7774, 0xface6501)
                let usr$success_1 := staticcall(gas(), usr$kernel, 7802, 582, 3328, 2048)
                let usr$status_1 := mul(usr$success_1, returndatasize())
                if xor(usr$status_1, 2048)
                {
                    usr$verifyMarker(usr$status_1)
                    leave
                }
                mstore(8350, 0xface6501)
                let usr$success_2 := staticcall(gas(), usr$kernel, 8378, 582, 5376, 2048)
                let usr$status_2 := mul(usr$success_2, returndatasize())
                if xor(usr$status_2, 2048)
                {
                    usr$verifyMarker(usr$status_2)
                    leave
                }
                mstore(8926, 0xface6501)
                let usr$success_3 := staticcall(gas(), usr$kernel, 8954, 582, 7424, 2048)
                let usr$status_3 := mul(usr$success_3, returndatasize())
                if xor(usr$status_3, 2048)
                {
                    usr$verifyMarker(usr$status_3)
                    leave
                }
                mstore(9502, 0xface6501)
                let usr$success_4 := staticcall(gas(), usr$kernel, 9530, 582, 9472, 2048)
                let usr$status_4 := mul(usr$success_4, returndatasize())
                if xor(usr$status_4, 2048)
                {
                    usr$verifyMarker(usr$status_4)
                    leave
                }
                mstore(64, 24032)
                calldatacopy(11552, usr$src, 32)
                mstore(11520, 32)
                usr$ptr := 11520
            }
            /// @ast-id 412 @src 15:7828:13499  "function _verifyTranscript(bytes memory transcript, bytes calldata signature)..."
            function fun_verifyTranscript(var_signature_offset) -> var
            {
                /// @src 15:8397:8404  "bool ok"
                let var_ok := /** @src -1:-1:-1 */ 0
                /// @src 15:8431:8442  "f1600Helper"
                let _1 := loadimmutable("75")
                /// @src 15:8465:8474  "forward44"
                let _2 := loadimmutable("79")
                /// @src 15:8484:11647  "assembly (\"memory-safe\") {..."
                let var_slot := usr$decode(var_signature_offset, _2)
                /// @src 15:11656:11683  "if (slot == 0) return false"
                if /** @src 15:11660:11669  "slot == 0" */ iszero(var_slot)
                /// @src 15:11656:11683  "if (slot == 0) return false"
                {
                    /// @src 15:11671:11683  "return false"
                    var := /** @src -1:-1:-1 */ 0
                    /// @src 15:11671:11683  "return false"
                    leave
                }
                /// @src 15:11778:12111  "assembly (\"memory-safe\") {..."
                let usr$root := sload(/** @src -1:-1:-1 */ 0)
                /// @src 15:11778:12111  "assembly (\"memory-safe\") {..."
                if iszero(eq(extcodesize(usr$root), 18026))
                {
                    mstore(/** @src -1:-1:-1 */ 0, /** @src 15:11778:12111  "assembly (\"memory-safe\") {..." */ 0x914d75c0)
                    revert(28, 4)
                }
                mstore(2336, usr$root)
                extcodecopy(usr$root, 2368, 17898, 128)
                mcopy(13728, 2432, 64)
                /// @src 15:12270:12287  "transcript.length"
                let expr := /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ mload(/** @src 15:6626:6995  "assembly (\"memory-safe\") {..." */ 13696)
                /// @src 15:12266:12777  "if (transcript.length == 800) {..."
                switch /** @src 15:12270:12294  "transcript.length == 800" */ eq(expr, /** @src 15:12291:12294  "800" */ 0x0320)
                case /** @src 15:12266:12777  "if (transcript.length == 800) {..." */ 0 {
                    /// @src 15:12467:12767  "assembly (\"memory-safe\") {..."
                    var_ok := staticcall(gas(), _1, /** @src 15:11778:12111  "assembly (\"memory-safe\") {..." */ 13728, /** @src 15:12467:12767  "assembly (\"memory-safe\") {..." */ expr, /** @src 15:8484:11647  "assembly (\"memory-safe\") {..." */ 2496, /** @src 15:11778:12111  "assembly (\"memory-safe\") {..." */ 64)
                    /// @src 15:12467:12767  "assembly (\"memory-safe\") {..."
                    if iszero(and(var_ok, eq(returndatasize(), 136)))
                    {
                        mstore(/** @src -1:-1:-1 */ 0, /** @src 15:12467:12767  "assembly (\"memory-safe\") {..." */ 0x914d75c0)
                        revert(28, 4)
                    }
                }
                default /// @src 15:12266:12777  "if (transcript.length == 800) {..."
                {
                    /// @src 11:3959:3980  "uint256[25] memory st"
                    let zero_array_uint256_mpos := /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ allocate_and_zero_memory_array_array_uint256()
                    /// @src 11:4012:4018  "helper"
                    fun_absorbCompact(zero_array_uint256_mpos, /** @src 15:6626:6995  "assembly (\"memory-safe\") {..." */ 13696, /** @src 11:4012:4018  "helper" */ _1)
                    /// @ast-id 3256 @src 11:4199:4822  "function _squeezePrefixCompact(uint256[25] memory st, uint256 outPtr, uint256 off) pure {..."
                    let /// @ast-id 3256
                    var_off := /** @src 15:11778:12111  "assembly (\"memory-safe\") {..." */ 32
                    /// @src 11:4313:4814  "for (;; off = (off - 1) & ~uint256(31)) {..."
                    for { }
                    /** @src 11:4334:4335  "1" */ 0x01
                    /// @src 11:4313:4814  "for (;; off = (off - 1) & ~uint256(31)) {..."
                    {
                        /// @src 11:4321:4351  "off = (off - 1) & ~uint256(31)"
                        var_off := /** @src 11:4327:4351  "(off - 1) & ~uint256(31)" */ and(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ add(/** @src 11:4328:4335  "off - 1" */ var_off, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ not(0)), /** @src 11:4339:4351  "~uint256(31)" */ 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0)
                    }
                    /// @src 11:4321:4351  "off = (off - 1) & ~uint256(31)"
                    {
                        /// @src 11:4390:4662  "assembly (\"memory-safe\") {..."
                        let usr$s := add(zero_array_uint256_mpos, shl(2, var_off))
                        /// @src 11:4715:4771  "assembly (\"memory-safe\") { mstore(add(outPtr, off), w) }"
                        mstore(add(/** @src 15:8484:11647  "assembly (\"memory-safe\") {..." */ 2496, /** @src 11:4715:4771  "assembly (\"memory-safe\") { mstore(add(outPtr, off), w) }" */ var_off), /** @src 11:4679:4701  "_reverseFourCompact(w)" */ fun_reverseFourCompact(/** @src 11:4390:4662  "assembly (\"memory-safe\") {..." */ or(or(shl(192, mload(usr$s)), shl(128, mload(add(usr$s, /** @src 15:11778:12111  "assembly (\"memory-safe\") {..." */ 32)))), /** @src 11:4390:4662  "assembly (\"memory-safe\") {..." */ or(shl(64, mload(add(usr$s, 64))), mload(add(usr$s, 96))))))
                        /// @src 11:4784:4803  "if (off == 0) break"
                        if /** @src 11:4788:4796  "off == 0" */ iszero(var_off)
                        /// @src 11:4784:4803  "if (off == 0) break"
                        {
                            /// @src 11:4798:4803  "break"
                            break
                        }
                    }
                }
                /// @src 15:12801:12845  "_prepareChallenge44(slot, challenge, helper)"
                let var_size := /** @src -1:-1:-1 */ 0
                /// @src 6:594:604  "size = 128"
                var_size := /** @src 15:11778:12111  "assembly (\"memory-safe\") {..." */ 128
                /// @src 6:623:634  "bool refill"
                let var_refill := /** @src -1:-1:-1 */ 0
                /// @src 6:623:634  "bool refill"
                var_refill := /** @src -1:-1:-1 */ 0
                /// @src 6:640:4923  "assembly (\"memory-safe\") {..."
                let usr$p := add(var_slot, 1848)
                let var_ok_1 := staticcall(gas(), _1, add(var_slot, /** @src 15:11778:12111  "assembly (\"memory-safe\") {..." */ 32), 32, /** @src 6:640:4923  "assembly (\"memory-safe\") {..." */ usr$p, 136)
                let var_ok_2 := and(var_ok_1, eq(returndatasize(), 136))
                if var_ok_2
                {
                    calldatacopy(add(var_slot, 1984), calldatasize(), /** @src 15:11778:12111  "assembly (\"memory-safe\") {..." */ 64)
                    /// @src 6:640:4923  "assembly (\"memory-safe\") {..."
                    let usr$signWord := mload(usr$p)
                    let usr$samples, usr$next := usr$filterDraws(add(var_slot, 1856))
                    mstore(add(var_slot, 2048), add(xor(usr$samples, 0x0303030303030303030303030303030303030303030303030303030303030303), 0x0404040404040404040404040404040404040404040404040000000000000000))
                    mstore(add(var_slot, 2080), and(or(or(mul(byte(/** @src -1:-1:-1 */ 0, /** @src 6:640:4923  "assembly (\"memory-safe\") {..." */ usr$signWord), 0x0804020100804020100000000000000000000000000000000000000000000000), mul(byte(1, usr$signWord), 0x080402010080402010000000000000000000000000000000)), mul(byte(2, usr$signWord), 0x08040201008040201000000000000000)), 0x0808080808080808080808080808080808080808080808080000000000000000))
                    let usr$samples_1, usr$next_1 := usr$filterDraws_3014(add(usr$next, 24))
                    mstore(add(var_slot, 2112), add(xor(usr$samples_1, 0x0303030303030303030303030303030303030303030303030303030303030303), 0x0404040404040404040404000000000000000000000000000000000000000000))
                    mstore(add(var_slot, 2144), and(or(mul(byte(3, usr$signWord), 0x0804020100804020100000000000000000000000000000000000000000000000), mul(byte(4, usr$signWord), 0x080402010080402010000000000000000000000000000000)), 0x0808080808080808080808080808080800000000000000000000000000000000))
                    var_refill := gt(usr$next_1, add(var_slot, 1969))
                }
                /// @src 6:4980:5099  "assembly (\"memory-safe\") {..."
                if iszero(var_ok_2)
                {
                    mstore(/** @src -1:-1:-1 */ 0, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0x914d75c0)
                    /// @src 6:4980:5099  "assembly (\"memory-safe\") {..."
                    revert(28, 4)
                }
                /// @src 6:5104:5335  "if (refill) {..."
                if var_refill
                {
                    /// @src 6:5126:5137  "size = 2048"
                    var_size := /** @src 6:5133:5137  "2048" */ 0x0800
                    /// @src 6:5178:5279  "assembly (\"memory-safe\") {..."
                    let var_cNtt_mpos := add(var_slot, 2016)
                    mstore(var_cNtt_mpos, /** @src 15:11778:12111  "assembly (\"memory-safe\") {..." */ 64)
                    /// @src 6:5288:5328  "_refillBall(challenge, 39, helper, cNtt)"
                    fun_refillBall(var_slot, _1, var_cNtt_mpos)
                }
                /// @src 15:12855:13176  "assembly (\"memory-safe\") {..."
                let _3 := add(var_slot, 2016)
                mstore(_3, 0xface650100000000000000000000000000000000000000000000000000000000)
                let var_ok_3 := staticcall(gas(), _2, _3, add(var_size, /** @src 15:11778:12111  "assembly (\"memory-safe\") {..." */ 32), /** @src 15:12855:13176  "assembly (\"memory-safe\") {..." */ var_slot, 2048)
                if iszero(and(var_ok_3, eq(returndatasize(), 2048)))
                {
                    mstore(/** @src -1:-1:-1 */ 0, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0x914d75c0)
                    /// @src 15:12855:13176  "assembly (\"memory-safe\") {..."
                    revert(28, 4)
                }
                /// @src 15:13226:13493  "assembly (\"memory-safe\") {..."
                mstore(2144, /** @src 15:13208:13216  "terminal" */ loadimmutable("77"))
                /// @src 15:13226:13493  "assembly (\"memory-safe\") {..."
                mstore(2176, _1)
                mstore(2208, calldataload(var_signature_offset))
                verbatim_0i_0o(hex"6133d356")
 invalid()
            }
            /// @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..."
            function allocate_and_zero_memory_array_array_uint256() -> memPtr
            {
                let size := /** @src -1:-1:-1 */ 0
                /// @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..."
                if gt(25, 0xffffffffffffffff)
                {
                    mstore(/** @src -1:-1:-1 */ 0, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 35408467139433450592217433187231851964531694900788300625387963629091585785856)
                    mstore(4, 0x41)
                    revert(/** @src -1:-1:-1 */ 0, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0x24)
                }
                size := shl(5, 25)
                let memPtr_1 := mload(64)
                let newFreePtr := add(memPtr_1, and(add(size, 31), 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0))
                if or(gt(newFreePtr, 0xffffffffffffffff), lt(newFreePtr, memPtr_1))
                {
                    mstore(/** @src -1:-1:-1 */ 0, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 35408467139433450592217433187231851964531694900788300625387963629091585785856)
                    mstore(4, 0x41)
                    revert(/** @src -1:-1:-1 */ 0, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0x24)
                }
                mstore(64, newFreePtr)
                memPtr := memPtr_1
                let size_1 := /** @src -1:-1:-1 */ 0
                /// @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..."
                if gt(25, 0xffffffffffffffff)
                {
                    mstore(/** @src -1:-1:-1 */ 0, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 35408467139433450592217433187231851964531694900788300625387963629091585785856)
                    mstore(4, 0x41)
                    revert(/** @src -1:-1:-1 */ 0, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0x24)
                }
                size_1 := size
                calldatacopy(memPtr_1, calldatasize(), size)
            }
            /// @src 6:640:4923  "assembly (\"memory-safe\") {..."
            function usr$filterDraws(usr$start) -> usr$window, usr$cursor
            {
                usr$cursor := usr$start
                usr$window := mload(usr$start)
                for { } 1 { }
                {
                    let usr$rejected := and(0x8080808080808080808080808080808080808080808080808080808080808080, and(usr$window, sub(0xd9dadbdcdddedfe0e1e2e3e4e5e6e7e8e9eaebecedeeeff0ffffffffffffffff, usr$window)))
                    if iszero(usr$rejected) { leave }
                    mstore(usr$cursor, usr$window)
                    usr$cursor := add(1, usr$cursor)
                    usr$window := xor(usr$window, and(xor(usr$window, mload(usr$cursor)), xor(usr$rejected, add(usr$rejected, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ not(0)))))
                    /// @src 6:640:4923  "assembly (\"memory-safe\") {..."
                    let usr$rejected_1 := and(0x8080808080808080808080808080808080808080808080808080808080808080, and(usr$window, sub(0xd9dadbdcdddedfe0e1e2e3e4e5e6e7e8e9eaebecedeeeff0ffffffffffffffff, usr$window)))
                    if iszero(usr$rejected_1) { leave }
                    mstore(usr$cursor, usr$window)
                    usr$cursor := add(1, usr$cursor)
                    usr$window := xor(usr$window, and(xor(usr$window, mload(usr$cursor)), xor(usr$rejected_1, add(usr$rejected_1, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ not(0)))))
                }
            }
            /// @src 6:640:4923  "assembly (\"memory-safe\") {..."
            function usr$filterDraws_3014(usr$start) -> usr$window, usr$cursor
            {
                usr$cursor := usr$start
                usr$window := mload(usr$start)
                for { } 1 { }
                {
                    let usr$rejected := and(0x8080808080808080808080808080808080808080808080808080808080808080, and(usr$window, sub(0xf1f2f3f4f5f6f7f8f9fafbfcfdfeffffffffffffffffffffffffffffffffffff, usr$window)))
                    if iszero(usr$rejected) { leave }
                    mstore(usr$cursor, usr$window)
                    usr$cursor := add(1, usr$cursor)
                    usr$window := xor(usr$window, and(xor(usr$window, mload(usr$cursor)), xor(usr$rejected, add(usr$rejected, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ not(0)))))
                    /// @src 6:640:4923  "assembly (\"memory-safe\") {..."
                    let usr$rejected_1 := and(0x8080808080808080808080808080808080808080808080808080808080808080, and(usr$window, sub(0xf1f2f3f4f5f6f7f8f9fafbfcfdfeffffffffffffffffffffffffffffffffffff, usr$window)))
                    if iszero(usr$rejected_1) { leave }
                    mstore(usr$cursor, usr$window)
                    usr$cursor := add(1, usr$cursor)
                    usr$window := xor(usr$window, and(xor(usr$window, mload(usr$cursor)), xor(usr$rejected_1, add(usr$rejected_1, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ not(0)))))
                }
            }
            /// @ast-id 3312 @src 11:4972:5948  "function _absorbCompact(uint256[25] memory st, bytes memory input, address helper) view {..."
            function fun_absorbCompact(var_st_mpos, var_input_mpos, var_helper)
            {
                /// @src 11:5214:5225  "uint256 ptr"
                let var_ptr := /** @src -1:-1:-1 */ 0
                /// @src 11:5231:5257  "uint256 len = input.length"
                let var_len := /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ mload(/** @src 11:5245:5257  "input.length" */ var_input_mpos)
                /// @src 11:5263:5325  "assembly (\"memory-safe\") {..."
                var_ptr := add(var_input_mpos, 32)
                /// @src 11:5350:5940  "while (true) {..."
                for { }
                /** @src 11:5357:5361  "true" */ 0x01
                /// @src 11:5350:5940  "while (true) {..."
                { }
                {
                    /// @src 11:5381:5390  "len < 136"
                    let expr := lt(var_len, /** @src 11:5387:5390  "136" */ 0x88)
                    /// @src 11:5377:5766  "if (len < 136) {..."
                    if expr
                    {
                        /// @src 11:5410:5752  "assembly (\"memory-safe\") {..."
                        let usr$dst := mload(0x40)
                        calldatacopy(usr$dst, calldatasize(), /** @src 11:5387:5390  "136" */ 0x88)
                        /// @src 11:5410:5752  "assembly (\"memory-safe\") {..."
                        mcopy(usr$dst, var_ptr, var_len)
                        mstore8(add(usr$dst, var_len), 0x1f)
                        let _1 := add(usr$dst, 104)
                        mstore(_1, xor(mload(_1), 0x80))
                        var_ptr := usr$dst
                    }
                    /// @src 11:5805:5808  "len"
                    fun_xorBlockCompact(var_st_mpos, var_ptr, var_len)
                    /// @src 11:5840:5846  "helper"
                    fun_f1600Fast170(var_st_mpos, var_helper)
                    /// @src 11:5861:5881  "if (len < 136) break"
                    if expr
                    {
                        /// @src 11:5876:5881  "break"
                        break
                    }
                    /// @src 11:5895:5905  "ptr += 136"
                    var_ptr := /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ add(/** @src 11:5895:5905  "ptr += 136" */ var_ptr, /** @src 11:5387:5390  "136" */ 0x88)
                    /// @src 11:5919:5929  "len -= 136"
                    var_len := /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ add(/** @src 11:5919:5929  "len -= 136" */ var_len, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff78)
                }
            }
            /// @ast-id 3684 @src 11:16309:18167  "function _refillBall(bytes memory seed, uint256 weight, address helper, uint256[] memory poly) view {..."
            function fun_refillBall(var_seed_mpos, var_helper, var_poly_mpos)
            {
                /// @src 11:16419:16452  "weight > 64 || seed.length == 800"
                let expr := /** @src 11:16419:16430  "weight > 64" */ 0
                /// @src 11:16419:16452  "weight > 64 || seed.length == 800"
                expr := /** @src 11:16434:16452  "seed.length == 800" */ eq(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ mload(/** @src 11:16434:16445  "seed.length" */ var_seed_mpos), /** @src 11:16449:16452  "800" */ 0x0320)
                /// @src 11:16415:16479  "if (weight > 64 || seed.length == 800) revert BatchUnsupported()"
                if expr
                {
                    /// @src 11:16461:16479  "BatchUnsupported()"
                    mstore(/** @src 11:16419:16430  "weight > 64" */ 0, /** @src 11:16461:16479  "BatchUnsupported()" */ 0x73f346d400000000000000000000000000000000000000000000000000000000)
                    revert(/** @src 11:16419:16430  "weight > 64" */ 0, /** @src 11:16461:16479  "BatchUnsupported()" */ 4)
                }
                /// @src 11:16485:16506  "uint256[25] memory st"
                let zero_array_uint256_memory_ptr_mpos := /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ allocate_and_zero_memory_array_array_uint256()
                /// @src 11:16537:16543  "helper"
                fun_absorbCompact(zero_array_uint256_memory_ptr_mpos, var_seed_mpos, var_helper)
                /// @src 11:16550:16559  "uint256 i"
                let var_i := /** @src 11:16419:16430  "weight > 64" */ 0
                /// @src 11:16565:16578  "uint256 signs"
                let var_signs := /** @src 11:16419:16430  "weight > 64" */ 0
                /// @src 11:16584:16595  "uint256 pos"
                let var_pos := /** @src 11:16419:16430  "weight > 64" */ 0
                /// @src 11:16632:16977  "assembly (\"memory-safe\") {..."
                let var_rate := add(var_poly_mpos, 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff58)
                let var_ok := staticcall(gas(), var_helper, add(var_seed_mpos, 32), mload(var_seed_mpos), var_rate, 136)
                let var_ok_1 := and(var_ok, eq(returndatasize(), 136))
                calldatacopy(add(var_poly_mpos, 32), calldatasize(), 2048)
                var_i := 217
                let var_signs_1 := mload(add(var_poly_mpos, 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff40))
                var_pos := add(var_poly_mpos, 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff60)
                /// @src 11:17034:17153  "assembly (\"memory-safe\") {..."
                if iszero(var_ok_1)
                {
                    mstore(/** @src 11:16419:16430  "weight > 64" */ 0, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0x914d75c0)
                    /// @src 11:17034:17153  "assembly (\"memory-safe\") {..."
                    revert(28, 4)
                }
                /// @src 11:17158:17197  "signs = _reverseLaneCompact(signs) << 3"
                var_signs := /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ and(shl(/** @src 11:17196:17197  "3" */ 0x03, /** @src 11:1476:1498  "_reverseFourCompact(w)" */ fun_reverseFourCompact(var_signs_1)), /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0x07fffffffffffffff8)
                /// @src 11:17203:18165  "while (true) {..."
                for { }
                /** @src 11:16419:16452  "weight > 64 || seed.length == 800" */ 1
                /// @src 11:17203:18165  "while (true) {..."
                { }
                {
                    /// @src 11:17226:18035  "assembly (\"memory-safe\") {..."
                    let usr$endRate := add(/** @src 11:16632:16977  "assembly (\"memory-safe\") {..." */ var_poly_mpos, /** @src 11:17226:18035  "assembly (\"memory-safe\") {..." */ 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0)
                    mstore(/** @src 11:16419:16430  "weight > 64" */ 0, /** @src 11:17226:18035  "assembly (\"memory-safe\") {..." */ 0x0100000000007fe00000000000000000000000000000000000)
                    for { }
                    lt(var_pos, usr$endRate)
                    {
                        var_pos := add(var_pos, /** @src 11:16419:16452  "weight > 64 || seed.length == 800" */ 1)
                    }
                    /// @src 11:17226:18035  "assembly (\"memory-safe\") {..."
                    {
                        let usr$j := byte(/** @src 11:16419:16430  "weight > 64" */ 0, /** @src 11:17226:18035  "assembly (\"memory-safe\") {..." */ mload(var_pos))
                        if iszero(gt(usr$j, var_i))
                        {
                            let usr$pj := add(add(var_poly_mpos, shl(/** @src 11:17196:17197  "3" */ 0x03, /** @src 11:17226:18035  "assembly (\"memory-safe\") {..." */ xor(usr$j, /** @src 11:17196:17197  "3" */ 0x03))), /** @src 11:16632:16977  "assembly (\"memory-safe\") {..." */ 32)
                            /// @src 11:17226:18035  "assembly (\"memory-safe\") {..."
                            mcopy(add(add(var_poly_mpos, shl(/** @src 11:17196:17197  "3" */ 0x03, /** @src 11:17226:18035  "assembly (\"memory-safe\") {..." */ xor(var_i, /** @src 11:17196:17197  "3" */ 0x03))), /** @src 11:16632:16977  "assembly (\"memory-safe\") {..." */ 32), /** @src 11:17226:18035  "assembly (\"memory-safe\") {..." */ usr$pj, /** @src 11:16632:16977  "assembly (\"memory-safe\") {..." */ 8)
                            /// @src 11:17226:18035  "assembly (\"memory-safe\") {..."
                            mcopy(usr$pj, and(var_signs, /** @src 11:16632:16977  "assembly (\"memory-safe\") {..." */ 8), 8)
                            /// @src 11:17226:18035  "assembly (\"memory-safe\") {..."
                            var_signs := shr(/** @src 11:16419:16452  "weight > 64 || seed.length == 800" */ 1, /** @src 11:17226:18035  "assembly (\"memory-safe\") {..." */ var_signs)
                            var_i := add(var_i, /** @src 11:16419:16452  "weight > 64 || seed.length == 800" */ 1)
                            /// @src 11:17226:18035  "assembly (\"memory-safe\") {..."
                            if eq(var_i, /** @src 11:16632:16977  "assembly (\"memory-safe\") {..." */ 256)
                            /// @src 11:17226:18035  "assembly (\"memory-safe\") {..."
                            { var_pos := usr$endRate }
                        }
                    }
                    /// @src 11:18044:18065  "if (i == 256) return;"
                    if /** @src 11:18048:18056  "i == 256" */ eq(var_i, /** @src 11:16632:16977  "assembly (\"memory-safe\") {..." */ 256)
                    /// @src 11:18044:18065  "if (i == 256) return;"
                    {
                        /// @src 11:18058:18065  "return;"
                        leave
                    }
                    /// @src 11:18091:18097  "helper"
                    fun_f1600Fast170(zero_array_uint256_memory_ptr_mpos, var_helper)
                    /// @ast-id 3256 @src 11:4199:4822  "function _squeezePrefixCompact(uint256[25] memory st, uint256 outPtr, uint256 off) pure {..."
                    let /// @ast-id 3256
                    var_off := /** @src 11:3661:3664  "104" */ 0x68
                    /// @src 11:4313:4814  "for (;; off = (off - 1) & ~uint256(31)) {..."
                    for { }
                    /** @src 11:16419:16452  "weight > 64 || seed.length == 800" */ 1
                    /// @src 11:4313:4814  "for (;; off = (off - 1) & ~uint256(31)) {..."
                    {
                        /// @src 11:4321:4351  "off = (off - 1) & ~uint256(31)"
                        var_off := /** @src 11:4327:4351  "(off - 1) & ~uint256(31)" */ and(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ add(/** @src 11:4328:4335  "off - 1" */ var_off, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ not(0)), /** @src 11:17226:18035  "assembly (\"memory-safe\") {..." */ 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0)
                    }
                    /// @src 11:4321:4351  "off = (off - 1) & ~uint256(31)"
                    {
                        /// @src 11:4390:4662  "assembly (\"memory-safe\") {..."
                        let usr$s := add(zero_array_uint256_memory_ptr_mpos, shl(2, var_off))
                        /// @src 11:4715:4771  "assembly (\"memory-safe\") { mstore(add(outPtr, off), w) }"
                        mstore(add(add(/** @src 11:16632:16977  "assembly (\"memory-safe\") {..." */ var_poly_mpos, /** @src 11:4715:4771  "assembly (\"memory-safe\") { mstore(add(outPtr, off), w) }" */ var_off), /** @src 11:16632:16977  "assembly (\"memory-safe\") {..." */ 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff58), /** @src 11:4679:4701  "_reverseFourCompact(w)" */ fun_reverseFourCompact(/** @src 11:4390:4662  "assembly (\"memory-safe\") {..." */ or(or(shl(192, mload(usr$s)), shl(128, mload(add(usr$s, /** @src 11:16632:16977  "assembly (\"memory-safe\") {..." */ 32)))), /** @src 11:4390:4662  "assembly (\"memory-safe\") {..." */ or(shl(/** @src 11:16428:16430  "64" */ 0x40, /** @src 11:4390:4662  "assembly (\"memory-safe\") {..." */ mload(add(usr$s, /** @src 11:16428:16430  "64" */ 0x40))), /** @src 11:4390:4662  "assembly (\"memory-safe\") {..." */ mload(add(usr$s, 96))))))
                        /// @src 11:4784:4803  "if (off == 0) break"
                        if /** @src 11:4788:4796  "off == 0" */ iszero(var_off)
                        /// @src 11:4784:4803  "if (off == 0) break"
                        {
                            /// @src 11:4798:4803  "break"
                            break
                        }
                    }
                    /// @src 11:18148:18158  "pos = rate"
                    var_pos := var_rate
                }
            }
            /// @ast-id 3164 @src 11:2337:3419  "function _xorBlockCompact(uint256[25] memory st, uint256 ptr, uint256 remaining) pure {..."
            function fun_xorBlockCompact(var_st_3107_mpos, var_ptr, var_remaining)
            {
                /// @src 11:2469:2478  "uint256 k"
                let var_k := /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0
                /// @src 11:2469:2478  "uint256 k"
                var_k := /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0
                /// @src 11:2464:3306  "for (uint256 k;; k += 32) {..."
                for { }
                /** @src 11:2469:2478  "uint256 k" */ 1
                {
                    /// @src 11:2481:2488  "k += 32"
                    var_k := /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ add(/** @src 11:2481:2488  "k += 32" */ var_k, /** @src 11:2486:2488  "32" */ 0x20)
                }
                /// @src 11:2481:2488  "k += 32"
                {
                    /// @src 11:2573:2595  "_reverseFourCompact(w)"
                    let expr := fun_reverseFourCompact(/** @src 11:2504:2556  "assembly (\"memory-safe\") { w := mload(add(ptr, k)) }" */ mload(add(var_ptr, var_k)))
                    /// @src 11:2609:2994  "assembly (\"memory-safe\") {..."
                    let usr$p := add(var_st_3107_mpos, shl(2, var_k))
                    mstore(usr$p, xor(mload(usr$p), shr(192, expr)))
                    let _1 := add(usr$p, /** @src 11:2486:2488  "32" */ 0x20)
                    /// @src 11:2609:2994  "assembly (\"memory-safe\") {..."
                    mstore(_1, xor(mload(_1), and(shr(128, expr), 18446744073709551615)))
                    let _2 := add(usr$p, 64)
                    mstore(_2, xor(mload(_2), and(shr(64, expr), 18446744073709551615)))
                    let _3 := add(usr$p, 96)
                    mstore(_3, xor(mload(_3), and(expr, 18446744073709551615)))
                    /// @src 11:3007:3025  "if (k == 96) break"
                    if /** @src 11:3011:3018  "k == 96" */ eq(var_k, /** @src 11:2609:2994  "assembly (\"memory-safe\") {..." */ 96)
                    /// @src 11:3007:3025  "if (k == 96) break"
                    {
                        /// @src 11:3020:3025  "break"
                        break
                    }
                    /// @src 11:3187:3296  "if (k + 32 > remaining) {..."
                    if /** @src 11:3191:3209  "k + 32 > remaining" */ gt(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ add(/** @src 11:3191:3197  "k + 32" */ var_k, /** @src 11:2486:2488  "32" */ 0x20), /** @src 11:3191:3209  "k + 32 > remaining" */ var_remaining)
                    /// @src 11:3187:3296  "if (k + 32 > remaining) {..."
                    {
                        /// @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..."
                        let addr := add(var_st_3107_mpos, 512)
                        mstore(addr, /** @src 11:3229:3257  "st[16] ^= 0x8000000000000000" */ xor(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ mload(addr), /** @src 11:3239:3257  "0x8000000000000000" */ 0x8000000000000000))
                        /// @src 11:3275:3282  "return;"
                        leave
                    }
                }
                /// @src 11:1469:1508  "return _reverseFourCompact(w) & _SC_M64"
                let var_v := /** @src 11:1476:1508  "_reverseFourCompact(w) & _SC_M64" */ and(/** @src 11:1476:1498  "_reverseFourCompact(w)" */ fun_reverseFourCompact(/** @src 11:3315:3369  "assembly (\"memory-safe\") { w := mload(add(ptr, 104)) }" */ mload(add(var_ptr, 104))), /** @src 11:2609:2994  "assembly (\"memory-safe\") {..." */ 18446744073709551615)
                /// @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..."
                let addr_1 := add(var_st_3107_mpos, 512)
                mstore(addr_1, /** @src 11:3378:3410  "st[16] ^= _reverseLaneCompact(w)" */ xor(/** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ mload(addr_1), /** @src 11:3378:3410  "st[16] ^= _reverseLaneCompact(w)" */ var_v))
            }
            /// @ast-id 3729 @src 12:1684:2086  "function f1600Fast170(uint256[25] memory st, address helper) view {..."
            function fun_f1600Fast170(var_st_3710_mpos, var_helper)
            {
                /// @src 12:1769:1908  "assembly (\"memory-safe\") {..."
                let var_ok := staticcall(gas(), var_helper, var_st_3710_mpos, 800, var_st_3710_mpos, 800)
                /// @src 12:1965:2084  "assembly (\"memory-safe\") {..."
                if iszero(/** @src 12:1769:1908  "assembly (\"memory-safe\") {..." */ and(var_ok, eq(returndatasize(), 800)))
                /// @src 12:1965:2084  "assembly (\"memory-safe\") {..."
                {
                    mstore(/** @src -1:-1:-1 */ 0, /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0x914d75c0)
                    /// @src 12:1965:2084  "assembly (\"memory-safe\") {..."
                    revert(28, 4)
                }
            }
            /// @ast-id 3102 @src 11:1571:2259  "function _reverseFourCompact(uint256 w) pure returns (uint256 v) {..."
            function fun_reverseFourCompact(var_w) -> var_v
            {
                /// @src 11:1625:1634  "uint256 v"
                var_v := /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0
                /// @src 11:1642:1662  "if (w == 0) return 0"
                if /** @src 11:1646:1652  "w == 0" */ iszero(var_w)
                /// @src 11:1642:1662  "if (w == 0) return 0"
                {
                    /// @src 11:1654:1662  "return 0"
                    var_v := /** @src 15:1053:13502  "contract DFQ44X2 is ISigVerifier {..." */ 0
                    /// @src 11:1654:1662  "return 0"
                    leave
                }
                /// @src 11:1668:2257  "assembly (\"memory-safe\") {..."
                let var_w_1 := xor(var_w, mul(and(xor(shr(8, var_w), var_w), 0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff), 0x101))
                let var_w_2 := xor(var_w_1, mul(and(xor(shr(16, var_w_1), var_w_1), 0xffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff), 0x10001))
                var_v := xor(var_w_2, mul(and(xor(shr(32, var_w_2), var_w_2), 0xffffffff00000000ffffffff00000000ffffffff00000000ffffffff), 0x100000001))
            }
        }
        data ".metadata" hex"a264697066735822122020df3fcea772c4b36680cb16fde1909698e76a623be1ec5e51ae59746093303164736f6c634300081e0033"
    }
}
