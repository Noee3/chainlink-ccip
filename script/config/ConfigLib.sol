// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.30;

import {stdJson} from "forge-std/StdJson.sol";
import {console} from "forge-std/console.sol";
import {Vm} from "forge-std/Vm.sol";

struct ProtocolAddresses {
    address addressProvider;
    address accessController;
    address companyToken;
    address rewardDistributor;
    address sender;
    address receiver;
}

struct ProtocolUsers {
    address maintainer;
    address operator;
}

library ConfigLib {
    using stdJson for string;

    // users addresses
    string internal constant MAINTAINER = ".Maintainer.address";
    string internal constant OPERATOR = ".Operator.address";
    string internal constant FEE_COLLECTOR = ".FeeCollector.address";

    // contracts addresses
    string internal constant ADDRESS_PROVIDER = ".AddressProvider.address";
    string internal constant ACCESS_CONTROLLER = ".AccessController.address";
    string internal constant ST_COMPTKN = "StCompTkn.address";
    string internal constant USDC_FAUCET = ".USDCFaucet.address";
    string internal constant COMPANY_TOKEN = ".CompanyToken.address";
    string internal constant REWARD_DISTRIBUTOR = ".RewardDistributor.address";
    string internal constant SENDER = ".Sender.address";
    string internal constant RECEIVER = ".Receiver.address";

    function _safeParseJsonAddress(string memory json, string memory key, Vm vm) internal pure returns (address) {
        try vm.parseJsonAddress(json, key) returns (address addr) {
            return addr;
        } catch {
            console.log("Key empty: %s using address(0)", key);
            return address(0);
        }
    }

    function getProtocolAddress(string memory configData, Vm vm, string memory key) internal pure returns (address) {
        return _safeParseJsonAddress(configData, key, vm);
    }
}
