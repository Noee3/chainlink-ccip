// SPDX-License-Identifier: BUSL-1.1
pragma solidity 0.8.30;

interface IERC20Burnable {
    /*//////////////////////////////////////////////////////////////
                                FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    function burn(uint256 amount) external;
    function burnFrom(address account, uint256 value) external;
}
