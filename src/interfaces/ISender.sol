// SPDX-License-Identifier: BUSL-1.1
pragma solidity 0.8.30;

interface ISender {
    /*//////////////////////////////////////////////////////////////
                                ERRORS
    //////////////////////////////////////////////////////////////*/

    error Sender__InvalidChainSelector();
    error Sender__ExtraArgsLengthZero();
    error Sender_NotOperator(bytes32, address);
    error Sender__UnauthorizedDestinationChain(uint64);
    error Sender__UnexpectedEtherSent(address, uint256);

    /*//////////////////////////////////////////////////////////////
                                EVENTS
    //////////////////////////////////////////////////////////////*/

    event Sender__DestinationChainAllowlisted(uint64 destinationChainSelector, bool allow);
    //forgefmt: disable-next-line
    event Sender__MessageSent(address indexed userSource, bytes32 indexed messageId, uint256 amount);
    event Sender__AddressProviderUpdated(address newAddressProvider);
    event Sender__WhitelistedRootUpdated(bytes32 newRoot);
    event Sender__ExtraArgsUpdated(bytes);
    event Sender__SponsoredFeesUpdated(bool);
    event Sender__Withdrawn(address beneficiary, uint256 amount);

    /*//////////////////////////////////////////////////////////////
                               FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice This function updates the allowlist for receiving from a source chain
     * @param sourceChainSelector The selector of the source chain
     * @param allow The permission
     */
    // function allowlistSourceChain(uint64 sourceChainSelector, bool allow) external;

    /**
     * @notice This function updates the allowlist for sending to a destination chain
     * @param destinationChainSelector The selector of the destination chain
     * @param allow The permission
     */
    function allowlistDestinationChain(uint64 destinationChainSelector, bool allow) external;

    /**
     * @notice This function allows the operator to update the whitelisted merkle root.
     * @param newRoot The new whitelisted merkle root.
     */
    function updateWhitelistedRoot(bytes32 newRoot) external;

    /**
     * @notice This function is used to withdraw native tokens
     */
    function withdraw(address beneficiary) external;

    /**
     * @notice Sets the address provider for the messenger contract.
     * @param newAddressProvider The address of the new address provider
     */
    function setAddressProvider(address newAddressProvider) external;

    /**
     * @notice Sets whether the fees for sending messages are sponsored or not.
     * @dev If sponsored, the contract will pay the fees for sending messages.
     * @param sponsoredFees Whether the fees for sending messages are sponsored or not.
     */
    function setSponsoredFees(bool sponsoredFees) external;

    /**
     * @notice This function estimates the fees for sending a message
     * @param destinationChainSelector The selector of the destination chain
     * @param receiver The address of the receiver contract on the destination chain
     * @param amount The amount of tokens to send
     * @return uint256 The estimated fees in native token
     */
    function estimateFees(uint64 destinationChainSelector, address receiver, uint256 amount)
        external
        view
        returns (uint256);

    /**
     * @notice This function send message to the destination chain
     * @param destinationChainSelector The selector of the destination chain
     * @param receiver The address of the receiver contract on the destination chain
     * @param amount The amount of tokens to send
     * @param _proof The merkle proof to verify the sender's whitelisting
     * @return messageId The message id
     */
    function sendMessage(uint64 destinationChainSelector, address receiver, uint256 amount, bytes32[] calldata _proof)
        external
        payable
        returns (bytes32 messageId);
}
