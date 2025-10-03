// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Sender} from "test/helpers/CCIPHelper.t.sol";
import {CCIPStakingSharedTest} from "test/shared/CCIPStakingShared.t.sol";
import {BaseScript} from "script/Base.s.sol";
import {ISender} from "src/interfaces/ISender.sol";
import {Errors} from "src/libraries/Errors.sol";

contract SenderInitialisationTest is CCIPStakingSharedTest {
    function test_initializeRevertWhenParamsInvalid() public {
        vm.expectRevert(abi.encodeWithSelector(BaseScript.Config__AddressIsZero.selector, address(0)));
        s_senderScript.deployContract(address(0), address(0), address(0));

        vm.expectRevert(abi.encodeWithSelector(BaseScript.Config__AddressIsZero.selector, address(0)));
        s_senderScript.deployContract(address(s_mockExToken), address(0), address(0));

        vm.expectRevert(abi.encodeWithSelector(BaseScript.Config__AddressProviderIsZero.selector, address(0)));
        s_senderScript.deployContract(address(s_mockExToken), address(s_sourceRouter), address(0));

        vm.expectEmit(false, false, false, true);
        emit ISender.Sender__AddressProviderUpdated(address(s_addressProvider));

        Sender newSender =
            s_senderScript.deployContract(address(s_sourceRouter), address(s_mockExToken), address(s_addressProvider));

        //forgefmt: disable-start
        assertEq(newSender.s_tokenToBridge(), address(s_mockExToken), "Token to bridge is not set correctly");
        assertEq(address(newSender.s_router()), address(s_sourceRouter), "Router is not set correctly");
        assertEq(address(newSender.s_addressProvider()), address(s_addressProvider), "Address provider is not set correctly");
        //forgefmt: disable-end
    }
}
