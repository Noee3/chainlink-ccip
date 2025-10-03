// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Test, console, console2} from "forge-std/Test.sol";
import {CCIPStakingSharedTest} from "test/shared/CCIPStakingShared.t.sol";
import {ISender} from "src/interfaces/ISender.sol";
import {Errors} from "src/libraries/Errors.sol";
import {Roles} from "src/libraries/Roles.sol";

contract SenderWithdrawTest is CCIPStakingSharedTest {
    function test_withdrawRevertWhenCallerIsNotMaintainer() public {
        vm.prank(bob);
        vm.expectRevert(abi.encodeWithSelector(Errors.CallerNotMaintainer.selector, Roles.MAINTAINER_ROLE, bob));
        s_sender.withdraw(bob);
    }

    function test_withdrawRevertWhenAddressZero() public {
        vm.prank(maintainer);
        vm.expectRevert(Errors.AddressCantBeZero.selector);
        s_sender.withdraw(address(0));
    }

    function test_withdrawRevertWhenNoFound() public {
        deal(address(s_sender), 0);
        vm.prank(maintainer);
        vm.expectRevert(Errors.NothingToWithdraw.selector);
        s_sender.withdraw(bob);
    }

    function test_withdraw() public {
        deal(address(s_sender), INIT_AMOUNT);
        uint256 balanceBeforeContract = address(s_sender).balance;
        uint256 balanceBeforeBob = address(bob).balance;

        vm.prank(maintainer);
        vm.expectEmit(false, false, false, true, address(s_sender));
        emit ISender.Sender__Withdrawn(bob, amount);
        s_sender.withdraw(bob);

        uint256 balanceAfterContract = address(s_sender).balance;
        uint256 balanceAfterBob = address(bob).balance;

        assertEq(balanceAfterContract, balanceBeforeContract - INIT_AMOUNT);
        assertEq(balanceAfterBob, balanceBeforeBob + INIT_AMOUNT);
    }
}
