// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import "forge-std/Script.sol";
import "../src/Swapper.sol";

contract CreatePoolScript is Script {
    function run() external {
        // 1. Récupérer la clé privée du .env
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        

        vm.startBroadcast(deployerPrivateKey);
        new Swapper(vm.envAddress("ROUTER"), vm.envAddress("POOL_MANAGER"), vm.envAddress("PERMIT2"), vm.envAddress("POSITION_MANAGER"));
       

        vm.stopBroadcast();
    }
}