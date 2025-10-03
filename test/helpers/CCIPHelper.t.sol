// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Test, console, console2} from "forge-std/Test.sol";
import {BaseTest, Errors} from "test/Base.t.sol";
import {SenderScript, Sender} from "script/05_Sender.s.sol";
import {ReceiverScript, Receiver} from "script/06_Receiver.s.sol";
import {CCIPLocalSimulator, IRouterClient} from "@chainlink/local/src/ccip/CCIPLocalSimulator.sol";
import {CCIPLocalSimulatorFork, Register} from "@chainlink/local/src/ccip/CCIPLocalSimulatorFork.sol";
import {Client} from "@chainlink/contracts-ccip/contracts/libraries/Client.sol";

contract CCIPHelper is BaseTest {
    /// @notice MerkleRoot generate with utils/MerkleProof.t.ts script (whitelisting users bob & eve);
    bytes32 constant MERKLE_ROOT = 0xe61d74091f5e90a3f848ac56a9d0f8c277565407e559a252d7e877bd96a08569;
    /// @notice Proof generate with utils/MerkleProof.t.ts script (proof for user bob);
    bytes32 constant PROOF_BOB = 0x68a111560bac738d202dd1cb92633026df6d2022f075a73497bd57bcebe5a1b8;
    uint256 constant SEND_AMOUNT = 2 ether;
    bytes32 constant MESSAGE_ID = "12345";

    CCIPLocalSimulator s_ccipLocalSimulator;
    CCIPLocalSimulatorFork s_ccipLocalSimulatorFork;

    Register.NetworkDetails sourceNetworkDetails;
    Register.NetworkDetails destinationNetworkDetails;

    IRouterClient s_sourceRouter;
    IRouterClient s_destinationRouter;

    uint64 s_sourceChainSelector;
    uint64 s_destinationChainSelector;

    bytes32[] s_proof;

    Client.Any2EVMMessage s_messageCCIP;
    Client.EVMTokenAmount[] s_destTokenAmounts;

    function setUp() public virtual override {
        super.setUp();
        console.log("Setting up CCIPSharedTest...");
    }

    function _initCCIP() internal virtual {
        console.log("Initializing CCIP...");

        if (address(s_addressProvider) == address(0)) {
            revert Errors.AddressCantBeZero();
        }

        if (address(s_stCompTkn) == address(0)) {
            revert Errors.AddressCantBeZero();
        }

        if (address(s_mockExToken) == address(0)) {
            revert Errors.AddressCantBeZero();
        }

        s_ccipLocalSimulator = new CCIPLocalSimulator();
        /// @notice get configuration from simulator
        //forgefmt: disable-next-item
        (uint64 chainSelector_, 
        IRouterClient sourceRouter_, 
        IRouterClient destinationRouter_,,,,) 
        = s_ccipLocalSimulator.configuration();

        s_sourceRouter = sourceRouter_;
        s_destinationRouter = destinationRouter_;

        s_destinationChainSelector = chainSelector_;
        s_sourceChainSelector = chainSelector_;

        vm.startPrank(maintainer);

        ///@notice Sender init
        _deploySender(address(sourceRouter_), address(s_mockExToken), address(s_addressProvider));
        deal(address(s_sender), 20 ether);
        s_sender.allowlistDestinationChain(s_destinationChainSelector, true);

        ///@notice Receiver init
        _deployReceiver(
            address(s_stCompTkn),
            address(destinationRouter_),
            address(s_mockCompanyToken),
            address(s_addressProvider),
            address(s_sender),
            s_sourceChainSelector
        );

        s_receiver.setAllowlistSourceChain(s_sourceChainSelector, true);
        s_receiver.setAllowlistSender(address(s_sender), true);
        vm.stopPrank();

        vm.prank(operator);
        s_sender.updateWhitelistedRoot(MERKLE_ROOT);
        s_proof.push(PROOF_BOB);
    }

    function _initCCIPFork() internal virtual {
        if (address(s_addressProvider) == address(0)) {
            revert Errors.AddressCantBeZero();
        }

        if (address(s_stCompTkn) == address(0)) {
            revert Errors.AddressCantBeZero();
        }

        /// @notice source init
        vm.selectFork(s_sourceFork);

        if (address(s_mockExToken) == address(0)) {
            revert Errors.AddressCantBeZero();
        }

        s_ccipLocalSimulatorFork = new CCIPLocalSimulatorFork();
        vm.makePersistent(address(s_ccipLocalSimulatorFork));
        sourceNetworkDetails = s_ccipLocalSimulatorFork.getNetworkDetails(block.chainid);

        vm.startPrank(maintainer);
        _deploySender(
            address(sourceNetworkDetails.routerAddress), address(s_mockExToken), address(ADDRESS_PROVIDER_AMOY)
        );
        deal(address(s_sender), 20 ether);
        vm.stopPrank();

        console.log("Sender deployed at:", address(s_sender));

        vm.prank(OPERATOR_AMOY);
        s_sender.updateWhitelistedRoot(MERKLE_ROOT);

        /// @notice destination init
        vm.selectFork(s_destinationFork);
        destinationNetworkDetails = s_ccipLocalSimulatorFork.getNetworkDetails(block.chainid);

        vm.startPrank(maintainer);
        _deployReceiver(
            address(s_stCompTkn),
            destinationNetworkDetails.routerAddress,
            address(s_companyToken),
            address(s_addressProvider),
            address(s_sender),
            sourceNetworkDetails.chainSelector
        );
        s_receiver.setAllowlistSender(address(s_sender), true);
        vm.stopPrank();
    }

    function _initMessageCCIP() internal {
        s_messageCCIP.messageId = MESSAGE_ID;
        s_messageCCIP.sourceChainSelector = s_sourceChainSelector;
        s_messageCCIP.sender = abi.encode(address(s_sender));
        s_messageCCIP.data = abi.encode(bob, INIT_AMOUNT);
        s_messageCCIP.destTokenAmounts = s_destTokenAmounts;
    }

    function _decodeError(bytes memory errorData) internal pure returns (uint256 errorCode, string memory reason) {
        (string memory errorType) = abi.decode(errorData, (string));
        console.log(errorType);

        if (keccak256(bytes(errorType)) == keccak256("Panic")) {
            (, errorCode) = abi.decode(errorData, (string, uint256));
            console.log("PANIC :: ERROR CODE", errorCode);
        } else if (keccak256(bytes(errorType)) == keccak256("Error")) {
            (, reason) = abi.decode(errorData, (string, string));
            console.log("ERROR :: ERROR CODE", errorCode);
        } else {
            console.log("ERROR :: UNKNOWN");
        }
    }

    function _calculExpectedAmount(uint256 amount, uint256 conversionRatio) internal pure returns (uint256) {
        uint256 bonusPercentage;
        uint256 finalAmount;

        if (amount >= 100_000e18) {
            bonusPercentage = 115; // 15% bonus
        } else if (amount >= 50_000e18) {
            bonusPercentage = 112; // 12% bonus
        } else if (amount >= 10_000e18) {
            bonusPercentage = 110; // 10% bonus
        } else {
            bonusPercentage = 108; // 8% bonus
        }

        finalAmount = (((amount * conversionRatio) / 1e18) * bonusPercentage) / 100;

        return finalAmount;
    }
}
