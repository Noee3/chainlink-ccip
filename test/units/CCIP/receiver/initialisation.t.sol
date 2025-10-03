// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Test, console, console2} from "forge-std/Test.sol";
import {Receiver} from "test/helpers/CCIPHelper.t.sol";
import {CCIPStakingSharedTest} from "test/shared/CCIPStakingShared.t.sol";
import {BaseScript} from "script/Base.s.sol";

import {IReceiver} from "src/interfaces/IReceiver.sol";
import {Errors} from "src/libraries/Errors.sol";

contract ReceiverInitilisationTest is CCIPStakingSharedTest {
    function test_constructorRevertWhenParamsInvalid() public {
        vm.expectRevert(abi.encodeWithSelector(BaseScript.Config__StCompTknIsZero.selector, address(0)));
        s_receiverScript.deployContract(address(0), address(s_destinationRouter), address(0), address(0), address(0), 0);

        vm.expectRevert(abi.encodeWithSelector(BaseScript.Config__AddressIsZero.selector, address(0)));
        s_receiverScript.deployContract(address(s_stCompTkn), address(0), address(0), address(0), address(0), 0);

        vm.expectRevert(abi.encodeWithSelector(BaseScript.Config__AddressIsZero.selector, address(0)));
        s_receiverScript.deployContract(
            address(s_stCompTkn), address(s_destinationRouter), address(0), address(0), address(0), 0
        );

        vm.expectRevert(abi.encodeWithSelector(BaseScript.Config__AddressProviderIsZero.selector, address(0)));
        s_receiverScript.deployContract(
            address(s_stCompTkn), address(s_destinationRouter), address(s_mockCompanyToken), address(0), address(0), 0
        );

        vm.expectRevert(abi.encodeWithSelector(BaseScript.Config__AddressIsZero.selector, address(0)));
        s_receiverScript.deployContract(
            address(s_stCompTkn),
            address(s_destinationRouter),
            address(s_mockCompanyToken),
            address(s_addressProvider),
            address(0),
            0
        );

        vm.expectRevert(abi.encodeWithSelector(BaseScript.Config__ValueIsZero.selector, address(0)));
        s_receiverScript.deployContract(
            address(s_stCompTkn),
            address(s_destinationRouter),
            address(s_mockCompanyToken),
            address(s_addressProvider),
            address(s_sender),
            0
        );

        vm.expectEmit(false, false, false, true);
        emit IReceiver.Receiver__AddressProviderUpdated(address(s_addressProvider));

        vm.expectEmit(false, false, false, true);
        emit IReceiver.Receiver__SenderAllowlisted(address(s_sender), true);

        vm.expectEmit(false, false, false, true);
        emit IReceiver.Receiver__SourceChainAllowlisted(s_sourceChainSelector, true);

        Receiver newReceiver = s_receiverScript.deployContract(
            address(s_stCompTkn),
            address(s_destinationRouter),
            address(s_mockCompanyToken),
            address(s_addressProvider),
            address(s_sender),
            s_sourceChainSelector
        );

        //forgefmt: disable-start
        assertEq(address(newReceiver.i_stCompTkn()), address(s_stCompTkn), "StCompTkn is not set correctly");
         assertEq(address(newReceiver.getRouter()), address(s_destinationRouter), "Router is not set correctly");
         assertEq(address(newReceiver.i_token()), address(s_mockCompanyToken), "Token is not set correctly");
         assertEq(address(newReceiver.s_addressProvider()), address(s_addressProvider), "Address provider is not set correctly");
         assertEq(newReceiver.s_allowlistedSenders(address(s_sender)), true, "Sender is not set correctly");
         assertEq(newReceiver.s_allowlistedSourceChains(s_sourceChainSelector), true, "Source chain is not set correctly");
         //forgefmt: disable-end
    }
}
