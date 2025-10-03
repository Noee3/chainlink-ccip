// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.30;

import {Script, console} from "forge-std/Script.sol";
import {BaseScript} from "./Base.s.sol";
import {AddressProvider} from "src/core/AddressProvider.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

contract AddressProviderScript is Script, BaseScript {
    function run() public initConfig returns (AddressProvider addressProvider) {
        if (p_feeCollector == address(0)) {
            revert Config__FeeCollectorIsZero();
        }

        vm.startBroadcast();
        addressProvider = deployContract(p_accessController);
        addressProvider.setAddress("FeeCollector", p_feeCollector);
        _registerAddress(type(AddressProvider).name, address(addressProvider));
        vm.stopBroadcast();

        return addressProvider;
    }

    function deployContract(address accessController) public returns (AddressProvider) {
        if (accessController == address(0)) {
            revert Config__AccessControllerIsZero();
        }

        AddressProvider _addressProvider = new AddressProvider();
        ERC1967Proxy addressProviderProxy = new ERC1967Proxy(
            address(_addressProvider), abi.encodeWithSelector(_addressProvider.initialize.selector, accessController)
        );
        return AddressProvider(address(addressProviderProxy));
    }
}
