// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.30;

import {Script, console} from "forge-std/Script.sol";
import {BaseScript} from "./Base.s.sol";
import {Sender, Client} from "src/CCIP/Sender.sol";
import {ERC1967Proxy} from "@openzeppelin/contracts/proxy/ERC1967/ERC1967Proxy.sol";

contract SenderScript is Script, BaseScript {
    address router = 0x9C32fCB86BF0f4a1A8921a9Fe46de3198bb884B2; //AMOY
    address tokenToBridge;
    address addressProviderAmoy; //AMOY AddressProvider

    function run() public initConfig returns (Sender sender) {
        vm.startBroadcast();
        sender = deployContract(router, tokenToBridge, addressProviderAmoy);
        // _registerAddress((type(Sender).name), address(sender));
        vm.stopBroadcast();
        return sender;
    }

    /**
     * @notice Deploys the Sender contract with the provided parameters.
     * @param _router The address of the CCIP router.
     * @param _tokenToBridge The address of the token to be bridged. (e.g, COMPANYTOKEN)
     * @param _addressProvider The address of the AddressProvider contract.
     * @return Sender The deployed Sender contract instance.
     */
    function deployContract(address _router, address _tokenToBridge, address _addressProvider)
        public
        returns (Sender)
    {
        if (_router == address(0)) {
            revert Config__AddressIsZero();
        }

        if (_tokenToBridge == address(0)) {
            revert Config__AddressIsZero();
        }

        if (_addressProvider == address(0)) {
            revert Config__AddressProviderIsZero();
        }

        bytes memory extraArgs =
            Client._argsToBytes(Client.GenericExtraArgsV2({gasLimit: 440_000, allowOutOfOrderExecution: true}));

        Sender _sender = new Sender();
        ERC1967Proxy senderProxy = new ERC1967Proxy(
            address(_sender),
            abi.encodeWithSelector(_sender.initialize.selector, _router, _tokenToBridge, _addressProvider, extraArgs)
        );
        return Sender(payable(address(senderProxy)));
    }
}
