// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {Test, console} from "forge-std/Test.sol";
import {Contracts} from "./utils/Contracts.sol";
import {Users} from "./utils/Users.sol";
import {ERC20Mock} from "./mocks/ERC20Mock.sol";
import {Roles} from "src/libraries/Roles.sol";
import {Errors} from "src/libraries/Errors.sol";

/**
 * @title BaseTest
 * @notice This contract serves as a base for testing contracts.
 */
abstract contract BaseTest is Contracts, Users, Test {
    uint256 constant INIT_AMOUNT = 2 ether;
    uint64 constant TIME_LOCK_DURATION = 1 days;

    uint256 s_sourceFork;
    uint256 s_destinationFork;

    function setUp() public virtual {
        console.log("Setting up the test environment...");

        // Initialize mock tokens
        s_mockExToken = new ERC20Mock("EXTOKEN", "EXTK", 18);
        s_mockCompanyToken = new ERC20Mock("COMPANYTOKEN", "CTK", 18);
        s_mockUsdcToken = new ERC20Mock("USD Coin", "USDC", 6);

        vm.label({account: address(s_mockExToken), newLabel: "EXTOKEN"});
        vm.label({account: address(s_mockCompanyToken), newLabel: "CTK"});
        vm.label({account: address(s_mockUsdcToken), newLabel: "USDC"});

        // Initialize users accounts
        _initUsers(INIT_AMOUNT);

        //Initialize main contracts
        vm.startPrank(deployer);

        _deployAccessController(maintainer);
        _deployAddressProvider(address(s_accessController));

        vm.stopPrank();

        vm.startPrank(maintainer);
        s_accessController.grantRole(Roles.OPERATOR_ROLE, operator);
        vm.stopPrank();
    }
}
