// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Test, console, console2, stdStorage, StdStorage} from "forge-std/Test.sol";
import {CCIPStakingSharedTest} from "test/shared/CCIPStakingShared.t.sol";
import {IReceiver} from "src/interfaces/IReceiver.sol";
import {Errors} from "src/libraries/Errors.sol";

import {Client} from "@chainlink/contracts-ccip/contracts/libraries/Client.sol";

contract ReceiverCCIPReceiveTest is CCIPStakingSharedTest {
    using stdStorage for StdStorage;

    bool constant CONTRACT_ADD_ASSERT = false;
    bool constant CONTRACT_ADD_REVERT = false;
    bool constant CONTRACT_ADD_CUSTOM_REVERT = true;

    function setUp() public virtual override {
        super.setUp();
        _initMessageCCIP();
    }

    function test_processMessageRevertWhenCallerIsNotReceiver() public {
        vm.prank(bob);
        vm.expectRevert(abi.encodeWithSelector(IReceiver.Receiver__CallerNotReceiver.selector, bob));
        s_receiver.processMessage(s_messageCCIP);
    }

    function test_ccipReceiveRevertWhenCallerIsNotRouter() public {
        vm.prank(bob);
        vm.expectRevert(abi.encodeWithSignature("InvalidRouter(address)", bob));
        s_receiver.ccipReceive(s_messageCCIP);
    }

    function test_ccipReceiveRevertWhenChainIsNotAllowlisted() public {
        vm.prank(maintainer);
        s_receiver.setAllowlistSourceChain(s_sourceChainSelector, false);

        vm.prank(address(s_sourceRouter));
        vm.expectRevert(
            abi.encodeWithSelector(IReceiver.Receiver__UnauthorizedSourceChain.selector, s_sourceChainSelector)
        );
        s_receiver.ccipReceive(s_messageCCIP);
    }

    function test_ccipReceiveRevertWhenSenderIsNotAllowlisted() public {
        vm.prank(maintainer);
        s_receiver.setAllowlistSender(address(s_sender), false);
        vm.prank(address(s_sourceRouter));
        vm.expectRevert(abi.encodeWithSelector(IReceiver.Receiver__UnauthorizedSender.selector, address(s_sender)));
        s_receiver.ccipReceive(s_messageCCIP);
    }

    ///@notice need to add assert(false) in the _ccipReceive to test the revert
    function test_ccipReceiveEmitWhenPanic() public {
        if (CONTRACT_ADD_ASSERT) {
            s_messageCCIP.data = abi.encode(bob, 0);
            vm.prank(address(s_sourceRouter));
            bytes memory error = abi.encode("Panic", 1);

            vm.expectEmit(true, true, true, true, address(s_receiver));
            emit IReceiver.Receiver__MessageFailed(bob, MESSAGE_ID, error);
            s_receiver.ccipReceive(s_messageCCIP);

            Client.Any2EVMMessage memory message = s_receiver.getMessageContents(MESSAGE_ID);
            assertEq(message.messageId, MESSAGE_ID);

            bytes memory errorData = s_receiver.s_failedMessages(MESSAGE_ID);

            (uint256 panicCode,) = _decodeError(errorData);
            assertEq(panicCode, 1);
            assertEq(s_receiver.s_failedMessages(MESSAGE_ID), error);
            assertEq(s_receiver.s_processedMessages(MESSAGE_ID), false);
            assertEq(errorData, error);
        }
    }

    ///@notice need to add revert() in the _ccipReceive to test it
    function test_ccipReceiveEmitWhenError() public {
        if (CONTRACT_ADD_REVERT) {
            s_messageCCIP.data = abi.encode(bob, 0);
            vm.prank(address(s_sourceRouter));
            bytes memory error = abi.encode("Error", "Amount cannot be zero");

            vm.expectEmit(true, true, true, true, address(s_receiver));
            emit IReceiver.Receiver__MessageFailed(bob, MESSAGE_ID, error);
            s_receiver.ccipReceive(s_messageCCIP);

            Client.Any2EVMMessage memory message = s_receiver.getMessageContents(MESSAGE_ID);

            bytes memory errorData = s_receiver.s_failedMessages(MESSAGE_ID);

            (, string memory reason) = _decodeError(errorData);

            assertEq(message.messageId, MESSAGE_ID);
            assertEq(reason, "Amount cannot be zero");
            assertEq(s_receiver.s_failedMessages(MESSAGE_ID), error);
            assertEq(s_receiver.s_processedMessages(MESSAGE_ID), false);
            assertEq(errorData, error);
        }
    }

    function test_ccipReceiveEmitWhenCatchError() public returns (Client.Any2EVMMessage memory message) {
        s_messageCCIP.data = abi.encode(bob, 0);
        vm.prank(address(s_sourceRouter));

        bytes memory error = abi.encodeWithSelector(Errors.CantBeZero.selector);

        vm.expectEmit(true, true, false, true, address(s_receiver));
        emit IReceiver.Receiver__MessageFailed(bob, MESSAGE_ID, error);
        s_receiver.ccipReceive(s_messageCCIP);

        message = s_receiver.getMessageContents(MESSAGE_ID);

        assertEq(message.messageId, MESSAGE_ID);
        assertEq(s_receiver.s_failedMessages(MESSAGE_ID), error);
        assertEq(s_receiver.s_processedMessages(MESSAGE_ID), false);
    }

    function test_ccipReceiveWorks() public {
        uint256 expectedAmount = _calculExpectedAmount(INIT_AMOUNT, s_receiver.s_conversionRatio());

        vm.prank(address(s_sourceRouter));
        vm.expectEmit(true, true, true, false, address(s_receiver));
        emit IReceiver.Receiver__MessageReceived(bob, MESSAGE_ID, INIT_AMOUNT, 0, 0);
        s_receiver.ccipReceive(s_messageCCIP);

        assertEq(s_receiver.getMessageContents(MESSAGE_ID).messageId, 0);
        assertEq(s_receiver.s_failedMessages(MESSAGE_ID), "");
        assertEq(s_receiver.s_processedMessages(MESSAGE_ID), true);
        assertEq(s_stCompTkn.balanceOf(bob), expectedAmount, "Staked amount should match expected amount");
    }
}
