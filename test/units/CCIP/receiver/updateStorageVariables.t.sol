// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Test, console, console2} from "forge-std/Test.sol";
import {CCIPStakingSharedTest} from "test/shared/CCIPStakingShared.t.sol";
import {IReceiver} from "src/interfaces/IReceiver.sol";
import {Roles} from "src/libraries/Roles.sol";
import {Errors} from "src/libraries/Errors.sol";

contract ReceiverUpdateStorageVariablesTest is CCIPStakingSharedTest {
    /*//////////////////////////////////////////////////////////////
                            ADDRESS PROVIDER
    //////////////////////////////////////////////////////////////*/

    function test_setAddressProviderRevertWhenCallerNotMaintainer() public {
        vm.prank(bob);
        vm.expectRevert(abi.encodeWithSelector(Errors.CallerNotMaintainer.selector, Roles.MAINTAINER_ROLE, bob));
        s_receiver.setAddressProvider(address(s_addressProvider));
    }

    function test_setAddressProviderRevertWhenAddressIsZero() public {
        vm.prank(maintainer);
        vm.expectRevert(Errors.AddressCantBeZero.selector);
        s_receiver.setAddressProvider(address(0));
    }

    function test_setAddressProvider() public {
        vm.prank(maintainer);
        vm.expectEmit(false, false, false, true, address(s_receiver));
        emit IReceiver.Receiver__AddressProviderUpdated(address(1));
        s_receiver.setAddressProvider(address(1));
        assertEq(address(s_receiver.s_addressProvider()), address(1));
    }

    /*//////////////////////////////////////////////////////////////
                        ALLOWLISTED SOURCE CHAIN
    //////////////////////////////////////////////////////////////*/

    function test_setAllowlistedSourceChainRevertWhenCallerNotMaintainer() public {
        vm.prank(bob);
        vm.expectRevert(abi.encodeWithSelector(Errors.CallerNotMaintainer.selector, Roles.MAINTAINER_ROLE, bob));
        s_receiver.setAllowlistSourceChain(s_sourceChainSelector, true);
    }

    function test_setAllowlistedSourceChainRevertWhenSourceChainIsZero() public {
        vm.prank(maintainer);
        vm.expectRevert(IReceiver.Receiver__InvalidChainSelector.selector);
        s_receiver.setAllowlistSourceChain(0, true);
    }

    function test_setAllowlistedSourceChain() public {
        vm.prank(maintainer);
        vm.expectEmit(false, false, false, true, address(s_receiver));
        emit IReceiver.Receiver__SourceChainAllowlisted(s_sourceChainSelector, false);
        s_receiver.setAllowlistSourceChain(s_sourceChainSelector, false);
        assertEq(s_receiver.s_allowlistedSourceChains(s_sourceChainSelector), false);
    }

    /*//////////////////////////////////////////////////////////////
                           ALLOWLISTED SENDER
    //////////////////////////////////////////////////////////////*/

    function test_setAllowlistedSenderRevertWhenCallerNotMaintainer() public {
        vm.prank(bob);
        vm.expectRevert(abi.encodeWithSelector(Errors.CallerNotMaintainer.selector, Roles.MAINTAINER_ROLE, bob));
        s_receiver.setAllowlistSender(address(s_sender), true);
    }

    function test_setAllowlistedSenderRevertWhenSenderIsZero() public {
        vm.prank(maintainer);
        vm.expectRevert(Errors.AddressCantBeZero.selector);
        s_receiver.setAllowlistSender(address(0), true);
    }

    function test_setAllowlistedSender() public {
        vm.prank(maintainer);
        vm.expectEmit(false, false, false, true, address(s_receiver));
        emit IReceiver.Receiver__SenderAllowlisted(address(s_sender), false);
        s_receiver.setAllowlistSender(address(s_sender), false);
        assertEq(s_receiver.s_allowlistedSenders(address(s_sender)), false);
    }

    /*//////////////////////////////////////////////////////////////
                            CONVERSION RATIO
    //////////////////////////////////////////////////////////////*/

    function test_setConversionRatioRevertWhenCallerNotMaintainer() public {
        vm.prank(bob);
        vm.expectRevert(abi.encodeWithSelector(Errors.CallerNotMaintainer.selector, Roles.MAINTAINER_ROLE, bob));
        s_receiver.setConversionRatio(5e17);
    }

    function test_setConversionRatioRevertWhenConversionRatioIsZero() public {
        vm.prank(maintainer);
        vm.expectRevert(Errors.CantBeZero.selector);
        s_receiver.setConversionRatio(0);
    }

    function test_setConversionRatio() public {
        vm.prank(maintainer);
        vm.expectEmit(false, false, false, true, address(s_receiver));
        emit IReceiver.Receiver__ConversionRatioUpdated(5e17);
        s_receiver.setConversionRatio(5e17);
        assertEq(s_receiver.s_conversionRatio(), 5e17);
    }
}
