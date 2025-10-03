// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {CommonBase} from "forge-std/Base.sol";
import {StdCheats} from "forge-std/StdCheats.sol";

/**
 * @title Contracts
 * @notice This contract serves as a base for deploying and managing the main contracts used in test.
 */
abstract contract Users is CommonBase, StdCheats {
    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/

    uint256 amount;

    /// @notice Addresses used in tests
    address internal deployer;
    address internal maintainer;
    address internal operator;
    address internal bob;
    address internal alice;
    address internal eve;

    /*//////////////////////////////////////////////////////////////
                           INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /**
     * @notice Initializes the user accounts with predefined names and initial amounts.
     */
    function _initUsers(uint256 initAmount) internal {
        amount = initAmount;
        deployer = _setUser("deployer");
        maintainer = _setUser("maintainer");
        operator = _setUser("operator");
        bob = _setUser("bob");
        alice = _setUser("alice");
        eve = _setUser("eve");
    }

    /**
     * @notice Initializes a user account with a specified name and an initial amount.
     * @param name The name of the user.
     * @return The address of the initialized user.
     */
    function _setUser(string memory name) private returns (address) {
        address user = address(makeAddr(name));
        deal(user, amount);
        vm.label({account: user, newLabel: name});
        return user;
    }
}
