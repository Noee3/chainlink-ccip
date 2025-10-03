// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Test, console, console2} from "forge-std/Test.sol";
import {CCIPStakingSharedTest} from "test/shared/CCIPStakingShared.t.sol";
import {Client} from "@chainlink/contracts-ccip/contracts/libraries/Client.sol";
import {ISender} from "src/interfaces/ISender.sol";
import {Roles} from "src/libraries/Roles.sol";
import {Errors} from "src/libraries/Errors.sol";

contract SenderUpdateStorageVariablesTest is CCIPStakingSharedTest {
    /*//////////////////////////////////////////////////////////////
                     ALLOWLISTED DESTINATION CHAIN
    //////////////////////////////////////////////////////////////*/

    function test_allowlistDestinationChainRevertWhenCallerIsNotMaintainer() public {
        vm.prank(operator);
        vm.expectRevert(abi.encodeWithSelector(Errors.CallerNotMaintainer.selector, Roles.MAINTAINER_ROLE, operator));
        s_sender.allowlistDestinationChain(uint64(1), true);
    }

    function test_allowlistDestinationChainRevertWhenDestinationChainIsZero() public {
        vm.prank(maintainer);
        vm.expectRevert(ISender.Sender__InvalidChainSelector.selector);
        s_sender.allowlistDestinationChain(uint64(0), true);
    }

    function test_allowlistDestinationChain() public {
        vm.prank(maintainer);
        vm.expectEmit(false, false, false, true, address(s_sender));
        emit ISender.Sender__DestinationChainAllowlisted(s_destinationChainSelector, true);
        s_sender.allowlistDestinationChain(s_destinationChainSelector, true);

        assertEq(s_sender.s_allowlistedDestinationChains(s_destinationChainSelector), true);
    }

    /*//////////////////////////////////////////////////////////////
                            WHITELISTED ROOT
    //////////////////////////////////////////////////////////////*/

    function test_updateWhitelistedRootRevertWhenCallerIsNotOperator() public {
        vm.prank(bob);
        vm.expectRevert(abi.encodeWithSelector(ISender.Sender__NotOperator.selector, Roles.OPERATOR_ROLE, bob));
        s_sender.updateWhitelistedRoot(bytes32(""));
    }

    function test_updateWhitelistedRoot() public {
        vm.prank(operator);
        vm.expectEmit(false, false, false, true, address(s_sender));
        emit ISender.Sender__WhitelistedRootUpdated(MERKLE_ROOT);
        s_sender.updateWhitelistedRoot(MERKLE_ROOT);
    }

    /*//////////////////////////////////////////////////////////////
                               EXTRA ARGS
    //////////////////////////////////////////////////////////////*/

    function _extraArgs(uint256 _gasLimit) internal pure returns (bytes memory) {
        return Client._argsToBytes(Client.GenericExtraArgsV2({gasLimit: _gasLimit, allowOutOfOrderExecution: true}));
    }

    function test_setExtraArgsRevertWhenCallerIsNotOperator() public {
        vm.prank(bob);
        vm.expectRevert(abi.encodeWithSelector(ISender.Sender_NotOperator.selector, Roles.OPERATOR_ROLE, bob));
        s_sender.setExtraArgs("");
    }

    function test_setExtraArgsRevertWhenExtraArgsIsEmpty() public {
        vm.prank(operator);
        vm.expectRevert(ISender.Sender__ExtraArgsLengthZero.selector);
        s_sender.setExtraArgs("");
    }

    function test_setExtraArgsss() public {
        bytes memory extraArgs = _extraArgs(440_000);
        vm.prank(operator);
        vm.expectEmit(false, false, false, true, address(s_sender));
        emit ISender.Sender__ExtraArgsUpdated(extraArgs);
        s_sender.setExtraArgs(extraArgs);

        assertEq(s_sender.s_extraArgs(), extraArgs);

        deal(address(s_mockExToken), bob, SEND_AMOUNT);
        vm.startPrank(bob);
        s_mockExToken.approve(address(s_sender), SEND_AMOUNT);

        vm.expectEmit(true, false, true, true, address(s_sender));
        emit ISender.Sender__MessageSent(bob, bytes32(0), SEND_AMOUNT);
        s_sender.sendMessage(s_destinationChainSelector, address(s_receiver), SEND_AMOUNT, s_proof);

        vm.stopPrank();
        assertEq(s_mockExToken.balanceOf(address(s_sender)), 0);
        assertEq(s_mockExToken.balanceOf(address(bob)), 0);
    }

    /*//////////////////////////////////////////////////////////////
                             SPONSORED FEE
    //////////////////////////////////////////////////////////////*/

    function test_setSponsoredFeesRevertWhenCallerNotMaintainer() public {
        vm.prank(bob);
        vm.expectRevert(abi.encodeWithSelector(Errors.CallerNotMaintainer.selector, Roles.MAINTAINER_ROLE, bob));
        s_sender.setSponsoredFees(true);
    }

    function test_setSponsoredFees() public {
        vm.prank(maintainer);
        vm.expectEmit(false, false, false, true, address(s_sender));
        emit ISender.Sender__SponsoredFeesUpdated(true);
        s_sender.setSponsoredFees(true);
        assertEq(s_sender.s_sponsoredFees(), true);
    }
}
