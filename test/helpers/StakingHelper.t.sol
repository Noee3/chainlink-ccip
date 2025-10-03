// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {console, console2} from "forge-std/Test.sol";
import {BaseTest, Errors} from "test/Base.t.sol";

contract StakingHelper is BaseTest {
    function setUp() public virtual override {
        super.setUp();
        console.log("Setting up StakingSharedTest...");
    }

    function _initStaking() internal virtual {
        console.log("Initializing Staking...");
        if (address(s_addressProvider) == address(0)) {
            revert Errors.AddressCantBeZero();
        }

        if (address(s_mockCompanyToken) == address(0)) {
            revert Errors.AddressCantBeZero();
        }

        _deployStCompTkn(address(s_mockCompanyToken), address(s_addressProvider), TIME_LOCK_DURATION);
        _deployRewardDistributor(address(s_mockUsdcToken), address(s_addressProvider));

        deal(address(s_mockUsdcToken), address(s_rewardDistributor), 20 ether);
    }

    function _initStakingFork() internal virtual {
        console.log("Initializing Staking...");
        if (address(s_addressProvider) == address(0)) {
            revert Errors.AddressCantBeZero();
        }

        if (address(s_companyToken) == address(0)) {
            revert Errors.AddressCantBeZero();
        }

        _deployStCompTkn(address(s_companyToken), address(s_addressProvider), TIME_LOCK_DURATION);
        _deployRewardDistributor(address(s_mockUsdcToken), address(s_addressProvider));

        deal(address(s_mockUsdcToken), address(s_rewardDistributor), 20 ether);
    }
}
