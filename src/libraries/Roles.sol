// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

library Roles {
    /**
     * @notice Role for the maintainer of the protocol
     * @notice 0x339759585899103d2ace64958e37e18ccb0504652c81d4a1b8aa80fe2126ab95
     */
    bytes32 public constant MAINTAINER_ROLE = keccak256("MAINTAINER_ROLE");

    /**
     * @notice Role for the operator
     * @notice 0x97667070c54ef182b0f5858b034beac1b6f3089aa2d3188bb1e8929f4fa9b929
     */
    bytes32 public constant OPERATOR_ROLE = keccak256("OPERATOR_ROLE");

    /**
     * @notice Role for the mint token
     * @notice 0x9f2df0fed2c77648de5860a4cc508cd0818c85b8b8a1ab4ceeef8d981c8956a6
     */
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
}
