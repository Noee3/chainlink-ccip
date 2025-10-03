// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Test, console, console2} from "forge-std/Test.sol";
import {AccessControllerScript, AccessController} from "script/00_AccessController.s.sol";
import {AddressProviderScript, AddressProvider} from "script/01_AddressProvider.s.sol";
import {CompanyTokenScript, CompanyToken} from "script/02_CompanyToken.s.sol";
import {StCompTknScript, StCompTkn} from "script/03_StCompTkn.s.sol";
import {RewardDistributorScript, RewardDistributor} from "script/04_RewardDistributor.s.sol";
import {SenderScript, Sender} from "script/05_Sender.s.sol";
import {ReceiverScript, Receiver} from "script/06_Receiver.s.sol";
import {ERC20Mock} from "../mocks/ERC20Mock.sol";
import {CCIPLocalSimulatorFork, Register} from "@chainlink/local/src/ccip/CCIPLocalSimulatorFork.sol";
import {CommonBase} from "forge-std/Base.sol";

/**
 * @title Contracts
 * @notice This contract serves as a base for deploying and managing the main contracts used in test.
 */
abstract contract Contracts is CommonBase {
    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/

    address internal constant USER_MAINTAINER_AMOY = "0x";
    address internal constant OPERATOR_AMOY = "0x";
    address internal constant EXTOKEN_AMOY = "0x"; // EXTOKEN on amoy
    address internal constant ADDRESS_PROVIDER_AMOY = "Ox"; // Address provider on amoy

    /// @notice Main contracts
    AccessControllerScript internal s_accessControllerScript;
    AddressProviderScript internal s_addressProviderScript;
    AccessController internal s_accessController;
    AddressProvider internal s_addressProvider;

    /// @notice CCIP contracts
    SenderScript internal s_senderScript;
    ReceiverScript internal s_receiverScript;
    Receiver internal s_receiver;
    Sender internal s_sender;

    /// @notice Staking contracts
    StCompTknScript internal s_stCompTknScript;
    StCompTkn internal s_stCompTkn;
    RewardDistributorScript internal s_rewardDistributorScript;
    RewardDistributor internal s_rewardDistributor;

    /// @notice Token contracts
    CompanyTokenScript internal s_companyTokenScript;
    CompanyToken internal s_companyToken;

    /// @notice Mock tokens used in tests
    ERC20Mock internal s_mockExToken;
    ERC20Mock internal s_mockCompanyToken;
    ERC20Mock internal s_mockUsdcToken;

    /*//////////////////////////////////////////////////////////////
                           INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Function to label an address with a specific label.
    function _toLabel(address addr, string memory label) internal {
        vm.label({account: addr, newLabel: label});
    }

    /**
     * @notice Initializes the AccessController contracts.
     * @param maintainer The address of the maintainer.
     */
    function _deployAccessController(address maintainer) internal {
        s_accessControllerScript = new AccessControllerScript();
        s_accessController = s_accessControllerScript.deployContract(maintainer);
        _toLabel(address(s_accessController), type(AccessController).name);
    }

    /**
     * @notice Initializes the AddressProvider contract.
     */
    function _deployAddressProvider(address accessController) internal {
        s_addressProviderScript = new AddressProviderScript();
        s_addressProvider = s_addressProviderScript.deployContract(address(accessController));
        _toLabel(address(s_addressProvider), type(AddressProvider).name);
    }

    /**
     * @notice Initializes the CompanyToken contract.
     */
    function _deployCompanyToken(address maintainer) internal {
        s_companyTokenScript = new CompanyTokenScript();
        s_companyToken = s_companyTokenScript.deployContract(maintainer);
        _toLabel(address(s_companyToken), type(CompanyToken).name);
    }

    /**
     * @notice Initializes the Sender contract.
     * @param router The address of the router.
     * @param token The address of the token.
     * @param addressProvider The address of the AddressProvider.
     */
    function _deploySender(address router, address token, address addressProvider) internal {
        s_senderScript = new SenderScript();
        s_sender = s_senderScript.deployContract(router, token, addressProvider);
        _toLabel(address(s_sender), type(Sender).name);
    }

    /**
     * @notice Initializes the Receiver contract.
     * @param router The address of the router.
     * @param token The address of the token to mint.
     * @param addressProvider The address of the AddressProvider.
     * @param sender The address of the Sender contract.
     * @param sourceChain The source chain identifier.
     */
    function _deployReceiver(
        address stCompTkn,
        address router,
        address token,
        address addressProvider,
        address sender,
        uint64 sourceChain
    ) internal returns (address) {
        s_receiverScript = new ReceiverScript();
        s_receiver = s_receiverScript.deployContract(stCompTkn, router, token, addressProvider, sender, sourceChain);
        _toLabel(address(s_receiver), type(Receiver).name);
        return address(s_receiver);
    }

    /**
     * @notice Initializes the stCompTkn contract.
     * @param underlying The address of the underlying token that is being locked (e.g., CompanyToken).
     * @param addressProvider The address of the AddressProvider contract.
     * @param timeLockDuration The duration for which tokens are time-locked.
     */
    function _deployStCompTkn(address underlying, address addressProvider, uint64 timeLockDuration) internal {
        s_stCompTknScript = new stCompTknScript();
        s_stCompTkn = s_stCompTknScript.deployContract(underlying, addressProvider, timeLockDuration);
        _toLabel(address(s_stCompTkn), type(stCompTkn).name);
    }

    /**
     * @notice Initializes the RewardDistributor contract.
     * @param token The address of the token used for rewards (e.g., USDC).
     * @param addressProvider The address of the AddressProvider contract.
     */
    function _deployRewardDistributor(address token, address addressProvider) internal {
        s_rewardDistributorScript = new RewardDistributorScript();
        s_rewardDistributor = s_rewardDistributorScript.deployContract(token, addressProvider);
        _toLabel(address(s_rewardDistributor), type(RewardDistributor).name);
    }
}
