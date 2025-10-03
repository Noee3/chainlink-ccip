// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Test, console, console2} from "forge-std/Test.sol";
import {CCIPStakingSharedTest} from "test/shared/CCIPStakingShared.t.sol";
import {Client} from "@chainlink/contracts-ccip/contracts/libraries/Client.sol";
import {TimeLockPenaltyERC20} from "src/staking/StCompTkn.sol";
import {ISender} from "src/interfaces/ISender.sol";
import {IReceiver} from "src/interfaces/IReceiver.sol";

contract CCIPStakingIntegrationTest is CCIPStakingSharedTest {
    function _sendMessage(bool sponsored) private {
        vm.prank(maintainer);
        s_sender.setSponsoredFees(sponsored);

        uint256 expectedAmount = _calculExpectedAmount(SEND_AMOUNT, s_receiver.s_conversionRatio());

        deal(address(s_mockExToken), bob, SEND_AMOUNT);
        vm.startPrank(bob);
        s_mockExToken.approve(address(s_sender), SEND_AMOUNT);

        vm.expectEmit(true, false, false, false, address(s_receiver));
        emit IReceiver.Receiver__MessageReceived(bob, bytes32(0), SEND_AMOUNT, expectedAmount, 0);

        vm.expectEmit(true, false, false, true, address(s_stCompTkn));
        emit TimeLockPenaltyERC20.Deposited(bob, expectedAmount);

        vm.expectEmit(true, false, false, true, address(s_sender));
        emit ISender.Sender__MessageSent(bob, bytes32(0), SEND_AMOUNT);

        bytes32 msgId = s_sender.sendMessage(s_destinationChainSelector, address(s_receiver), SEND_AMOUNT, s_proof);

        vm.stopPrank();
        Client.Any2EVMMessage memory message = s_receiver.getMessageContents(msgId);
        assertEq(message.messageId, bytes32(""), "Message ID should be empty");
        assertEq(s_receiver.s_processedMessages(msgId), true, "Message should be processed");
        assertEq(s_receiver.s_failedMessages(msgId), bytes(""), "Failed message data should be empty");
        assertEq(s_mockExToken.balanceOf(address(s_sender)), 0);
        assertEq(s_mockExToken.balanceOf(address(bob)), 0);
        assertEq(
            s_mockCompanyToken.balanceOf(address(s_stCompTkn)),
            expectedAmount,
            "Staked amount should match expected amount"
        );
        assertEq(s_stCompTkn.balanceOf(bob), expectedAmount, "Staked amount should match expected amount");
    }

    function test_sendSponsoredMessage() external {
        _sendMessage(true);
    }

    function test_sendUnSponsoredMessage() public {
        _sendMessage(false);
    }

    function test_failedMessage() public returns (bytes32 messageId) {
        bytes memory expectedError = abi.encode("Error", "ERROR CCIP");

        vm.startPrank(maintainer);
        s_receiver.setInError();
        s_sender.setSponsoredFees(false);
        vm.stopPrank();

        deal(address(s_mockExToken), bob, SEND_AMOUNT);
        vm.startPrank(bob);
        s_mockExToken.approve(address(s_sender), SEND_AMOUNT);

        vm.expectEmit(true, false, false, true, address(s_receiver));
        emit IReceiver.Receiver__MessageFailed(bob, "", expectedError);

        vm.expectEmit(true, false, false, true, address(s_sender));
        emit ISender.Sender__MessageSent(bob, bytes32(0), SEND_AMOUNT);

        messageId = s_sender.sendMessage(s_destinationChainSelector, address(s_receiver), SEND_AMOUNT, s_proof);

        Client.Any2EVMMessage memory message = s_receiver.getMessageContents(messageId);

        vm.startPrank(maintainer);
        s_receiver.setInError();

        assertEq(message.messageId, messageId, "Message ID should match");
        assertEq(s_receiver.s_processedMessages(messageId), false, "Message should not be processed");
        assertEq(s_receiver.s_failedMessages(messageId), expectedError, "Failed message data should match");
        assertEq(s_stCompTkn.balanceOf(bob), 0, "No amount should be minted for failed message");
        assertEq(s_mockCompanyToken.balanceOf(address(s_stCompTkn)), 0);
    }

    function test_retryFailedMessage() external {
        uint256 expectedAmount = _calculExpectedAmount(SEND_AMOUNT, s_receiver.s_conversionRatio());

        bytes32 messageId = test_failedMessage();

        vm.startPrank(operator);
        vm.expectEmit(true, false, true, false, address(s_receiver));
        emit IReceiver.Receiver__MessageReceived(bob, bytes32(0), SEND_AMOUNT, expectedAmount, 0);
        s_receiver.retryFailedMessage(messageId);
        vm.stopPrank();

        Client.Any2EVMMessage memory message = s_receiver.getMessageContents(messageId);

        assertEq(message.messageId, "", "Message ID should be empty");
        assertEq(s_receiver.s_processedMessages(messageId), true, "Message should be processed");
        assertEq(s_receiver.s_failedMessages(messageId), bytes(""), "Failed message data should match");
        assertEq(s_stCompTkn.balanceOf(bob), expectedAmount, "Staked amount should match expected amount");
        assertEq(
            s_mockCompanyToken.balanceOf(address(s_stCompTkn)),
            expectedAmount,
            "Staked amount should match expected amount"
        );
    }

    function test_withdraw() external {
        _sendMessage(false);

        uint256 amountToWithdraw = s_stCompTkn.balanceOf(bob);
        uint64 releaseTime = uint64(block.timestamp + s_stCompTkn.timeLockDuration());
        uint256[] memory ids = new uint256[](1);
        uint256 requestId = 0;
        ids[0] = requestId;

        vm.prank(bob);
        vm.expectEmit(false, false, false, true, address(s_stCompTkn));
        emit TimeLockPenaltyERC20.WithdrawalRequested(requestId, bob, amountToWithdraw, releaseTime);
        s_stCompTkn.requestWithdraw(amountToWithdraw);

        assertEq(s_stCompTkn.balanceOf(bob), 0);

        vm.warp(releaseTime + 1);
        vm.roll(block.number + 1);

        vm.prank(bob);
        vm.expectEmit(false, false, false, true, address(s_stCompTkn));
        emit TimeLockPenaltyERC20.Withdraw(requestId, bob, amountToWithdraw);

        s_stCompTkn.withdraw(ids);

        assertEq(s_mockCompanyToken.balanceOf(bob), amountToWithdraw, "Withdrawn amount should match requested amount");
        assertEq(s_mockCompanyToken.balanceOf(address(s_stCompTkn)), 0, "Staked token balance should be zero");
    }
}
