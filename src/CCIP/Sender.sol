// SPDX-License-Identifier: BUSL-1.1
pragma solidity 0.8.30;

import {IAccessControl} from "@openzeppelin/contracts/access/IAccessControl.sol";
import {IRouterClient} from "@chainlink/contracts-ccip/contracts/interfaces/IRouterClient.sol";
import {Client} from "@chainlink/contracts-ccip/contracts/libraries/Client.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";
import {MerkleProof} from "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";

import {IERC20Burnable} from "../interfaces/IERC20Burnable.sol";
import {ISender} from "../interfaces/ISender.sol";
import {IAddressProvider} from "../interfaces/IAddressProvider.sol";
import {Roles} from "../libraries/Roles.sol";
import {Errors} from "../libraries/Errors.sol";

/**
 * @title Sender
 * @notice This contract implements the ISender interface to send cross-chain messaging.
 * It allows sending messages to a destination chain, managing allowlists for source, destination chains
 * and sender contracts.
 */
contract Sender is ISender, Initializable, UUPSUpgradeable {
    /*//////////////////////////////////////////////////////////////
                                 TYPES
    //////////////////////////////////////////////////////////////*/

    using SafeERC20 for IERC20;

    /*//////////////////////////////////////////////////////////////
                            STATES VARIABLES
    //////////////////////////////////////////////////////////////*/

    uint256 public constant MINIMUM_BRIDGE_AMOUNT = 1e18;
    address public s_tokenToBridge;
    IRouterClient public s_router;
    bool public s_sponsoredFees = false;
    IAddressProvider public s_addressProvider;
    bytes32 public s_whitelistedMerkleRoot;
    bytes public s_extraArgs;
    mapping(uint64 => bool) public s_allowlistedDestinationChains;

    /*//////////////////////////////////////////////////////////////
                                MODIFIER
    //////////////////////////////////////////////////////////////*/

    /// @notice check that msg.sender has MAINTAINER_ROLE
    modifier onlyMaintainer() {
        bytes32 role = Roles.MAINTAINER_ROLE;
        if (!s_addressProvider.getAccessController().hasRole(role, msg.sender)) {
            revert Errors.CallerNotMaintainer(role, msg.sender);
        }
        _;
    }

    /// @notice check that msg.sender has OPERATOR_ROLE
    modifier onlyOperator() {
        bytes32 role = Roles.OPERATOR_ROLE;
        if (!s_addressProvider.getAccessController().hasRole(role, msg.sender)) {
            revert Sender_NotOperator(role, msg.sender);
        }
        _;
    }

    /// @notice check that the destination chain is allowlisted
    modifier onlyAllowlistedDestinationChain(uint64 destinationChainSelector) {
        if (!s_allowlistedDestinationChains[destinationChainSelector]) {
            revert Sender__UnauthorizedDestinationChain(destinationChainSelector);
        }
        _;
    }

    /// @notice check that msg.sender is whitelisted if the merkle root is set
    modifier onlyWhitelistedIfSetup(bytes32[] calldata _proof) {
        if (s_whitelistedMerkleRoot != bytes32(0)) {
            bytes32 leaf = keccak256(bytes.concat(keccak256(abi.encode(msg.sender))));
            if (!MerkleProof.verify(_proof, s_whitelistedMerkleRoot, leaf)) {
                revert Errors.NotWhitelisted(msg.sender);
            }
        }
        _;
    }

    /*//////////////////////////////////////////////////////////////
                       CONSTRUCTOR / INITIALIZER
    //////////////////////////////////////////////////////////////*/

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    /**
     * @notice Initialize for the Sender contract.
     * @param router The address of the CCIP router according to the chainlink documentation
     * @param addressProvider The address of the address provider contract
     * @param tokenToBridge The token to bridge from the source chain to the destination chain
     */
    function initialize(address router, address tokenToBridge, address addressProvider, bytes memory extraArgs)
        external
        initializer
    {
        if (tokenToBridge == address(0)) {
            revert Errors.AddressCantBeZero();
        }

        if (router == address(0)) {
            revert Errors.AddressCantBeZero();
        }

        s_tokenToBridge = tokenToBridge;
        s_router = IRouterClient(router);
        s_whitelistedMerkleRoot = bytes32("1");
        _setAddressProvider(addressProvider);
        _setExtraArgs(extraArgs);
    }

    /*//////////////////////////////////////////////////////////////
                           EXTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice enable the receive function to receive native token
    receive() external payable {}

    /**
     * @notice This function sends a message to a destination chain.
     * @param destinationChainSelector The selector of the destination chain.
     * @param receiver The address of the receiver contract on the destination chain.
     * @param amount The amount of tokens to send.
     * @param _proof The merkle proof to verify the sender's whitelisting.
     */
    function sendMessage(uint64 destinationChainSelector, address receiver, uint256 amount, bytes32[] calldata _proof)
        external
        payable
        override
        onlyAllowlistedDestinationChain(destinationChainSelector)
        onlyWhitelistedIfSetup(_proof)
        returns (bytes32 messageId)
    {
        if (receiver == address(0)) {
            revert Errors.AddressCantBeZero();
        }

        if (amount < MINIMUM_BRIDGE_AMOUNT) {
            revert Errors.AmountLessThanMin(amount, MINIMUM_BRIDGE_AMOUNT);
        }

        Client.EVM2AnyMessage memory evm2AnyMessage =
            _buildCCIPMessage(receiver, abi.encode(msg.sender, amount), address(0));

        uint256 fees = _estimateFees(evm2AnyMessage, destinationChainSelector);

        if (s_sponsoredFees) {
            if (msg.value > 0) {
                revert Sender__UnexpectedEtherSent(msg.sender, msg.value);
            }

            if (fees > address(this).balance) {
                revert Errors.InsufficientBalance(address(this).balance, fees);
            }
        } else {
            if (msg.value < fees) {
                revert Errors.InsufficientBalance(msg.value, fees);
            }
        }

        IERC20(s_tokenToBridge).safeTransferFrom(msg.sender, address(this), amount);
        IERC20Burnable(s_tokenToBridge).burn(amount);

        messageId = s_router.ccipSend{value: fees}(destinationChainSelector, evm2AnyMessage);
        emit Sender__MessageSent(msg.sender, messageId, amount);
    }

    /// @inheritdoc ISender
    function allowlistDestinationChain(uint64 destinationChainSelector, bool allow) external override onlyMaintainer {
        if (destinationChainSelector == 0) {
            revert Sender__InvalidChainSelector();
        }
        s_allowlistedDestinationChains[destinationChainSelector] = allow;
        emit Sender__DestinationChainAllowlisted(destinationChainSelector, allow);
    }

    /// @inheritdoc ISender
    function updateWhitelistedRoot(bytes32 newRoot) external onlyOperator {
        s_whitelistedMerkleRoot = newRoot;
        emit Sender__WhitelistedRootUpdated(newRoot);
    }

    /// @inheritdoc ISender
    function withdraw(address beneficiary) external override onlyMaintainer {
        if (beneficiary == address(0)) revert Errors.AddressCantBeZero();
        uint256 amount = address(this).balance;

        if (amount == 0) revert Errors.NothingToWithdraw();
        (bool sent,) = beneficiary.call{value: amount}("");

        if (!sent) revert Errors.FailedToWithdraw(beneficiary, amount);
        emit Sender__Withdrawn(beneficiary, amount);
    }

    /// @inheritdoc ISender
    function setAddressProvider(address newAddressProvider) external onlyMaintainer {
        _setAddressProvider(newAddressProvider);
    }

    /// @inheritdoc ISender
    function setSponsoredFees(bool sponsoredFees) external onlyMaintainer {
        _setSponsoredFees(sponsoredFees);
    }

    function setExtraArgs(bytes memory extraArgs) external onlyOperator {
        _setExtraArgs(extraArgs);
    }

    /// @inheritdoc ISender
    function estimateFees(uint64 destinationChainSelector, address receiver, uint256 amount)
        external
        view
        returns (uint256)
    {
        Client.EVM2AnyMessage memory evm2AnyMessage =
            _buildCCIPMessage(receiver, abi.encode(msg.sender, amount), address(0));

        return _estimateFees(evm2AnyMessage, destinationChainSelector);
    }

    /*//////////////////////////////////////////////////////////////
                           INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    function _setAddressProvider(address newAddressProvider) private {
        if (newAddressProvider == address(0)) {
            revert Errors.AddressCantBeZero();
        }
        s_addressProvider = IAddressProvider(newAddressProvider);
        emit Sender__AddressProviderUpdated(newAddressProvider);
    }

    function _setSponsoredFees(bool sponsoredFees) private {
        s_sponsoredFees = sponsoredFees;
        emit Sender__SponsoredFeesUpdated(sponsoredFees);
    }

    function _setExtraArgs(bytes memory extraArgs) private {
        if (extraArgs.length == 0) {
            revert Sender__ExtraArgsLengthZero();
        }
        s_extraArgs = extraArgs;
        emit Sender__ExtraArgsUpdated(extraArgs);
    }

    /**
     * @notice Builds the CCIP message to be sent.
     * @param receiver The address of the receiver contract on the destination chain.
     * @param _data The ABI-encoded data to be sent.
     * @param feeTokenAddress The address of the token to be used for fees, 0 for native token.
     * @return Client.EVM2AnyMessage The constructed CCIP message.
     */
    function _buildCCIPMessage(address receiver, bytes memory _data, address feeTokenAddress)
        private
        view
        returns (Client.EVM2AnyMessage memory)
    {
        return Client.EVM2AnyMessage({
            receiver: abi.encode(receiver),
            data: _data,
            tokenAmounts: new Client.EVMTokenAmount[](0),
            extraArgs: s_extraArgs,
            // extraArgs: Client._argsToBytes(Client.GenericExtraArgsV2({gasLimit: 440_000, allowOutOfOrderExecution: true})),
            feeToken: feeTokenAddress
        });
    }

    function _estimateFees(Client.EVM2AnyMessage memory evm2AnyMessage, uint64 destinationChainSelector)
        private
        view
        returns (uint256)
    {
        return s_router.getFee(destinationChainSelector, evm2AnyMessage);
    }

    function _authorizeUpgrade(address newImplementation) internal override onlyMaintainer {}
}
