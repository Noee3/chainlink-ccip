// SPDX-License-Identifier: BUSL-1.1
pragma solidity 0.8.30;

import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {Pausable} from "@openzeppelin/contracts/utils/Pausable.sol";
import {MerkleProof} from "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

import {IAddressProvider} from "../interfaces/IAddressProvider.sol";
import {Errors} from "../libraries/Errors.sol";
import {Roles} from "../libraries/Roles.sol";

/// @title RewardDistributor
/// @notice Contract to distribute rewards using a merkle tree.
contract RewardDistributor is Pausable, ReentrancyGuard {
    using SafeERC20 for IERC20;

    //-------------------------------------------
    // Storage
    //-------------------------------------------

    struct MerkleDrop {
        bytes32 root;
        uint256 totalAmount;
        uint64 startTime;
        uint64 expiryTime;
    }

    struct ClaimCallData {
        uint64 epochId;
        address account;
        uint256 amount;
        bytes32[] merkleProof;
    }

    /// @notice The addressProvider contract
    IAddressProvider public addressProvider;
    /// @dev The length of a claim/allocate epoch
    uint64 public constant EPOCH_LENGTH = 28 days;
    /// @notice The token to distribute.
    IERC20 public immutable TOKEN;
    /// @notice The total amount of tokens claimed.
    uint256 public totalClaimed;
    /// @notice The last epoch id.
    uint64 public lastEpochId = 1;
    /// @notice The merkle drops.
    mapping(uint64 epochId => MerkleDrop merkleDrop) public merkleDrops;
    /// @notice The rewards already claimed.
    mapping(address account => mapping(uint64 epochId => bool hasClaimed)) public hasClaimed;
    /// @notice Tracks total amount of user claimed amounts.
    mapping(address account => uint256 totalClaimed) public totalClaimedPerUser;
    /// @notice Maps total claimed amount per epoch.
    mapping(uint64 epochId => uint256 totalClaimed) public totalClaimedPerEpoch;

    //-------------------------------------------
    // Events
    //-------------------------------------------

    /// @notice Emitted when the root is updated.
    /// @param epochId The epoch id.
    /// @param root The merkle's tree root.
    /// @param totalAmount The totalAmount to distribute.
    /// @param startTime The start time of the epoch.
    /// @param endTime The time at which all none claimed token will be send to the expiredRewardsRecipient address.
    event MerkleDropUpdated(uint64 epochId, bytes32 root, uint256 totalAmount, uint64 startTime, uint64 endTime);

    /// @notice Emitted when tokens are rescued.
    /// @param token The address of the token.
    /// @param to The address of the recipient.
    /// @param amount The amount of tokens rescued.
    event EmergencyRescued(address token, address to, uint256 amount);

    /// @notice Emitted when an account claims rewards.
    /// @param epochId The epochId claimed.
    /// @param account The address of the claimer.
    /// @param amount The amount of rewards claimed.
    event RewardsClaimed(uint64 epochId, address account, uint256 amount);

    /// @notice Emitted when expired rewards are forwarded.
    /// @param epochId The epochId forwarded.
    /// @param amount The amount of rewards forwarded.
    event ExpiredRewardsForwarded(uint64 epochId, uint256 amount);

    /// @notice Emitted when the addressProvider is updated.
    /// @param newAddressProvider The new addressProvider.
    event AddressProviderUpdated(address newAddressProvider);

    //-------------------------------------------
    // Errors
    //-------------------------------------------

    /// @notice Thrown when the proof is invalid or expired.
    error ProofInvalid();
    /// @notice Thrown when the claimer has already claimed the rewards.
    error AlreadyClaimed();
    /// @notice Thrown when epoch expired.
    error EpochExpired();
    /// @notice Thrown when epoch didn't expired.
    error EpochNotExpired();
    /// @notice Thrown when claim windows didn't not start.
    error NotStarted();
    /// @notice Thrown when epoch is zero.
    error EpochZeroNotAllowed();
    /// @notice Thrown when epoch can't be updated.
    error EpochCantBeUpdated();
    /// @notice Thrown when epoch updated create a gap.
    error EpochGapNotAllowed();
    /// @notice Thrown when totalAmountClaimed for the epoch after a claim will exceed the total amount to distribute.
    error TotalEpochRewardsExceeded();
    /// @notice Thrown when the epochIds array is empty.
    error EmptyArray();
    /// @notice Thrown when the epoch is already set.
    error EpochAlreadySet();

    //----------------------------------------
    // Modifiers
    //----------------------------------------

    /// @notice check that msg.sender has MAINTAINER_ROLE
    modifier onlyMaintainer() {
        bytes32 role = Roles.MAINTAINER_ROLE;
        if (!addressProvider.getAccessController().hasRole(role, msg.sender)) {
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

    //-------------------------------------------
    // Constructor
    //-------------------------------------------

    /// @notice Constructs RewardsDistributor contract.
    /// @param _addressProvider The address of the AddressProvider.
    /// @param _token The address of the token to distribute.
    constructor(address _addressProvider, address _token) {
        _setAddressProvider(_addressProvider);
        TOKEN = IERC20(_token);
    }

    //-------------------------------------------
    // External Functions
    //-------------------------------------------

    /// @notice Claims rewards for multi Epoch.
    /// @param _claimsData The claim data array info.
    function claims(ClaimCallData[] calldata _claimsData) external whenNotPaused nonReentrant {
        uint256 len = _claimsData.length;
        if (len == 0) revert EmptyArray();
        uint256 i;
        for (; i < len; ++i) {
            _claim(_claimsData[i].epochId, _claimsData[i].account, _claimsData[i].amount, _claimsData[i].merkleProof);
        }
    }

    /// @notice Transfer expired rewards to the fee collector.
    /// @param _epochIds The list of epoch that will be claimed.
    function forwardExpiredRewards(uint64[] calldata _epochIds) external {
        uint256 len = _epochIds.length;
        if (len == 0) revert EmptyArray();
        uint256 i;
        uint256 totalExpiredRewards;
        for (; i < len; ++i) {
            uint64 epochId = _epochIds[i];
            uint256 expiredRewards = _getEpochExpiredRewards(epochId);
            totalExpiredRewards += expiredRewards;
            totalClaimedPerEpoch[epochId] += expiredRewards;

            emit ExpiredRewardsForwarded(epochId, expiredRewards);
        }
        totalClaimed += totalExpiredRewards;
        TOKEN.safeTransfer(addressProvider.getAddress("FeeCollector"), totalExpiredRewards);
    }

    /// @notice Get the total rewards that can be forward to the recipient address for the list of epoch.
    /// @dev will revert if an epoch is not expired.
    /// @param _epochIds The list of epoch to check.
    function getExpiredEpochRewards(uint64[] calldata _epochIds) external view returns (uint256 totalExpiredRewards) {
        uint256 len = _epochIds.length;
        if (len == 0) revert EmptyArray();
        uint256 i;
        for (; i < len; ++i) {
            totalExpiredRewards += _getEpochExpiredRewards(_epochIds[i]);
        }
    }

    //-------------------------------------------
    // AccessManaged Functions
    //-------------------------------------------

    /// @notice Updates the merkleDrop for a specific epoch.
    /// @dev This function can only be called by AccessManager.
    function updateMerkleDrop(uint64 _epoch, MerkleDrop memory _merkleDrop) external onlyOperator {
        if (_epoch == 0) revert EpochZeroNotAllowed();
        if (_merkleDrop.expiryTime - _merkleDrop.startTime < EPOCH_LENGTH) revert EpochExpired();
        uint64 nextEpoch = lastEpochId + 1;
        if (_epoch > nextEpoch || (_epoch == nextEpoch && merkleDrops[_epoch - 1].startTime == 0)) {
            revert EpochGapNotAllowed();
        }
        uint64 epochStartTime = merkleDrops[_epoch].startTime;
        if (epochStartTime != 0 && epochStartTime < uint64(block.timestamp)) {
            revert EpochCantBeUpdated();
        }
        if (_epoch == nextEpoch) {
            lastEpochId = _epoch;
        }
        merkleDrops[_epoch] = _merkleDrop;
        emit MerkleDropUpdated(
            _epoch, _merkleDrop.root, _merkleDrop.totalAmount, _merkleDrop.startTime, _merkleDrop.expiryTime
        );
    }

    /// @notice Allow to rescue tokens own by the contract.
    /// @param _token The address of the token.
    /// @param _to The address of the recipient.
    /// @param _amount The amount of tokens to rescue.
    function emergencyRescue(address _token, address _to, uint256 _amount) external onlyMaintainer whenPaused {
        emit EmergencyRescued(_token, _to, _amount);
        IERC20(_token).safeTransfer(_to, _amount);
    }

    /// @notice Allow maintainer to update the address of the AddressProvider contract.
    /// @param newAddressProvider The new address to set.
    function setAddressProvider(address newAddressProvider) external onlyMaintainer {
        _setAddressProvider(newAddressProvider);
    }

    /// @notice Allow AccessManager to pause the contract.
    /// @dev This function can only be called by AccessManager.
    function pause() external onlyMaintainer {
        _pause();
    }

    /// @notice Allow AccessManager to unpause the contract
    /// @dev This function can only be called by AccessManager
    function unpause() external onlyMaintainer {
        _unpause();
    }

    //-------------------------------------------
    // Internal Functions
    //-------------------------------------------

    /// @notice Claims rewards.
    /// @param _account The address of the claimer.
    /// @param _amount The amount that the account should claim for the epoch.
    /// @param _proof The merkle proof that validates this claim.
    function _claim(uint64 _epochId, address _account, uint256 _amount, bytes32[] calldata _proof) private {
        MerkleDrop memory _merkleDrop = merkleDrops[_epochId];

        uint64 currentTimetamp = uint64(block.timestamp);
        if (currentTimetamp > _merkleDrop.expiryTime) revert EpochExpired();
        if (currentTimetamp < _merkleDrop.startTime) revert NotStarted();
        if (hasClaimed[_account][_epochId]) revert AlreadyClaimed();
        /// @dev Merkle leaves are double-hashed to avoid second preimage attack:
        /// https://www.rareskills.io/post/merkle-tree-second-preimage-attack
        bytes32 leaf = keccak256(bytes.concat(keccak256(abi.encode(_epochId, _account, _amount))));
        bool isValidProof = MerkleProof.verify(_proof, _merkleDrop.root, leaf);
        if (!isValidProof) revert ProofInvalid();
        totalClaimed += _amount;
        totalClaimedPerEpoch[_epochId] += _amount;
        if (totalClaimedPerEpoch[_epochId] > _merkleDrop.totalAmount) revert TotalEpochRewardsExceeded();

        hasClaimed[_account][_epochId] = true;
        totalClaimedPerUser[_account] += _amount;
        emit RewardsClaimed(_epochId, _account, _amount);
        TOKEN.safeTransfer(_account, _amount);
    }

    function _getEpochExpiredRewards(uint64 _epochId) private view returns (uint256 epochExpiredRewards) {
        MerkleDrop memory _merkleDrop = merkleDrops[_epochId];
        if (_merkleDrop.expiryTime >= uint64(block.timestamp)) revert EpochNotExpired();
        epochExpiredRewards = _merkleDrop.totalAmount - totalClaimedPerEpoch[_epochId];
    }

    /// @notice Set the addressProvider address.
    /// @param newAddressProvider The new value to set
    function _setAddressProvider(address newAddressProvider) private {
        if (newAddressProvider == address(0)) {
            revert Errors.AddressCantBeZero();
        }
        addressProvider = IAddressProvider(newAddressProvider);
        emit AddressProviderUpdated(newAddressProvider);
    }
}
