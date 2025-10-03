// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Test, console, console2} from "forge-std/Test.sol";
import {StdInvariant} from "forge-std/StdInvariant.sol";
import {CCIPHelper} from "test/helpers/CCIPHelper.t.sol";
import {StakingHelper} from "test/helpers/StakingHelper.t.sol";
import {CCIPHandlerTest} from "test/invariants/handlers/CCIPHandler.t.sol";

contract CCIPInvariantTest is StdInvariant, CCIPHelper, StakingHelper {
    uint256 constant USER_LENGTH = 20;
    uint256 exTokenAmount = 1e9 * 1e18;
    CCIPHandlerTest ccipHandler;
    address[] users;

    function setUp() public virtual override(CCIPHelper, StakingHelper) {
        super.setUp();
        _initStaking();
        _initCCIP();

        // init users;
        for (uint256 i; i < USER_LENGTH; ++i) {
            address user = vm.addr(i + 1);
            users.push(user);
            deal(address(s_mockExToken), user, exTokenAmount);
            vm.deal(user, INIT_AMOUNT);
        }

        vm.prank(maintainer);
        s_stCompTkn.updateAllowlistedDepositors(address(s_receiver), true);

        vm.prank(operator);
        s_sender.updateWhitelistedRoot(bytes32(0));

        ccipHandler = new CCIPHandlerTest(
            maintainer,
            operator,
            s_mockExToken,
            s_mockCompanyToken,
            s_stCompTkn,
            s_rewardDistributor,
            s_sender,
            s_receiver,
            s_ccipLocalSimulator,
            s_sourceChainSelector,
            s_destinationChainSelector,
            users
        );

        targetContract(address(ccipHandler));
    }

    function invariant_senderDoNotKeepExTokenTokenBalance() external view {
        uint256 senderBalance = s_mockExToken.balanceOf(address(s_sender));
        assertEq(senderBalance, 0, "Sender should not keep ExToken token balance");
    }

    function invariant_companyTokenBalanceEqualTokenSent() external view {
        uint256 receiverBalance = s_mockCompanyToken.totalSupply();
        assertEq(receiverBalance, ccipHandler.ghost_amountSent(), "Receiver balance should be equal to amount sent");
    }

    function invariant_failedMessageProcessedFalse() external view {
        uint256 length = ccipHandler.ghost_failedMessagesLength();

        for (uint256 i = 0; i < length; i++) {
            bytes32 messageId = ccipHandler.ghost_failedMessages(i);
            if (messageId != bytes32(0)) {
                assertEq(s_receiver.s_processedMessages(messageId), false);
                assertNotEq(s_receiver.s_failedMessages(messageId), bytes(""));
            }
        }
    }
}
