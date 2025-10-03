// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Test, console, console2} from "forge-std/Test.sol";
import {CCIPStakingSharedTest} from "test/shared/CCIPStakingShared.t.sol";
import {IReceiver} from "src/interfaces/IReceiver.sol";
import {Client} from "@chainlink/contracts-ccip/contracts/libraries/Client.sol";
import {Roles} from "src/libraries/Roles.sol";
import {Errors} from "src/libraries/Errors.sol";

contract ReceiverTest is CCIPStakingSharedTest {
    bool public s_isInError = false;

    function setUp() public virtual override {
        super.setUp();
        _initMessageCCIP();
    }

    function test__retryFailedMessageRevertWhenCallerNotOperator() public {
        vm.prank(bob);
        vm.expectRevert(abi.encodeWithSelector(Errors.CallerNotOperator.selector, Roles.OPERATOR_ROLE, bob));
        s_receiver.retryFailedMessage(bytes32(""));
    }

    function test__retryFailedMessageWhenMessageisNotFailed() public {
        vm.prank(operator);
        vm.expectRevert(abi.encodeWithSelector(IReceiver.Receiver__MessageNotFailed.selector, bytes32("")));
        s_receiver.retryFailedMessage(bytes32(""));
    }

    /**
     * @notice add variable to create error
     * s_isInError = true;
     *
     * in receiver contract :
     * bool inError = true;
     *
     * function setInError() public {
     *     inError = !inError;
     * }
     * add in _ccipReceive function :
     *   if (inError) {
     *         revert("ERROR");
     * }
     */
    function test__retryFailedMessageWorks() public {
        if (s_isInError) {
            bytes memory error = abi.encode("Error", "ERROR");
            // uint256 expectedAmount = _calculExpectedAmount(INIT_AMOUNT, s_receiver.s_conversionRatio());

            vm.prank(address(s_sourceRouter));
            vm.expectEmit(true, true, false, true, address(s_receiver));
            emit IReceiver.Receiver__MessageFailed(bob, MESSAGE_ID, error);
            s_receiver.ccipReceive(s_messageCCIP);

            Client.Any2EVMMessage memory message = s_receiver.getMessageContents(MESSAGE_ID);

            s_receiver.setInError();
            vm.prank(operator);
            s_receiver.retryFailedMessage(message.messageId);
            Client.Any2EVMMessage memory messageAfter = s_receiver.getMessageContents(message.messageId);

            assertEq(messageAfter.messageId, bytes32(""));
            assertEq(s_receiver.s_failedMessages(MESSAGE_ID), bytes(""));
            assertEq(s_receiver.s_processedMessages(MESSAGE_ID), true);
        }
    }
}
