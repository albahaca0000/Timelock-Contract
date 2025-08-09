// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Script} from "forge-std/Script.sol";
import {TimelockContract} from "../src/TimelockContract.sol";

contract TimelockContractScript is Script {

    function run() public {
        vm.startBroadcast();

         new TimelockContract();

        vm.stopBroadcast();
    }
}
