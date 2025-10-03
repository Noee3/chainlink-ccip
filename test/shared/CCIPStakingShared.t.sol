// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {CCIPHelper} from "test/helpers/CCIPHelper.t.sol";
import {StakingHelper} from "test/helpers/StakingHelper.t.sol";

contract CCIPStakingSharedTest is CCIPHelper, StakingHelper {
    function setUp() public virtual override(CCIPHelper, StakingHelper) {
        super.setUp();
        _initStaking();
        _initCCIP();

        vm.prank(maintainer);
        s_stCompTkn.updateAllowlistedDepositors(address(s_receiver), true);
    }
}
