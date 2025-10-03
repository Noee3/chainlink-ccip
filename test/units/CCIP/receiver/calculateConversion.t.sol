// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Test, console, console2} from "forge-std/Test.sol";
import {CCIPStakingSharedTest} from "test/shared/CCIPStakingShared.t.sol";

contract calculateConversionTest is CCIPStakingSharedTest {
    struct TestCase {
        uint256 input;
        uint256 expectedBonus;
        string description;
    }

    function test_CalculateConversionWithPercentBonus() public view {
        TestCase[] memory testCases = new TestCase[](9);

        testCases[0] = TestCase(1_000e18, 108, "8% bonus");
        testCases[1] = TestCase(10_000e18, 108, "Exactly 10k: 8% bonus");

        testCases[2] = TestCase(10_001e18, 110, "Edge case : 10% bonus");
        testCases[3] = TestCase(20_000e18, 110, "10% bonus");
        testCases[4] = TestCase(50_000e18, 110, "Exactly 50k: 10% bonus");

        testCases[5] = TestCase(50_001e18, 112, "Edge case : 12% bonus");
        testCases[6] = TestCase(70_000e18, 112, "12% bonus");
        testCases[7] = TestCase(100_000e18, 112, "Exactly 100k: 12% bonus");

        testCases[8] = TestCase(100_001e18, 115, "Edge case : 15% bonus");

        for (uint256 i; i < testCases.length; ++i) {
            TestCase memory test = testCases[i];

            uint256 inputAmount = test.input;
            uint256 baseConversion = (inputAmount * s_receiver.s_conversionRatio()) / s_receiver.PRECISION();
            uint256 expectedOutput = (baseConversion * test.expectedBonus) / 100;

            (uint256 amount, uint256 finalAmount, uint256 bonusPercent) = s_receiver.getConvertedAmount(inputAmount);

            assertEq(baseConversion, amount, "Base conversion should match");
            assertEq(finalAmount, expectedOutput, "Final amount should match expected output");
            assertEq(bonusPercent, test.expectedBonus, "Bonus percentage should match expected bonus");
        }
    }
}
