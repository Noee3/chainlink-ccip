// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Test, console, console2} from "forge-std/Test.sol";
import {CCIPStakingSharedTest} from "test/shared/CCIPStakingShared.t.sol";

contract CalculateConversionFuzzTest is CCIPStakingSharedTest {
    struct TestCase {
        uint256 input;
        uint256 expectedBonus;
        string description;
    }

    function testFuzz_calculateConversion(uint256 _amount) public view {
        _amount = bound(_amount, 1e18, 1_000_000e18);

        (uint256 amount, uint256 finalAmount, uint256 bonusPercent) = s_receiver.getConvertedAmount(_amount);
        uint256 baseConversion = (_amount * s_receiver.s_conversionRatio()) / s_receiver.PRECISION();

        assertGt(finalAmount, amount, "Final amount should be greater than the input amount");
        //forgefmt: disable-next-line
        assertTrue(finalAmount <= (baseConversion * 115) / 100 && finalAmount >= (baseConversion * 108) / 100, "Final amount should be within 8% to 15% of base conversion");
        assertEq(amount, baseConversion, "base conversion should match the input amount after conversion ratio");

        if (_amount > 100_000e18) {
            assertEq(finalAmount, baseConversion * 115 / 100, "Should have 15% bonus");
            assertEq(bonusPercent, 115, "Bonus percentage should be 15%");
        } else if (_amount > 50_000e18) {
            assertEq(finalAmount, baseConversion * 112 / 100, "Should have 12% bonus");
            assertEq(bonusPercent, 112, "Bonus percentage should be 12%");
        } else if (_amount > 10_000e18) {
            assertEq(finalAmount, (baseConversion * 110) / 100, "Should have 10% bonus");
            assertEq(bonusPercent, 110, "Bonus percentage should be 10%");
        } else {
            assertEq(finalAmount, baseConversion * 108 / 100, "Should have 8% bonus");
            assertEq(bonusPercent, 108, "Bonus percentage should be 8%");
        }
    }
}
