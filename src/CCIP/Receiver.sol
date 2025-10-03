// SPDX-License-Identifier: BUSL-1.1
pragma solidity 0.8.30;

import {CCIPReceiver} from "@chainlink/contracts-ccip/contracts/applications/CCIPReceiver.sol";
import {Client} from "@chainlink/contracts-ccip/contracts/libraries/Client.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

import {ICompanyToken} from "../interfaces/ICompanyToken.sol";
import {IReceiver} from "../interfaces/IReceiver.sol";
import {IAddressProvider} from "../interfaces/IAddressProvider.sol";
import {IStCompTkn} from "../interfaces/IStCompTkn.sol";
import {MathsLib} from "../libraries/MathsLib.sol";
import {Roles} from "../libraries/Roles.sol";
import {Errors} from "../libraries/Errors.sol";

contract Receiver is CCIPReceiver, IReceiver, ReentrancyGuard {
    /*//////////////////////////////////////////////////////////////
                                  TYPE
    //////////////////////////////////////////////////////////////*/

    using MathsLib for uint256;

    /*//////////////////////////////////////////////////////////////
                            STATES VARIABLES
    //////////////////////////////////////////////////////////////*/

    bool public inError = false;
    bool public inCustomError = false;
    bool public inPanic = false;

    uint256 public constant PRECISION = 1e18;
    uint256 public constant BONUS_PRECISION = 100;
    address public immutable i_token;
    address public immutable i_stCompTkn;

    IAddressProvider public s_addressProvider;
    uint256 public s_conversionRatio = 1e18;

    mapping(uint64 => bool) public s_allowlistedSourceChains;
    mapping(address => bool) public s_allowlistedSenders;

    mapping(bytes32 messageId => bool isProcessed) public s_processedMessages;
    mapping(bytes32 messageId => bytes errorData) public s_failedMessages;
    mapping(bytes32 messageId => Client.Any2EVMMessage content) public s_messageContents;

    /*//////////////////////////////////////////////////////////////
                                MODIFIER
    //////////////////////////////////////////////////////////////*/

    function setInError() external {
        inError = !inError;
    }

    function setInCustomError() external {
        inCustomError = !inCustomError;
    }

    function setInPanicError() external {
        inPanic = !inPanic;
    }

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
            revert Errors.CallerNotOperator(role, msg.sender);
        }
        _;
    }

    /// @notice check that the source chain and the sender are allowlisted
    modifier onlyAllowlisted(uint64 sourceChainSelector, address sender) {
        if (!s_allowlistedSourceChains[sourceChainSelector]) {
            revert Receiver__UnauthorizedSourceChain(sourceChainSelector);
        }

        if (!s_allowlistedSenders[sender]) {
            revert Receiver__UnauthorizedSender(sender);
        }
        _;
    }

    /// @notice check that the caller is the receiver (address(this))
    modifier onlyReceiver() {
        if (msg.sender != address(this)) {
            revert Receiver__CallerNotReceiver(msg.sender);
        }
        _;
    }

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    constructor(
        address stCompTkn,
        address router,
        address token,
        address addressProvider,
        address sender,
        uint64 sourceChain
    ) CCIPReceiver(router) {
        if (token == address(0)) {
            revert Errors.AddressCantBeZero();
        }

        if (stCompTkn == address(0)) {
            revert Errors.AddressCantBeZero();
        }

        i_stCompTkn = stCompTkn;
        i_token = token;

        _setAddressProvider(addressProvider);
        _setAllowlistSender(sender, true);
        _setAllowlistSourceChain(sourceChain, true);
    }

    /*//////////////////////////////////////////////////////////////
                           EXTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice This function is called by the CCIP router to receive messages
     * @dev It processes the message and increment the amount of tokens to the destination user address.
     * @dev It catches any errors that occur during the processing of the message and handles them
     * accordingly by storing the error data and emitting an event.
     * @param any2EvmMessage The message coming from the source chain
     */
    function ccipReceive(Client.Any2EVMMessage calldata any2EvmMessage)
        external
        override
        onlyRouter
        onlyAllowlisted(any2EvmMessage.sourceChainSelector, abi.decode(any2EvmMessage.sender, (address)))
    {
        try this.processMessage(any2EvmMessage) {
            //
        } catch Panic(uint256 errorCode) {
            _handleFailedMessage(any2EvmMessage, abi.encode("Panic", errorCode));
        } catch Error(string memory reason) {
            _handleFailedMessage(any2EvmMessage, abi.encode("Error", reason));
        } catch (bytes memory err) {
            _handleFailedMessage(any2EvmMessage, err);
        }
    }

    /// @inheritdoc IReceiver
    function retryFailedMessage(bytes32 messageId) external override onlyOperator {
        if (s_failedMessages[messageId].length == 0) {
            revert Receiver__MessageNotFailed(messageId);
        }

        Client.Any2EVMMessage memory any2EvmMessage = s_messageContents[messageId];

        delete s_failedMessages[messageId];
        delete s_messageContents[messageId];

        _ccipReceive(any2EvmMessage);
    }

    /**
     * @notice This function processes the message received from the CCIP router
     * @param any2EvmMessage The message coming from the source chain
     */
    function processMessage(Client.Any2EVMMessage memory any2EvmMessage) external onlyReceiver {
        _ccipReceive(any2EvmMessage);
    }

    /// @inheritdoc IReceiver
    function setAddressProvider(address addressProvider) external override onlyMaintainer {
        _setAddressProvider(addressProvider);
    }

    /// @inheritdoc IReceiver
    function setAllowlistSourceChain(uint64 sourceChainSelector, bool allow) external override onlyMaintainer {
        _setAllowlistSourceChain(sourceChainSelector, allow);
    }

    /// @inheritdoc IReceiver
    function setAllowlistSender(address sender, bool allow) external override onlyMaintainer {
        _setAllowlistSender(sender, allow);
    }

    /// @inheritdoc IReceiver
    function setConversionRatio(uint256 ratio) external override onlyMaintainer {
        _setConversionRatio(ratio);
    }

    /**
     * @notice This function returns the contents of a message by its ID
     * @param messageId The ID of the message
     * @return The contents of the message
     */
    function getMessageContents(bytes32 messageId) external view returns (Client.Any2EVMMessage memory) {
        return s_messageContents[messageId];
    }

    /// @inheritdoc IReceiver
    function getConvertedAmount(uint256 amount)
        external
        view
        returns (uint256 convertedAmount, uint256 finalAmount, uint256 bonusPercentage)
    {
        return _calculateConversion(amount);
    }

    /*//////////////////////////////////////////////////////////////
                           INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice This function is called by the CCIP router to receive messages
     * @param any2EvmMessage The message coming from the source chain
     */
    function _ccipReceive(Client.Any2EVMMessage memory any2EvmMessage) internal virtual override {
        (address userSource, uint256 amount) = abi.decode(any2EvmMessage.data, (address, uint256));

        //TODO remove for production
        if (inError) {
            revert("ERROR CCIP");
        } else if (inCustomError) {
            revert Errors.AddressCantBeZero();
        } else if (inPanic) {
            assert(false);
        }

        s_processedMessages[any2EvmMessage.messageId] = true;

        (uint256 convertedAmount, uint256 finalAmount, uint256 bonusPercentage) = _calculateConversion(amount);

        emit Receiver__MessageReceived(
            userSource, any2EvmMessage.messageId, convertedAmount, finalAmount, bonusPercentage
        );

        ICompanyToken(i_token).mint(i_stCompTkn, finalAmount);
        IstCompTkn(i_stCompTkn).depositFor(finalAmount, userSource);
    }

    /**
     * @notice This function handles a failed message by storing the error data and emitting an event
     * @param any2EvmMessage The message that failed
     * @param errorData The error data to store
     */
    function _handleFailedMessage(Client.Any2EVMMessage calldata any2EvmMessage, bytes memory errorData) private {
        (address userSource) = abi.decode(any2EvmMessage.data, (address));

        s_failedMessages[any2EvmMessage.messageId] = errorData;
        s_messageContents[any2EvmMessage.messageId] = any2EvmMessage;

        emit Receiver__MessageFailed(userSource, any2EvmMessage.messageId, errorData);
        return;
    }

    function _setAddressProvider(address addressProvider) private {
        if (addressProvider == address(0)) {
            revert Errors.AddressCantBeZero();
        }
        s_addressProvider = IAddressProvider(addressProvider);
        emit Receiver__AddressProviderUpdated(addressProvider);
    }

    function _setAllowlistSourceChain(uint64 sourceChainSelector, bool allow) private {
        if (sourceChainSelector == 0) {
            revert Receiver__InvalidChainSelector();
        }
        s_allowlistedSourceChains[sourceChainSelector] = allow;
        emit Receiver__SourceChainAllowlisted(sourceChainSelector, allow);
    }

    function _setAllowlistSender(address sender, bool allow) private {
        if (sender == address(0)) {
            revert Errors.AddressCantBeZero();
        }
        s_allowlistedSenders[sender] = allow;
        emit Receiver__SenderAllowlisted(sender, allow);
    }

    function _setConversionRatio(uint256 ratio) private {
        if (ratio == 0) {
            revert Errors.CantBeZero();
        }
        s_conversionRatio = ratio;
        emit Receiver__ConversionRatioUpdated(ratio);
    }

    /**
     * @notice This function calculates the conversion of the amount based on the conversion ratio
     * @param amount The amount to convert
     * @return _amount The converted amount
     * @return finalAmount The final amount after applying the bonus
     * @return bonusPercentage The bonus percentage applied
     */
    function _calculateConversion(uint256 amount)
        private
        view
        returns (uint256 _amount, uint256 finalAmount, uint256 bonusPercentage)
    {
        if (amount == 0) {
            revert Errors.CantBeZero();
        }

        if (amount > 100_000e18) {
            bonusPercentage = 115; // 15% bonus
        } else if (amount > 50_000e18) {
            bonusPercentage = 112; // 12% bonus
        } else if (amount > 10_000e18) {
            bonusPercentage = 110; // 10% bonus
        } else {
            bonusPercentage = 108; // 8% bonus
        }

        _amount = amount.wadMulDown(s_conversionRatio);
        finalAmount = _amount.mulDivDown(bonusPercentage, BONUS_PRECISION);
    }
}
