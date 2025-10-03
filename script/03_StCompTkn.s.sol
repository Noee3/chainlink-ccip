// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.30;

import {Script, console} from "forge-std/Script.sol";
import {BaseScript} from "./Base.s.sol";
import {StCompTkn} from "src/staking/StCompTkn.sol";

contract StCompTknScript is Script, BaseScript {
    uint64 timeLockDuration = 2419200;

    function run() public initConfig returns (StCompTkn stCompTkn) {
        vm.startBroadcast();
        stCompTkn = deployContract(p_stCompTkn, p_addressProvider, timeLockDuration);
        _registerAddress(type(StCompTkn).name, address(stCompTkn));
        vm.stopBroadcast();

        return stCompTkn;
    }

    /**
     * @notice Deploys the StCompTkn contract with the provided parameters.
     * @param _underlying The address of the underlying token that is being locked (e.g., StCompTkn).
     * @param _addressProvider The address of the AddressProvider contract.
     * @param _timeLockDuration The duration for which tokens are time-locked.
     * @return StCompTkn The deployed StCompTkn contract instance.
     */
    function deployContract(address _underlying, address _addressProvider, uint64 _timeLockDuration)
        public
        returns (StCompTkn)
    {
        if (_underlying == address(0)) {
            revert Config__AddressIsZero();
        }

        if (_addressProvider == address(0)) {
            revert AddressProviderIsZero();
        }

        if (_timeLockDuration == 0) {
            revert Config__ValueIsZero();
        }

        return new StCompTkn(_underlying, _addressProvider, _timeLockDuration);
    }
}
