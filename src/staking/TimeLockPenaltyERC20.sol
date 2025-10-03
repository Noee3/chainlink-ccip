// SPDX-License-Identifier: BUSL-1.1
pragma solidity 0.8.30;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {ERC20Permit} from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Permit.sol";
import {ERC20Votes} from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Votes.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {MerkleProof} from "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";

import {Pausable} from "@openzeppelin/contracts/utils/Pausable.sol";
import {Nonces} from "@openzeppelin/contracts/utils/Nonces.sol";

import {IAddressProvider} from "../interfaces/IAddressProvider.sol";
import {MathsLib} from "src/libraries/MathsLib.sol";
import {Roles} from "src/libraries/Roles.sol";
import {Errors} from "src/libraries/Errors.sol";

abstract contract TimeLockPenaltyERC20 is ERC20, ERC20Permit, ERC20Votes, Pausable, ReentrancyGuard {
    using MathsLib for *;

    //-------------------------------------------
    // Storage
    //-------------------------------------------

    /// @notice The status of a withdrawal request.
    enum WITHDRAW_STATUS {
        UNUSED,
        UNLOCKING,
        RELEASED,
        CANCELLED
    }

    /// @notice A struct to store the details of a withdrawal request.
    struct WithdrawalRequest {
        /// @notice The amount of assets the user requested to withdraw.
        uint256 amount;
        /// @notice The time the user requested the withdrawal.
        uint64 requestTime;
        /// @notice The time the user can withdraw the assets.
        uint64 releaseTime;
        /// @notice The status of the withdrawal request.
        WITHDRAW_STATUS status;
    }

    /// @notice 1e18 = 100%
    uint256 private constant MAX_PENALTY_PERCENTAGE = 1e18;
    /// @notice The min duration of the time lock
    uint64 constant MIN_TIMELOCK_DURATION = 1 days;
    /// @notice The max duration of the time lock
    uint64 constant MAX_TIMELOCK_DURATION = 365 days;

    /// @notice The addressProvider contract
    IAddressProvider public addressProvider;
    /// @notice The address of the underlying token.
    IERC20 public underlying;
    /// @notice The duration of the time lock.
    uint64 public timeLockDuration;
    /// @notice The amount of underlying tokens that are in unlocking state.
    uint256 public unlockingAmount;
    /// @notice Whitelisted merkle root.
    bytes32 public whitelistedMerkleRoot;
    /// @notice Allowlisted address that can deposit for.
    mapping(address => bool) public allowlistedDepositors;
    /// @notice Mapping of user to their withdrawal requests.
    mapping(address user => mapping(uint256 requestId => WithdrawalRequest request)) public userVsWithdrawals;
    /// @notice Mapping of user to their next withdrawal request ID.
    mapping(address user => uint256 nextRequestId) public userVsNextID;

    //----------------------------------------
    // Events
    //----------------------------------------

    /// @notice Emitted when the time lock duration is changed.
    /// @param oldTimeLock The old time lock duration.
    /// @param newTimeLock The new time lock duration.
    event TimeLockUpdated(uint256 oldTimeLock, uint256 newTimeLock);

    /// @notice Emitted when a user requests to withdraw assets.
    /// @param id The ID of the request.
    /// @param user The user that requested the withdraw.
    /// @param amount The amount of assets requested to withdraw.
    /// @param releaseTime The time the user can withdraw the assets.
    event WithdrawalRequested(uint256 id, address user, uint256 amount, uint64 releaseTime);

    /// @notice Emitted when a user withdraws assets
    /// @param id The ID of the request
    /// @param user The user that withdrew the assets
    /// @param amount The amount of underlying assets withdrawn for the user
    event Withdraw(uint256 id, address user, uint256 amount);

    /// @notice Emitted when a user emergency withdraws assets.
    /// @param user The user that withdrew the assets.
    /// @param amount The amount of assets withdrawn.
    event EmergencyWithdraw(address user, uint256 amount);

    /// @notice Emitted when a user deposits assets
    /// @param user The user that deposited the assets.
    /// @param amount The amount of assets deposited.
    event Deposited(address user, uint256 amount);

    /// @notice Emitted when a user cancels a withdrawal request.
    /// @param id The ID of the request.
    /// @param user The user that cancelled the request.
    /// @param amount The amount of assets cancelled.
    event WithdrawalRequestCancelled(uint256 id, address user, uint256 amount);

    /// @notice Emitted when the addressProvider is updated.
    /// @param newAddressProvider The new addressProvider.
    event AddressProviderUpdated(address newAddressProvider);

    /// @notice Emitted when the whitelisted merkle root is updated.
    /// @param newRoot The new whitelisted merkle root.
    event WhitelistedRootUpdated(bytes32 newRoot);

    /// @notice Emitted when the allowlisted depositors are updated.
    /// @param addr The address that was updated.
    /// @param allowlisted Whether the address is allowlisted for deposits.
    event AllowlistedDepositorsUpdated(address addr, bool allowlisted);

    //-------------------------------------------
    // Errors
    //-------------------------------------------

    /// @notice Thrown when the time lock duration is out of range.
    error TimelockOutOfRange(uint256 attemptedTimelockDuration);
    /// @notice Thrown when a user tries to cancel a withdrawal request that is not in the unlocking state.
    error CannotCancelWithdrawalRequest(uint256 reqId);
    /// @notice Thrown when a user tries to withdraw assets that are not in the unlocking state.
    error CannotWithdraw(uint256 reqId);
    /// @notice Thrown when a caller is not whitelisted.
    error CallerNotWhitelisted();
    /// @notice Thrown when a caller is not allowlisted.
    error CallerNotAllowlistedDepositors(address user);

    //----------------------------------------
    // Modifiers
    //----------------------------------------

    /// @notice check that msg.sender has MAINTAINER_ROLE
    modifier onlyMaintainer() {
        bytes32 role = Roles.MAINTAINER_ROLE;
        if (!addressProvider.getAccessController().hasRole(Roles.MAINTAINER_ROLE, msg.sender)) {
            revert Errors.CallerNotMaintainer(role, msg.sender);
        }
        _;
    }

    /// @notice check that msg.sender has OPERATOR_ROLE
    modifier onlyOperator() {
        bytes32 role = Roles.OPERATOR_ROLE;
        if (!addressProvider.getAccessController().hasRole(Roles.OPERATOR_ROLE, msg.sender)) {
            revert Errors.CallerNotOperator(role, msg.sender);
        }
        _;
    }

    /// @notice check that msg.sender is allowlisted to deposit for another user
    modifier onlyAllowlistedDepositors(address _addr) {
        if (!allowlistedDepositors[_addr]) {
            revert CallerNotAllowlistedDepositors(_addr);
        }
        _;
    }

    /// @notice check that msg.sender is whitelisted if the merkle root is set
    modifier onlyWhitelistedIfSetup(bytes32[] calldata _proof) {
        if (whitelistedMerkleRoot != bytes32(0)) {
            bytes32 leaf = keccak256(bytes.concat(keccak256(abi.encode(msg.sender))));
            if (!MerkleProof.verify(_proof, whitelistedMerkleRoot, leaf)) {
                revert CallerNotWhitelisted();
            }
        }
        _;
    }

    //-------------------------------------------
    // Constructor
    //-------------------------------------------

    /// @notice Construct a new TimeLockedERC20 contract
    /// @param _name The name of the token
    /// @param _symbol The symbol of the token.
    /// @param _underlying The underlying that is being locked.
    /// @param _timeLockDuration The duration of the time lock.
    constructor(
        string memory _name,
        string memory _symbol,
        address _underlying,
        address _addressProvider,
        uint64 _timeLockDuration
    ) ERC20Permit(_name) ERC20(_name, _symbol) {
        if (_timeLockDuration < MIN_TIMELOCK_DURATION || _timeLockDuration > MAX_TIMELOCK_DURATION) {
            revert TimelockOutOfRange(_timeLockDuration);
        }
        _updateAddressProvider(_addressProvider);
        underlying = IERC20(_underlying);
        timeLockDuration = _timeLockDuration;
        whitelistedMerkleRoot = bytes32("1");
    }

    //-------------------------------------------
    // External functions
    //-------------------------------------------

    /// @notice Request to withdraw assets from the contract.
    /// @param _amount The amount of assets to unlock.
    function requestWithdraw(uint256 _amount) external {
        _burn(msg.sender, _amount);

        uint256 id = userVsNextID[msg.sender]++;
        WithdrawalRequest storage request = userVsWithdrawals[msg.sender][id];

        request.amount = _amount;
        request.requestTime = uint64(block.timestamp);
        request.releaseTime = uint64(block.timestamp) + timeLockDuration;
        request.status = WITHDRAW_STATUS.UNLOCKING;

        unlockingAmount += _amount;

        emit WithdrawalRequested(id, msg.sender, _amount, request.releaseTime);
    }

    /// @notice Cancel multiple withdrawal requests.
    /// @param _ids The IDs of the withdrawal requests to cancel.
    function cancelWithdrawalRequests(uint256[] calldata _ids) external {
        uint256 i = 0;
        for (; i < _ids.length; ++i) {
            _cancelWithdrawalRequest(_ids[i]);
        }
    }

    /// @notice This is for off-chain use, it finds any locked IDs in the specified range.
    /// @param _user The user to find the unlocking IDs for.
    /// @param _start The ID to start looking from.
    /// @param _startFromEnd Whether to start from the end.
    /// @param _countToCheck The number of IDs to check.
    /// @return ids The IDs of the unlocking requests.
    function findUnlockingIDs(address _user, uint256 _start, bool _startFromEnd, uint16 _countToCheck)
        external
        view
        returns (uint256[] memory ids)
    {
        uint256 nextId = userVsNextID[_user];

        if (_start >= nextId) return ids;
        if (_startFromEnd) _start = nextId - _start;
        uint256 end = _start + uint256(_countToCheck);
        if (end > nextId) end = nextId;

        mapping(uint256 => WithdrawalRequest) storage withdrawals = userVsWithdrawals[_user];

        ids = new uint256[](end - _start);
        uint256 length = 0;
        uint256 id = _start;
        // Nothing in here can overflow so disable the checks for the loop.
        unchecked {
            for (; id < end; ++id) {
                if (withdrawals[id].status == WITHDRAW_STATUS.UNLOCKING) {
                    ids[length++] = id;
                }
            }
        }

        // Need to force the array length to the correct value using assembly.
        assembly {
            mstore(ids, length)
        }
    }

    //-------------------------------------------
    // AccessManaged functions
    //-------------------------------------------

    /// @notice Allow the AccessManager to update the time lock duration.
    /// @param _newTimeLockDuration The new time lock duration.
    function updateTimeLockDuration(uint64 _newTimeLockDuration) external onlyMaintainer {
        if (_newTimeLockDuration < MIN_TIMELOCK_DURATION || _newTimeLockDuration > MAX_TIMELOCK_DURATION) {
            revert TimelockOutOfRange(_newTimeLockDuration);
        }
        emit TimeLockUpdated(timeLockDuration, _newTimeLockDuration);
        timeLockDuration = _newTimeLockDuration;
    }

    /// @notice Allow maintainer to update the address of the AddressProvider contract.
    /// @param newAddressProvider The new address to set.
    function updateAddressProvider(address newAddressProvider) external onlyMaintainer {
        _updateAddressProvider(newAddressProvider);
    }

    /// @notice Allow maintainer to update the whitelisted merkle root.
    /// @param newRoot The new whitelisted merkle root.
    function updateWhitelistedRoot(bytes32 newRoot) external onlyOperator {
        whitelistedMerkleRoot = newRoot;
        emit WhitelistedRootUpdated(newRoot);
    }

    /// @notice Allow maintainer to update the allowlisted depositors.
    /// @param _addr The address to update.
    /// @param _allowlisted Whether the address is allowlisted for deposits.
    function updateAllowlistedDepositors(address _addr, bool _allowlisted) external onlyMaintainer {
        if (_addr == address(0)) {
            revert Errors.AddressCantBeZero();
        }
        allowlistedDepositors[_addr] = _allowlisted;
        emit AllowlistedDepositorsUpdated(_addr, _allowlisted);
    }

    /// @notice Allow AccessManager to pause the contract.
    /// @dev This function can only be called by the AccessManager.
    function pause() external onlyMaintainer {
        _pause();
    }

    /// @notice Allow AccessManager to unpause the contract.
    /// @dev This function can only be called by the AccessManager.
    function unpause() external onlyMaintainer {
        _unpause();
    }

    //-------------------------------------------
    // Private/Internal functions
    //-------------------------------------------

    /// @notice Mint the equivalent amount of underlying tokens deposited.
    /// @param _amount The amount of underlying tokens deposited.
    function _deposit(uint256 _amount) internal {
        emit Deposited(msg.sender, _amount);
        _mint(msg.sender, _amount);
    }

    /// @notice Mint the equivalent amount of underlying tokens deposited.
    /// @param _amount The amount of underlying tokens deposited.
    /// @param _user The user to deposit for.
    function _depositFor(uint256 _amount, address _user) internal {
        emit Deposited(_user, _amount);
        _mint(_user, _amount);
    }

    /// @notice Withdraw multiple withdrawal requests.
    /// @param _ids The IDs of the withdrawal requests to withdraw.
    /// @return totalAmountWithdrawn The total amount of assets withdrawn.
    function _withdrawMultiple(uint256[] calldata _ids) internal returns (uint256 totalAmountWithdrawn) {
        uint256 i = 0;
        for (; i < _ids.length; ++i) {
            totalAmountWithdrawn += _withdraw(_ids[i]);
        }
        unlockingAmount -= totalAmountWithdrawn;
    }

    /// @notice Withdraw assets from the contract
    /// @param _id The ID of the withdrawal request.
    /// @return amount The amount of assets user received.
    function _withdraw(uint256 _id) internal returns (uint256 amount) {
        WithdrawalRequest storage request = userVsWithdrawals[msg.sender][_id];

        if (request.status != WITHDRAW_STATUS.UNLOCKING || request.releaseTime > block.timestamp) {
            revert CannotWithdraw(_id);
        }
        amount = request.amount;
        request.status = WITHDRAW_STATUS.RELEASED;

        emit Withdraw(_id, msg.sender, amount);
    }

    /// @notice Cancel a withdrawal request.
    /// @param _id The ID of the withdrawal request.
    function _cancelWithdrawalRequest(uint256 _id) internal {
        WithdrawalRequest storage request = userVsWithdrawals[msg.sender][_id];
        if (request.status != WITHDRAW_STATUS.UNLOCKING) {
            revert CannotCancelWithdrawalRequest(_id);
        }
        request.status = WITHDRAW_STATUS.CANCELLED;

        uint256 _amount = request.amount;
        unlockingAmount -= _amount;

        emit WithdrawalRequestCancelled(_id, msg.sender, _amount);

        _mint(msg.sender, _amount);
    }

    /// @notice Set the addressProvider address.
    /// @param newAddressProvider The new value to set
    function _updateAddressProvider(address newAddressProvider) private {
        if (newAddressProvider == address(0)) {
            revert Errors.AddressCantBeZero();
        }
        addressProvider = IAddressProvider(newAddressProvider);
        emit AddressProviderUpdated(newAddressProvider);
    }

    //-------------------------------------------
    // Overrides
    //-------------------------------------------

    /// @notice Update the balances of the token.
    /// @param from The address to transfer from.
    /// @param to The address to transfer to.
    /// @param value The amount to transfer.
    function _update(address from, address to, uint256 value) internal override(ERC20, ERC20Votes) {
        super._update(from, to, value);
    }

    /// @notice Get the nonce for an address.
    /// @param owner The address to get the nonce for.
    /// @return The nonce for the address.
    function nonces(address owner) public view virtual override(ERC20Permit, Nonces) returns (uint256) {
        return super.nonces(owner);
    }
}
