// SPDX-License-Identifier: BUSL-1.1
pragma solidity 0.8.30;

import {TimeLockPenaltyERC20, IERC20} from "./TimeLockPenaltyERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

/// @title StCompTkn
/// @notice StCompTkn is a staking contract that allows users to deposit CompanyToken assets.
contract StCompTkn is TimeLockPenaltyERC20 {
    using SafeERC20 for IERC20;

    string constant NAME = "Stake CompanyToken";
    string constant SYMBOL = "StCPT";

    //-------------------------------------------
    // Constructor
    //-------------------------------------------

    /// @notice Deploy the stMeta contract.
    /// @param _underlying The underlying CompanyToken token.
    /// @param _addressProvider The address of the AddressProvider.
    /// @param _timeLockDuration The time lock duration.
    constructor(address _underlying, address _addressProvider, uint64 _timeLockDuration)
        TimeLockPenaltyERC20(NAME, SYMBOL, _underlying, _addressProvider, _timeLockDuration)
    {}

    //-------------------------------------------
    // External functions
    //-------------------------------------------

    /// @notice Deposit assets into the contract and mint the equivalent amount of tokens.
    /// @param _assetAmount The amount of assets to deposit.
    /// @param _proof The proof of the whitelisted address.
    function deposit(uint256 _assetAmount, bytes32[] calldata _proof)
        external
        whenNotPaused
        nonReentrant
        onlyWhitelistedIfSetup(_proof)
    {
        underlying.safeTransferFrom(msg.sender, address(this), _assetAmount);
        _deposit(_assetAmount);
    }

    /// @notice Deposit assets into the contract and mint the equivalent amount of tokens.
    /// @param _assetAmount The amount of assets to deposit.
    /// @param _user The user to deposit for.
    function depositFor(uint256 _assetAmount, address _user)
        external
        whenNotPaused
        nonReentrant
        onlyAllowlistedDepositors(msg.sender)
    {
        _depositFor(_assetAmount, _user);
    }

    /// @notice Allow users to emergency withdraw assets without penalties.
    /// @dev This function can only be called when the contract is paused.
    /// @param _unlockingAmount The amount of assets to unlock.
    function emergencyWithdraw(uint256 _unlockingAmount) external whenPaused nonReentrant {
        _burn(msg.sender, _unlockingAmount);
        emit EmergencyWithdraw(msg.sender, _unlockingAmount);
        underlying.safeTransfer(msg.sender, _unlockingAmount);
    }

    /// @notice Withdraw multiple withdrawal requests.
    /// @param _ids The IDs of the withdrawal requests to withdraw.
    function withdraw(uint256[] calldata _ids) external nonReentrant {
        uint256 totalAmountWithdrawn = _withdrawMultiple(_ids);
        underlying.safeTransfer(msg.sender, totalAmountWithdrawn);
    }
}
