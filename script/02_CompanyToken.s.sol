// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.30;

import {Script, console} from "forge-std/Script.sol";
import {BaseScript} from "./Base.s.sol";
import {CompanyToken} from "src/tokens/CompanyToken.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

contract CompanyTokenScript is Script, BaseScript {
    function run() public initConfig returns (CompanyToken companyToken) {
        vm.startBroadcast();
        companyToken = deployContract(p_maintainer);
        _registerAddress(type(CompanyToken).name, address(companyToken));
        vm.stopBroadcast();

        return companyToken;
    }

    function deployContract(address maintainer) public returns (CompanyToken) {
        if (maintainer == address(0)) {
            revert Config__AddressIsZero();
        }
        return new CompanyToken(maintainer);
    }
}
