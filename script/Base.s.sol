// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.30;

import {Script, console} from "forge-std/Script.sol";
import {stdJson} from "forge-std/StdJson.sol";
import {Config} from "./config/Config.s.sol";

/**
 * @title BaseScript
 * @dev Base script contract that initializes configuration and registers addresses.
 * This contract extends the Config contract to provide common functionality for scripts.
 */
contract BaseScript is Config {
    /// @notice errors
    error Config__FeeCollectorIsZero();
    error Config__AddressProviderIsZero();
    error Config__AccessControllerIsZero();
    error Config__StCompTknIsZero();
    error Config__AddressIsZero();
    error Config__ValueIsZero();

    error AddressProviderIsZero();

    modifier initConfig() {
        _initConfig();
        _loadConfig();
        _;
    }
}
