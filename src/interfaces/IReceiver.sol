// SPDX-License-Identifier: BUSL-1.1
pragma solidity 0.8.30;

interface IReceiver {
    /*//////////////////////////////////////////////////////////////
                                ERRORS
    //////////////////////////////////////////////////////////////*/

    error Receiver__UnauthorizedSourceChain(uint64 sourceChainSelector);
    error Receiver__UnauthorizedSender(address sender);
    error Receiver__CallerNotReceiver(address caller);
    error Receiver__MessageNotFailed(bytes32 messageId);
    error Receiver__InvalidChainSelector();

    /*//////////////////////////////////////////////////////////////
                                EVENTS
    //////////////////////////////////////////////////////////////*/

    //forgefmt: disable-start
    event Receiver__MessageReceived(address indexed userSource, bytes32 indexed messageId, uint256 amount, uint256 finalAmount, uint256 bonusPercentage);
    event Receiver__MessageFailed(address indexed userSource, bytes32 indexed messageId, bytes errorData);
    //forgefmt: disable-end
    event Receiver__AddressProviderUpdated(address newAddressProvider);
    event Receiver__SourceChainAllowlisted(uint64 sourceChainSelector, bool allow);
    event Receiver__SenderAllowlisted(address contractSender, bool allow);
    event Receiver__ConversionRatioUpdated(uint256 newConversionRatio);

    /*//////////////////////////////////////////////////////////////
                               FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice This function allows protocole to retry failed message
     * @param messageId The ID of the message to retry
     */
    function retryFailedMessage(bytes32 messageId) external;

    /**
     * @notice This function updates the allowlist for receiving from a source chain
     * @param sourceChainSelector The selector of the source chain
     * @param allow The permission
     */
    function setAllowlistSourceChain(uint64 sourceChainSelector, bool allow) external;

    /**
     * @notice This function updates the allowlist for receive message from a sender contract
     * @param sender The address of the sender contract
     * @param allow The permission
     */
    function setAllowlistSender(address sender, bool allow) external;

    /**
     * @notice This function sets the address provider
     * @param addressProvider The address of the address provider
     */
    function setAddressProvider(address addressProvider) external;

    /**
     * @notice This function sets the conversion ratio
     * @param ratio The conversion ratio
     */
    function setConversionRatio(uint256 ratio) external;

    /**
     * @notice This function return the converted amount and the final amount with bonus percentage
     * @param amount The amount to convert
     * @return convertedAmount The amount after conversion
     * @return finalAmount The final amount after applying the bonus percentage
     * @return bonusPercentage The percentage of the bonus applied
     */
    function getConvertedAmount(uint256 amount)
        external
        view
        returns (uint256 convertedAmount, uint256 finalAmount, uint256 bonusPercentage);
}
