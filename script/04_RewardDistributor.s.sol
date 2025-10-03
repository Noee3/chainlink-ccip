// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.30;

import {Script, console} from "forge-std/Script.sol";
import {BaseScript} from "./Base.s.sol";
import {RewardDistributor} from "src/staking/RewardDistributor.sol";

contract RewardDistributorScript is Script, BaseScript {
    function run(address token) public initConfig returns (RewardDistributor rewardDistributor) {
        vm.startBroadcast();
        rewardDistributor = deployContract(token, p_addressProvider);
        _registerAddress((type(RewardDistributor).name), address(rewardDistributor));
        vm.stopBroadcast();

        return rewardDistributor;
    }

    /**
     * @notice Deploys the RewardDistributor contract with the provided parameters.
     * @param _token The address of the token that is being distributed as rewards (e.g, USDC).
     * @param _addressProvider The address of the AddressProvider contract.
     * @return RewardDistributor The deployed RewardDistributor contract instance.
     */
    function deployContract(address _token, address _addressProvider) public returns (RewardDistributor) {
        if (_token == address(0)) {
            revert Config__AddressIsZero();
        }

        if (_addressProvider == address(0)) {
            revert AddressProviderIsZero();
        }

        return new RewardDistributor(_token, _addressProvider);
    }
}
