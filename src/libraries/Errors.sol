// SPDX-License-Identifier: GPL-3.0-or-later
pragma solidity 0.8.30;

/**
 * @title Errors
 * @notice Common error messages used across the protocol.
 * @dev This library contains error messages that can be reused in various contracts to maintain consistency.
 */
library Errors {
    /// @notice Error thrown when the caller does not have the role MAINTAINER_ROLE
    error CallerNotMaintainer(bytes32 role, address caller);

    /// @notice Error thrown when the caller does not have the role OPERATOR_ROLE
    error CallerNotOperator(bytes32 role, address caller);

    /// @notice Error thrown when amount to claim is 0.
    error NothingToClaim();

    /// @notice Error thrown when amount to withdraw is 0.
    error NothingToWithdraw();

    /// @notice Error thrown when withraw failed.
    error FailedToWithdraw(address to, uint256 amount);

    /// @notice Error thrown when address is equal to address(0).
    error AddressCantBeZero();

    /// @notice Thrown when uint value is 0.
    error CantBeZero();

    /// @notice Thrown when the amount is not sufficient.
    error InsufficientBalance(uint256 amount, uint256 neededAmount);

    /// @notice Thrown when the amount is less than the min amount.
    error AmountLessThanMin(uint256 amount, uint256 minAmount);

    /// @notice Thrown when the address is not whitelisted.
    error NotWhitelisted(address addr);
}
