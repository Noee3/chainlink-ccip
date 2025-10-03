// SPDX-License-Identifier: BUSL-1.1
pragma solidity 0.8.30;

import {IAccessControl} from "@openzeppelin/contracts/access/IAccessControl.sol";

/**
 * @title IAddressProvider
 * @notice This contract is responsible for managing the addresses of the protocol contracts.
 *         It allows for dynamic retrieval of addresses based on names.
 *         The addresses can be set by the protocol admin and are used by other contracts to interact
 */
interface IAddressProvider {
    /*//////////////////////////////////////////////////////////////
                                 ERRORS
    //////////////////////////////////////////////////////////////*/

    error AddressProvider__UnauthorizedCaller(address, bytes32);
    error AddressProvider__InvalidAddress();

    /*//////////////////////////////////////////////////////////////
                                 EVENTS
    //////////////////////////////////////////////////////////////*/

    event AddressProvider__AccessControllerUpdated(address);
    event AddressProvider__ContractAddressAdded(string indexed, address);
    event AddressProvider__ContractAddressUpdated(string indexed, address);

    /*//////////////////////////////////////////////////////////////
                               FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    function setAddress(string calldata name, address addr) external;
    function setAccessController(address accessController) external;
    function getAccessController() external view returns (IAccessControl);
    function getAddress(string calldata name) external returns (address);
    function getContractsName() external returns (string[] memory);
}
