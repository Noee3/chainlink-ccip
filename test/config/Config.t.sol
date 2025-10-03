// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import {Test, console, console2} from "forge-std/Test.sol";
import {Config} from "script/config/Config.s.sol";

contract ConfigTest is Test, Config {
    bytes32 constant EMPTY = keccak256(bytes(""));
    uint256 constant BASE_CHAIN_ID = 8453;
    uint256 constant BASE_SEPOLIA_CHAIN_ID = 84532;
    uint256 constant ANVIL_CHAIN_ID = 31337;

    string s_configFilePathBase;
    string s_configFilePathSepolia;
    string s_configFilePathAnvil;

    uint256 s_base_mainnet;
    uint256 s_base_sepolia;
    uint256 s_anvil;

    modifier initEnv(uint256 forkId) {
        if (forkId != 3) {
            vm.selectFork(forkId);
        }
        super._initConfig();
        _;
    }

    function _initConfigForTest() internal {
        chain = getChain(block.chainid);
        string memory root = vm.projectRoot();

        configFilePath = string.concat(root, "/deployment/", chain.chainAlias, ".test.json");
        configData = vm.readFile(configFilePath);

        console.log("PATH ", configFilePath);
        console.log("Config initialized for chain:", chain.chainAlias);
    }

    function _registerAddress(string memory name, address address_) internal override {
        string memory data = vm.serializeAddress(name, "address", address(address_));
        data = vm.serializeUint(name, "lastUpdate", block.timestamp);

        console.log("Registering data:", data);
        vm.writeJson(data, configFilePath, string.concat(".", name));
        console.log("Registered :", name, "at", configFilePath);
    }

    function setUp() public {
        s_base_mainnet = vm.createFork(vm.envString("BASE_RPC_URL"));
        s_base_sepolia = vm.createFork(vm.envString("BASE_SEPOLIA_RPC_URL"));
        s_anvil = 3;

        string memory root = vm.projectRoot();
        s_configFilePathBase = string.concat(root, "/deployment/base.json");
        s_configFilePathSepolia = string.concat(root, "/deployment/base_sepolia.json");
        s_configFilePathAnvil = string.concat(root, "/deployment/anvil.json");
    }

    /*//////////////////////////////////////////////////////////////
                            INIT CONFIG
    //////////////////////////////////////////////////////////////*/

    // function test_initConfigAnvil() public initEnv(s_anvil) {
    //     require(chain.chainId == ANVIL_CHAIN_ID);
    //     require(keccak256(bytes(configFilePath)) == keccak256(bytes(s_configFilePathAnvil)));
    // }

    function test_initConfigBase() public initEnv(s_base_mainnet) {
        require(chain.chainId == BASE_CHAIN_ID);
        require(keccak256(bytes(configFilePath)) == keccak256(bytes(s_configFilePathBase)));
    }

    function test_initConfigBaseSepolia() public initEnv(s_base_sepolia) {
        require(chain.chainId == BASE_SEPOLIA_CHAIN_ID);
        require(keccak256(bytes(configFilePath)) == keccak256(bytes(s_configFilePathSepolia)));
    }

    /*//////////////////////////////////////////////////////////////
                              LOAD CONFIG
    //////////////////////////////////////////////////////////////*/

    // function test_RevertWhenloadBaseEmptyConfig() public initEnv(s_base_mainnet) {
    //     vm.expectRevert();
    //     _loadConfig();
    // }

    // function test_RevertWhenloadSepoliaEmptyConfig() public initEnv(s_base_sepolia) {
    //     vm.expectRevert();
    //     _loadConfig();
    // }

    // function test_RevertWhenloadAnvilEmptyConfig() public {
    //     vm.expectRevert();
    //     _loadConfig();
    // }

    /*//////////////////////////////////////////////////////////////
                            REGISTER/LOAD ADDRESS
    //////////////////////////////////////////////////////////////*/

    // function test_registerAddressBoth() public {
    //     address fakeAddress = address(1);

    //     if (vm.envBool("IS_FORK") == true) {
    //         vm.selectFork(s_base_sepolia);
    //         _initConfigForTest();
    //         _registerAddress("AccessController", fakeAddress);
    //         _loadConfig();
    //         require(protocolAddresses.accessController == fakeAddress);

    //         configData = "";

    //         vm.selectFork(s_base_mainnet);
    //         _initConfigForTest();
    //         _registerAddress("AccessController", fakeAddress);
    //         _loadConfig();
    //         require(protocolAddresses.accessController == fakeAddress);
    //     } else {
    //         configData = "";
    //         _initConfigForTest();
    //         _registerAddress("AccessController", fakeAddress);
    //         _loadConfig();
    //         require(protocolAddresses.accessController == fakeAddress);
    //     }
    // }

    /// forge-config: default.allow_internal_expect_revert = true
    function test_registerAddressBothRevertWhenMissingName() public {
        address fakeAddress = address(1);

        vm.selectFork(s_base_sepolia);
        _initConfig();
        _registerAddress("TEST", fakeAddress);

        vm.expectRevert();
        vm.parseJsonAddress(configFilePath, string.concat(".", "TEST", ".address"));
    }
}
