// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Client} from "@chainlink/contracts-ccip/contracts/libraries/Client.sol";
import {CCIPStakingSharedTest} from "test/shared/CCIPStakingShared.t.sol";
import {TimeLockPenaltyERC20} from "src/staking/StCompTkn.sol";
import {ERC20Mock} from "test/mocks/ERC20Mock.sol";
import {ISender} from "src/interfaces/ISender.sol";
import {IReceiver} from "src/interfaces/IReceiver.sol";
import {ForkTest} from "test/forks/Fork.t.sol";
import {Roles} from "src/libraries/Roles.sol";

contract CCIPIntegrationForkTest is ForkTest, CCIPStakingSharedTest {
    function setUp() public override(ForkTest, CCIPStakingSharedTest) {
        ForkTest.setUp();
        _initStakingFork();
        _initCCIPFork();

        vm.selectFork(s_sourceFork);
        assert(vm.activeFork() == s_sourceFork);
        vm.prank(USER_MAINTAINER_AMOY);
        s_sender.allowlistDestinationChain(destinationNetworkDetails.chainSelector, true);

        vm.selectFork(s_destinationFork);
        assert(vm.activeFork() == s_destinationFork);

        vm.startPrank(maintainer);
        s_companyToken.grantRole(Roles.MINTER_ROLE, address(s_receiver));
        s_stCompTkn.updateAllowlistedDepositors(address(s_receiver), true);
        vm.stopPrank();
    }

    function _sendMessage(uint64 destinationChain, uint256 amount, address user, bool sponsored)
        internal
        returns (bytes32 messageId)
    {
        s_proof.push(PROOF_BOB);

        address balanceCheck = user;
        uint256 feeAmount = s_sender.estimateFees(destinationChain, address(s_receiver), amount);

        if (sponsored) {
            deal(address(s_sender), feeAmount);
            balanceCheck = address(s_sender);
            vm.prank(USER_MAINTAINER_AMOY);
            vm.expectEmit(false, false, false, true);
            emit ISender.Sender__SponsoredFeesUpdated(true);
            s_sender.setSponsoredFees(true);
        }

        vm.startPrank(user);

        uint256 amountTokenBefore = s_mockExToken.balanceOf(user);
        uint256 balanceBefore = address(balanceCheck).balance;

        vm.expectEmit(true, false, false, true, address(s_sender));
        emit ISender.Sender__MessageSent(bob, bytes32(0), SEND_AMOUNT);

        messageId = s_sender.sendMessage{value: sponsored ? 0 : feeAmount}(
            destinationChain, address(s_receiver), amount, s_proof
        );

        vm.stopPrank();

        assertEq(amountTokenBefore - amount, s_mockExToken.balanceOf(user));
        if (!sponsored) {
            assertEq(balanceBefore, balanceCheck.balance + feeAmount);
        }
    }

    function test_VerifySetup() external {
        // Polygon
        vm.selectFork(s_sourceFork);
        //forgefmt: disable-start
        assertEq(vm.activeFork(), s_sourceFork, "Active fork is not Amoy");
        assertNotEq(address(s_sender), address(0), "Sender is not deployed");
        assertEq(s_sender.s_tokenToBridge(), address(s_mockExToken), "Token to bridge is not set correctly");
        assertEq(address(s_sender.s_router()), sourceNetworkDetails.routerAddress, "Router is not set correctly");
        assertEq(address(s_sender.s_addressProvider()), ADDRESS_PROVIDER_AMOY, "Address provider is not set correctly");
        //forgefmt: disable-end

        // Base
        vm.selectFork(s_destinationFork);
        //forgefmt: disable-start
        assertEq(vm.activeFork(), s_destinationFork, "Active fork is not Base sepolia");
        assertNotEq(address(s_receiver), address(0), "Receiver is not deployed");
        assertEq(address(s_receiver.getRouter()), destinationNetworkDetails.routerAddress, "Router is not set correctly");
        assertEq(address(s_receiver.i_token()), address(s_companyToken), "Token is not set correctly");
        assertEq(address(s_receiver.s_addressProvider()), address(s_addressProvider), "Address provider is not set correctly");
        assertEq(s_receiver.s_allowlistedSenders(address(s_sender)), true, "Sender is not set correctly");
        assertEq(s_receiver.s_allowlistedSourceChains(sourceNetworkDetails.chainSelector), true, "Source chain is not set correctly");
        //forgefmt: disable-end
    }

    function test_SendCCIPMessageWorksWhenUnsponsoredFee() public {
        vm.selectFork(s_sourceFork);

        deal(address(s_mockExToken), address(bob), SEND_AMOUNT);
        deal(bob, INIT_AMOUNT);

        vm.prank(bob);
        ERC20Mock(s_mockExToken).approve(address(s_sender), SEND_AMOUNT);

        bytes32 messageId = _sendMessage({
            user: bob,
            destinationChain: destinationNetworkDetails.chainSelector,
            amount: SEND_AMOUNT,
            sponsored: false
        });

        vm.expectEmit(true, true, false, false, address(s_receiver));
        emit IReceiver.Receiver__MessageReceived(bob, messageId, 0, 0, 0);
        s_ccipLocalSimulatorFork.switchChainAndRouteMessage(s_destinationFork);

        uint256 amountStaked = (((SEND_AMOUNT * s_receiver.s_conversionRatio()) / 1e18) * 108) / 100;

        assertEq(s_stCompTkn.balanceOf(bob), amountStaked);
        assertEq(s_companyToken.balanceOf(address(s_stCompTkn)), amountStaked);
    }

    function test_SendCCIPMessageWorksWhenSponsoredFee() external {
        vm.selectFork(s_sourceFork);

        deal(address(s_mockExToken), address(bob), SEND_AMOUNT);

        vm.prank(bob);
        ERC20Mock(s_mockExToken).approve(address(s_sender), SEND_AMOUNT);

        bytes32 messageId = _sendMessage({
            user: bob,
            destinationChain: destinationNetworkDetails.chainSelector,
            amount: SEND_AMOUNT,
            sponsored: true
        });

        vm.expectEmit(true, true, false, false, address(s_receiver));
        emit IReceiver.Receiver__MessageReceived(bob, messageId, 0, 0, 0);
        s_ccipLocalSimulatorFork.switchChainAndRouteMessage(s_destinationFork);

        uint256 amountStaked = (((SEND_AMOUNT * s_receiver.s_conversionRatio()) / 1e18) * 108) / 100;

        assertEq(s_stCompTkn.balanceOf(bob), amountStaked);
        assertEq(s_companyToken.balanceOf(address(s_stCompTkn)), amountStaked);
    }

    function test_failedMessage() public returns (bytes32 messageId) {
        bytes memory expectedError = abi.encode("Error", "ERROR CCIP");

        vm.prank(maintainer);
        s_receiver.setInError();

        vm.selectFork(s_sourceFork);

        deal(address(s_mockExToken), address(bob), SEND_AMOUNT);
        vm.prank(bob);
        ERC20Mock(s_mockExToken).approve(address(s_sender), SEND_AMOUNT);

        messageId = _sendMessage({
            user: bob,
            destinationChain: destinationNetworkDetails.chainSelector,
            amount: SEND_AMOUNT,
            sponsored: true
        });

        vm.expectEmit(true, true, false, true, address(s_receiver));
        emit IReceiver.Receiver__MessageFailed(bob, messageId, expectedError);

        s_ccipLocalSimulatorFork.switchChainAndRouteMessage(s_destinationFork);

        vm.prank(maintainer);
        s_receiver.setInError();

        Client.Any2EVMMessage memory message = s_receiver.getMessageContents(messageId);

        assertEq(message.messageId, messageId, "Message ID should match");
        assertEq(s_receiver.s_processedMessages(messageId), false, "Message should not be processed");
        assertEq(s_receiver.s_failedMessages(messageId), expectedError, "Failed message data should match");
        assertEq(s_stCompTkn.balanceOf(bob), 0, "No amount should be minted for failed message");
        assertEq(s_companyToken.balanceOf(address(s_stCompTkn)), 0);
    }

    function test_retryFailedMessage() external {
        uint256 expectedAmount = _calculExpectedAmount(SEND_AMOUNT, s_receiver.s_conversionRatio());

        bytes32 messageId = test_failedMessage();

        vm.startPrank(operator);

        vm.expectEmit(true, false, true, false, address(s_receiver));
        emit IReceiver.Receiver__MessageReceived(bob, messageId, SEND_AMOUNT, expectedAmount, 0);

        s_receiver.retryFailedMessage(messageId);
        vm.stopPrank();

        Client.Any2EVMMessage memory message = s_receiver.getMessageContents(messageId);

        assertEq(message.messageId, "", "Message ID should be empty");
        assertEq(s_receiver.s_processedMessages(messageId), true, "Message should be processed");
        assertEq(s_receiver.s_failedMessages(messageId), bytes(""), "Failed message data should match");
        assertEq(s_stCompTkn.balanceOf(bob), expectedAmount, "Staked amount should match expected amount");
        assertEq(
            s_companyToken.balanceOf(address(s_stCompTkn)), expectedAmount, "Staked amount should match expected amount"
        );
    }

    function test_withdraw() external {
        test_SendCCIPMessageWorksWhenUnsponsoredFee();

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

        assertEq(s_companyToken.balanceOf(bob), amountToWithdraw, "Withdrawn amount should match requested amount");
        assertEq(s_companyToken.balanceOf(address(s_stCompTkn)), 0, "Staked token balance should be zero");
    }
}
