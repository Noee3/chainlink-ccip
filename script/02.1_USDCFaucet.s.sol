// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.30;

import {Script, console} from "forge-std/Script.sol";
import {BaseScript} from "./Base.s.sol";
import {USDCFaucet} from "src/tokens/USDCFaucet.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

contract USDCFaucetScript is Script, BaseScript {
    function run() public initConfig returns (USDCFaucet usdcFaucet) {
        vm.startBroadcast();
        usdcFaucet = deployContract(p_maintainer);
        _registerAddress(type(USDCFaucet).name, address(usdcFaucet));
        vm.stopBroadcast();

        return usdcFaucet;
    }

    function deployContract(address maintainer) public returns (USDCFaucet) {
        if (maintainer == address(0)) {
            revert Config__AddressIsZero();
        }
        return new USDCFaucet(maintainer);
    }
}
