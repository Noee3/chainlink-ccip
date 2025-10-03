// SPDX-License-Identifier: BUSL-1.1
pragma solidity 0.8.30;

interface IStCompTkn {
    function depositFor(uint256 _assetAmount, address _user) external;
}
