// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Test, console, console2} from "forge-std/Test.sol";
import {ERC20Mock} from "../../mocks/ERC20Mock.sol";
import {CompanyToken} from "script/02_CompanyToken.s.sol";
import {StCompTkn} from "script/03_StCompTkn.s.sol";
import {RewardDistributor} from "script/04_RewardDistributor.s.sol";
import {Sender} from "script/05_Sender.s.sol";
import {Receiver} from "script/06_Receiver.s.sol";
import {CCIPLocalSimulator} from "@chainlink/local/src/ccip/CCIPLocalSimulator.sol";

import {Client} from "@chainlink/contracts-ccip/contracts/libraries/Client.sol";

contract CCIPHandlerTest is Test {
    address i_maintainer;
    address i_operator;
    ERC20Mock immutable i_mockExToken;
    ERC20Mock immutable i_companyToken;
    StCompTkn immutable i_stCompTkn;
    RewardDistributor immutable i_rewardDistributor;
    Sender immutable i_sender;
    Receiver immutable i_receiver;
    CCIPLocalSimulator immutable i_ccipLocalSimulator;
    uint64 i_sourceChainSelector;
    uint64 i_destinationChainSelector;

    address[] actors;
    address currentActor;
    bytes32[] proofs;

    uint256 public ghost_amountSent;
    uint256 public ghost_failedAmount;
    bytes32[] public ghost_failedMessages;
    uint256 public ghost_failedMessagesLength;

    modifier useActors(uint256 actorSeed) {
        currentActor = actors[bound(actorSeed, 0, actors.length - 1)];
        _;
    }

    constructor(
        address _maintainer,
        address _operator,
        ERC20Mock _mockExToken,
        ERC20Mock _companyToken,
        StCompTkn _stCompTkn,
        RewardDistributor _rewardDistributor,
        Sender _sender,
        Receiver _receiver,
        CCIPLocalSimulator _ccipLocalSimulator,
        uint64 _sourceChainSelector,
        uint64 _destinationChainSelector,
        address[] memory _actors
    ) {
        i_maintainer = _maintainer;
        i_operator = _operator;
        i_mockExToken = _mockExToken;
        i_companyToken = _companyToken;
        i_stCompTkn = _stCompTkn;
        i_rewardDistributor = _rewardDistributor;
        i_sender = _sender;
        i_receiver = _receiver;
        i_ccipLocalSimulator = _ccipLocalSimulator;
        i_sourceChainSelector = _sourceChainSelector;
        i_destinationChainSelector = _destinationChainSelector;
        actors = _actors;
    }

    function _setError(uint256 _errorTypeSeed) private {
        if (_errorTypeSeed == 0) {
            i_receiver.setInError();
        } else if (_errorTypeSeed == 1) {
            i_receiver.setInCustomError();
        } else {
            i_receiver.setInPanicError();
        }
    }

    function sendMessage(uint256 _amount, uint256 _actorSeed) public useActors(_actorSeed) {
        uint256 actorBalance = i_mockExToken.balanceOf(currentActor);

        if (actorBalance < 1e18) {
            return;
        }

        _amount = bound(_amount, 1e18, i_mockExToken.balanceOf(currentActor));

        vm.startPrank(currentActor);
        i_mockExToken.approve(address(i_sender), _amount);
        i_sender.sendMessage({
            destinationChainSelector: i_destinationChainSelector,
            receiver: address(i_receiver),
            amount: _amount,
            _proof: proofs
        });

        (, uint256 finalAmount,) = i_receiver.getConvertedAmount(_amount);

        ghost_amountSent += finalAmount;
        vm.stopPrank();
    }

    function failMessage(uint256 _amount, uint256 _actorSeed, uint256 _errorTypeSeed) public useActors(_actorSeed) {
        _errorTypeSeed = bound(_errorTypeSeed, 0, 2);

        uint256 actorBalance = i_mockExToken.balanceOf(currentActor);

        if (actorBalance < 1e18) {
            return;
        }

        _amount = bound(_amount, 1e18, i_mockExToken.balanceOf(currentActor));

        vm.prank(i_maintainer);
        _setError(_errorTypeSeed);

        vm.startPrank(currentActor);
        i_mockExToken.approve(address(i_sender), _amount);
        bytes32 messageId = i_sender.sendMessage({
            destinationChainSelector: i_destinationChainSelector,
            receiver: address(i_receiver),
            amount: _amount,
            _proof: proofs
        });
        vm.stopPrank();

        vm.prank(i_maintainer);
        _setError(_errorTypeSeed);

        ghost_failedMessages.push(messageId);
        ghost_failedMessagesLength++;
        ghost_failedAmount += _amount;
    }

    function retryFailedMessage(uint256 _seedFailedMessage) external {
        if (ghost_failedMessages.length == 0) {
            return;
        }

        uint256 index = bound(_seedFailedMessage, 0, ghost_failedMessages.length - 1);
        bytes32 messageId = ghost_failedMessages[index];

        if (messageId == bytes32(0)) {
            return; // Skip if the message is already retried
        }

        Client.Any2EVMMessage memory message = i_receiver.getMessageContents(messageId);
        (, uint256 amount) = abi.decode(message.data, (address, uint256));

        vm.prank(i_operator);
        i_receiver.retryFailedMessage(messageId);

        (, uint256 finalAmount,) = i_receiver.getConvertedAmount(amount);

        ghost_failedMessages[index] = bytes32(0);
        ghost_failedAmount -= amount;
        ghost_amountSent += finalAmount;
    }
}
