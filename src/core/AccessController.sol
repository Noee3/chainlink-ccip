// SPDX-License-Identifier: BUSL-1.1
pragma solidity 0.8.30;

import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {Roles} from "../libraries/Roles.sol";

/**
 * @title AccessController
 * @notice This contract extends OpenZeppelin's AccessControl to manage roles and permissions for the protocol.
 */
contract AccessController is AccessControl {
    constructor(address maintainer) {
        _grantRole(DEFAULT_ADMIN_ROLE, maintainer);
        _grantRole(Roles.MAINTAINER_ROLE, maintainer);
    }
}
