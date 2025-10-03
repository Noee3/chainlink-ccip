// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.30;

import {Script, console} from "forge-std/Script.sol";
import {BaseScript} from "./Base.s.sol";
import {AccessController} from "src/core/AccessController.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

contract AccessControllerScript is Script, BaseScript {
    function run() public initConfig returns (AccessController accessController) {
        vm.startBroadcast();
        accessController = deployContract(p_maintainer);
        _registerAddress(type(AccessController).name, address(accessController));
        vm.stopBroadcast();

        return accessController;
    }

    function deployContract(address maintainer) public returns (AccessController) {
        if (maintainer == address(0)) {
            revert Config__AddressIsZero();
        }
        return new AccessController(maintainer);
    }
}
