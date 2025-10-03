// SPDX-License-Identifier: BUSL-1.1
pragma solidity 0.8.30;

import {IAccessControl} from "@openzeppelin/contracts/access/IAccessControl.sol";
import {IAddressProvider} from "../interfaces/IAddressProvider.sol";
import {Roles} from "../libraries/Roles.sol";
import {Initializable} from "@openzeppelin/contracts-upgradeable/proxy/utils/Initializable.sol";
import {UUPSUpgradeable} from "@openzeppelin/contracts-upgradeable/proxy/utils/UUPSUpgradeable.sol";

/**
 * @title AddressProvider
 * @notice This contract serves as a centralized registry for managing and providing access to key addresses used throughout the system.
 */
contract AddressProvider is IAddressProvider, Initializable, UUPSUpgradeable {
    /*//////////////////////////////////////////////////////////////
                            STATES VARIABLES
    //////////////////////////////////////////////////////////////*/

    IAccessControl private s_accessController;
    mapping(string name => address contractAddress) private s_addresses;
    string[] private s_names;

    /*//////////////////////////////////////////////////////////////
                               MODIFIERS
    //////////////////////////////////////////////////////////////*/

    modifier onlyMaintainer() {
        bytes32 role = Roles.MAINTAINER_ROLE;
        if (!s_accessController.hasRole(role, msg.sender)) {
            revert AddressProvider__UnauthorizedCaller(msg.sender, role);
        }
        _;
    }

    /*//////////////////////////////////////////////////////////////
                       CONSTRUCTOR / INITIALIZER
    //////////////////////////////////////////////////////////////*/

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    /**
     * @notice Initialize for the AddressProvider contract.
     * @param accessController The address of the access controller
     */
    function initialize(address accessController) external initializer {
        _setAccessController(accessController);
    }

    /*//////////////////////////////////////////////////////////////
                           EXTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    function setAddress(string calldata name, address addr) external override onlyMaintainer {
        _setAddress(name, addr);
    }

    function setAccessController(address accessController) external override onlyMaintainer {
        _setAccessController(accessController);
    }

    function getAddress(string calldata name) external view override returns (address) {
        return s_addresses[name];
    }

    function getContractsName() external view override returns (string[] memory) {
        return s_names;
    }

    function getAccessController() external view override returns (IAccessControl) {
        return s_accessController;
    }

    /*//////////////////////////////////////////////////////////////
                           PRIVATE FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    function _setAddress(string memory name, address addr) private {
        address currentAddress = s_addresses[name];

        s_addresses[name] = addr;

        if (currentAddress == address(0)) {
            s_names.push(name);
            emit AddressProvider__ContractAddressAdded(name, addr);
        } else {
            emit AddressProvider__ContractAddressUpdated(name, addr);
        }
    }

    function _setAccessController(address accessController) private {
        if (accessController == address(0)) {
            revert AddressProvider__InvalidAddress();
        }
        s_accessController = IAccessControl(accessController);
        emit AddressProvider__AccessControllerUpdated(accessController);
    }

    function _authorizeUpgrade(address newImplementation) internal override onlyMaintainer {}
}
