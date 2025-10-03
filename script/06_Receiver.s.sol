// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.30;

import {Script, console} from "forge-std/Script.sol";
import {BaseScript} from "./Base.s.sol";
import {Receiver} from "src/CCIP/Receiver.sol";
import {ISender} from "src/CCIP/Sender.sol";
import {Roles} from "src/libraries/roles.sol";
import {TimeLockPenaltyERC20} from "src/staking/TimeLockPenaltyERC20.sol";
import {IAccessControl} from "@openzeppelin/contracts/access/IAccessControl.sol";

contract ReceiverScript is Script, BaseScript {
    address router = 0xD3b06cEbF099CE7DA4AcCf578aaebFDBd6e88a93; // BASE SEPOLIA
    uint64 sourceChain = 16281711391670634445; // AMOY CHAIN SELECTOR
    uint64 destinationChain = 10344971235874465080; // BASE SEPOLIA CHAIN SELECTOR

    function run() public initConfig returns (Receiver receiver) {
        vm.startBroadcast();
        receiver = deployContract(p_stCompTkn, router, p_companyToken, p_addressProvider, p_sender, sourceChain);

        // // allow sender to send message to the receiver
        // ISender(p_sender).allowlistDestinationChain(destinationChain, true);

        // allow receiver to mint tokens
        IAccessControl(p_companyToken).grantRole(Roles.MINTER_ROLE, address(receiver));

        // allow receiver to deposit for in stCompTkn
        TimeLockPenaltyERC20(p_stCompTkn).updateAllowlistedDepositors(address(receiver), true);

        _registerAddress((type(Receiver).name), address(receiver));
        vm.stopBroadcast();

        return receiver;
    }

    /**
     * @notice Deploys the Receiver contract with the provided parameters.
     * @param _router The address of the CCIP router.
     * @param _token The address of the token to be received (e.g, COMPANYTOKEN).
     * @param _addressProvider The address of the AddressProvider contract.
     * @param _sender The address of the Sender contract.
     * @param _sourceChain The source chain identifier.
     * @return Receiver The deployed Receiver contract instance.
     */
    function deployContract(
        address _stCompTkn,
        address _router,
        address _token,
        address _addressProvider,
        address _sender,
        uint64 _sourceChain
    ) public returns (Receiver) {
        if (_stCompTkn == address(0)) {
            revert Config__stCompTknIsZero();
        }

        if (_router == address(0)) {
            revert Config__AddressIsZero();
        }

        if (_token == address(0)) {
            revert Config__AddressIsZero();
        }

        if (_addressProvider == address(0)) {
            revert Config__AddressProviderIsZero();
        }

        if (_sender == address(0)) {
            revert Config__AddressIsZero();
        }

        if (_sourceChain == 0) {
            revert Config__ValueIsZero();
        }

        return new Receiver(_stCompTkn, _router, _token, _addressProvider, _sender, _sourceChain);
    }
}
