// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

import {Script, console} from "forge-std/Script.sol";
import {ConfigLib} from "./ConfigLib.sol";
import {IAddressProvider} from "../../src/interfaces/IAddressProvider.sol";
import {StdChains} from "forge-std/StdChains.sol";

/**
 * @title Config
 * @dev This contract handles the configuration for the current chain, including reading and writing
 * configuration files, initializing protocol addresses, and registering contract addresses.
 */
contract Config is StdChains, Script {
    uint256 VIRTUAL_CHAIN_ID;

    Chain internal chain;
    string internal configData;
    string internal configFilePath;

    /// @notice Protocol addresses for the current chain
    address internal p_maintainer;
    address internal p_operator;
    address internal p_feeCollector;
    address internal p_accessController;
    address internal p_addressProvider;
    address internal p_stCompTkn;
    address internal p_companyToken;
    address internal p_rewardDistributor;
    address internal p_sender;
    address internal p_receiver;

    /**
     * @notice Initializes the configuration for the current chain.
     * @dev Reads the configuration file based on the chain ID and sets up the configData file.
     * This function is called at the start of the script to ensure that the configuration is ready
     */
    function _initConfig() internal virtual {
        VIRTUAL_CHAIN_ID = vm.envUint("TENDERLY_VIRTUAL_CHAIN_ID");

        _customChainConfig();

        chain = getChain(block.chainid);

        console.log("Initializing config for chain:", chain.chainAlias);
        if (bytes(configData).length == 0 && chain.chainId != 31337) {
            string memory root = vm.projectRoot();

            if (vm.envBool("IS_FORK")) {
                // If running in a forked environment, use the test config file
                configFilePath = string.concat(root, "/deployment/", chain.chainAlias, ".test.json");
            } else {
                // Use the main config file for the current chain
                configFilePath = string.concat(root, "/deployment/", chain.chainAlias, ".json");
            }

            configFilePath = string.concat(root, "/deployment/", chain.chainAlias, ".json");
            configData = vm.readFile(configFilePath);
        }
        console.log("Config initialized for chain:", chain.chainAlias);
    }

    function _customChainConfig() internal virtual {
        setChain("virtual_base", ChainData("Virtual Base", VIRTUAL_CHAIN_ID, vm.envString("VIRTUAL_BASE_RPC_URL")));
    }

    /**
     * @notice Loads the configuration for the current chain.
     * @dev Parses the configData string to extract protocol addresses and sets the protocolAddresses variable.
     * This function is called after _initConfig to ensure that the configuration is loaded correctly.
     */
    function _loadConfig() internal virtual {
        if (bytes(configData).length != 0 && chain.chainId != 31337) {
            p_maintainer = ConfigLib.getProtocolAddress(configData, vm, ConfigLib.MAINTAINER);
            p_operator = ConfigLib.getProtocolAddress(configData, vm, ConfigLib.OPERATOR);
            p_feeCollector = ConfigLib.getProtocolAddress(configData, vm, ConfigLib.FEE_COLLECTOR);
            p_accessController = ConfigLib.getProtocolAddress(configData, vm, ConfigLib.ACCESS_CONTROLLER);
            p_addressProvider = ConfigLib.getProtocolAddress(configData, vm, ConfigLib.ADDRESS_PROVIDER);
            p_companyToken = ConfigLib.getProtocolAddress(configData, vm, ConfigLib.COMPANY_TOKEN);
            p_stCompTkn = ConfigLib.getProtocolAddress(configData, vm, ConfigLib.ST_COMPTKN);
            p_rewardDistributor = ConfigLib.getProtocolAddress(configData, vm, ConfigLib.REWARD_DISTRIBUTOR);
            p_sender = ConfigLib.getProtocolAddress(configData, vm, ConfigLib.SENDER);
            p_receiver = ConfigLib.getProtocolAddress(configData, vm, ConfigLib.RECEIVER);
        }
        console.log("Config loaded for chain:", chain.chainAlias);
    }

    /**
     * @notice Registers an address in the configuration file.
     * @dev This function serializes the address and updates the last update timestamp in the JSON config file
     * and in the contract AddressProvider, the env variable IS_TEST is used to skip the registration in fork tests.
     * @param name The name of the contract to register
     * @param address_ The address of the contract to register
     */
    function _registerAddress(string memory name, address address_) internal virtual {
        if (!vm.envBool("IS_FORK") && chain.chainId != 31337) {
            string memory data = vm.serializeAddress(name, "address", address(address_));
            data = vm.serializeUint(name, "lastUpdate", block.timestamp);

            vm.writeJson(data, configFilePath, string.concat(".", name));
            // ConfigLib.getProtocolAddress(configData, vm, string.concat(".", name, ".address"));

            if (p_addressProvider != address(0)) {
                IAddressProvider addressProvider = IAddressProvider(p_addressProvider);
                addressProvider.setAddress(name, address_);
            }
            console.log("Registered : %s (%s) at %s", name, address_, configFilePath);
        }
    }
}
