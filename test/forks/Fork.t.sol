// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Test, console, console2} from "forge-std/Test.sol";
import {Roles} from "src/libraries/Roles.sol";
import {Errors} from "src/libraries/Errors.sol";
import {BaseTest} from "test/Base.t.sol";
import {ERC20Mock, ERC20} from "test/mocks/ERC20Mock.sol";
import {CompanyToken} from "src/tokens/CompanyToken.sol";

/**
 * @title BaseTest
 * @notice This contract serves as a base for fork testing contracts.
 */
abstract contract ForkTest is BaseTest {
    function setUp() public virtual override {
        console.log("Setting up the fork test environment...");

        s_destinationFork = vm.createFork(vm.envString("BASE_SEPOLIA_RPC_URL"));
        s_sourceFork = vm.createSelectFork(vm.envString("AMOY_RPC_URL"));

        s_mockExToken = ERC20Mock(EXTOKEN_AMOY); // EXTOKEN_AMOY

        vm.selectFork(s_destinationFork);

        // Initialize users accounts
        _initUsers(INIT_AMOUNT);

        //Initialize main contracts
        vm.startPrank(deployer);
        _deployAccessController(maintainer);
        _deployAddressProvider(address(s_accessController));
        vm.stopPrank();

        // Initialize mock tokens
        s_mockUsdcToken = new ERC20Mock("USD Coin", "USDC", 6);

        vm.label({account: address(s_mockExToken), newLabel: "EXTOKEN_AMOY"});
        vm.label({account: address(s_mockUsdcToken), newLabel: "USDC"});

        vm.startPrank(maintainer);
        _deployCompanyToken(maintainer);
        s_accessController.grantRole(Roles.OPERATOR_ROLE, operator);
        vm.stopPrank();
    }
}
