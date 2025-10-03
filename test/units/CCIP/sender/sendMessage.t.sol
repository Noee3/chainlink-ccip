// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Test, console, console2} from "forge-std/Test.sol";
import {CCIPStakingSharedTest} from "test/shared/CCIPStakingShared.t.sol";
import {ISender} from "src/interfaces/ISender.sol";
import {IERC20Errors} from "@openzeppelin/contracts/interfaces/draft-IERC6093.sol";
import {Errors} from "src/libraries/Errors.sol";

contract SenderSendMessageTest is CCIPStakingSharedTest {
    function test_sendMessageRevertWhenDestinationChainIsNotAllowlisted() public {
        vm.prank(maintainer);
        s_sender.allowlistDestinationChain(s_destinationChainSelector, false);

        vm.prank(bob);
        vm.expectRevert(
            abi.encodeWithSelector(ISender.Sender__UnauthorizedDestinationChain.selector, s_destinationChainSelector)
        );

        s_sender.sendMessage(s_destinationChainSelector, address(s_receiver), SEND_AMOUNT, new bytes32[](0));
    }

    function test_sendMessageRevertWhenUserIsNotWhitelisted() public {
        vm.prank(alice);
        vm.expectRevert(abi.encodeWithSelector(Errors.NotWhitelisted.selector, alice));
        s_sender.sendMessage(s_destinationChainSelector, address(s_receiver), SEND_AMOUNT, s_proof);
    }

    function test_sendMessageRevertWhenInsufficientBalance() public {
        vm.prank(maintainer);
        s_sender.setSponsoredFees(false);

        deal(address(s_mockExToken), bob, SEND_AMOUNT);
        vm.startPrank(bob);

        uint256 amountToHigh = SEND_AMOUNT * 2;

        s_mockExToken.approve(address(s_sender), amountToHigh);

        ///@notice Revert when user has token insufficient balance
        /// @dev outOfGas not supported by the mock router contract
        vm.expectRevert(
            abi.encodeWithSelector(
                IERC20Errors.ERC20InsufficientBalance.selector, bob, s_mockExToken.balanceOf(bob), amountToHigh
            )
        );
        s_sender.sendMessage(s_destinationChainSelector, address(s_receiver), amountToHigh, s_proof);

        vm.stopPrank();
    }

    function test_sendMessageRevertWhenAmountZero() public {
        vm.startPrank(bob);
        s_mockExToken.approve(address(s_sender), SEND_AMOUNT);

        vm.expectRevert(abi.encodeWithSelector(Errors.AmountLessThanMin.selector, 0, s_sender.MINIMUM_BRIDGE_AMOUNT()));
        s_sender.sendMessage(s_destinationChainSelector, address(s_receiver), 0, s_proof);

        vm.stopPrank();
    }

    function test_sendMessageRevertWhenFeeSponsoredAndSendValue() public {
        vm.prank(maintainer);
        s_sender.setSponsoredFees(true);

        vm.startPrank(bob);
        s_mockExToken.approve(address(s_sender), SEND_AMOUNT);

        uint256 fee = 1e18;

        vm.expectRevert(abi.encodeWithSelector(ISender.Sender__UnexpectedEtherSent.selector, bob, fee));
        s_sender.sendMessage{value: fee}(s_destinationChainSelector, address(s_receiver), SEND_AMOUNT, s_proof);

        vm.stopPrank();
    }

    function test_sendMessageRevertWhenFeeNotSponsoredAndSendNoValue() public {
        // /// @notice fee not supported with mockRouter
        // vm.prank(maintainer);
        // s_sender.setSponsoredFees(false);

        // vm.startPrank(bob);
        // s_mockExToken.approve(address(s_sender), SEND_AMOUNT);

        // vm.expectRevert(abi.encodeWithSelector(Errors.InsufficientBalance.selector, 0, 0));
        // s_mockExToken.sendMessage(s_destinationChainSelector, address(s_receiver), bob, SEND_AMOUNT, s_proof);
        // vm.stopPrank();
    }

    function test_sendMessageWorksWhenFeeAreNotSponsored() public {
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

    function test_sendMessageWorksWhenSponsoredFee() public returns (bytes32 messageId) {
        vm.prank(maintainer);
        s_sender.setSponsoredFees(true);

        deal(address(s_mockExToken), bob, SEND_AMOUNT);
        vm.startPrank(bob);
        s_mockExToken.approve(address(s_sender), SEND_AMOUNT);

        vm.expectEmit(true, false, true, true, address(s_sender));
        emit ISender.Sender__MessageSent(bob, bytes32(0), SEND_AMOUNT);
        messageId = s_sender.sendMessage(s_destinationChainSelector, address(s_receiver), SEND_AMOUNT, s_proof);

        vm.stopPrank();
        assertEq(s_mockExToken.balanceOf(address(s_sender)), 0);
        assertEq(s_mockExToken.balanceOf(address(bob)), 0);
    }
}
