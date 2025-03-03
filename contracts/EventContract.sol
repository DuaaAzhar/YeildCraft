// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title EventContract
 * @dev A contract to manage event logging for staking, rewards, and pool management.
 * This contract allows only whitelisted validator contracts to emit events.
 */

contract EventContract is Ownable {
    // Mapping to track whitelisted contracts
    mapping(address => bool) public whitelistedCallers;

    /**
     * @dev Emitted when staking starts.
     * @param fromContract Address of the contract initiating staking.
     * @param Admin Address of the admin who started staking.
     * @param stakeStartTime Timestamp when staking started.
     */
    event StakingStarted(
        address indexed fromContract,
        address indexed Admin,
        uint256 indexed stakeStartTime
    );

    /**
     * @dev Emitted when a user stakes tokens.
     * @param fromContract Address of the contract processing the stake.
     * @param user Address of the user staking tokens.
     * @param stakeTime Timestamp when staking occurred.
     * @param amount Amount of tokens staked.
     */
    event Staked(
        address indexed fromContract,
        address indexed user,
        uint256 stakeTime,
        uint256 amount
    );

    /**
     * @dev Emitted when rewards are funded.
     * @param fromContract Address of the contract funding rewards.
     * @param Admin Address of the admin funding rewards.
     * @param timestamp Timestamp when rewards were funded.
     * @param amount Amount of rewards funded.
     */
    event RewardsFunded(
        address indexed fromContract,
        address indexed Admin,
        uint256 timestamp,
        uint256 amount
    );

    /**
     * @dev Emitted when rewards are airdropped to users.
     * @param fromContract Address of the contract executing the airdrop.
     * @param Admin Address of the admin performing the airdrop.
     * @param user Address of the user receiving the airdrop.
     * @param amount Amount of rewards airdropped.
     * @param timestamp Timestamp when the airdrop occurred.
     */
    event RewardsAirdropped(
        address indexed fromContract,
        address indexed Admin,
        address indexed user,
        uint256 amount,
        uint256 timestamp
    );

    /**
     * @dev Emitted when excess rewards are withdrawn.
     * @param fromContract Address of the contract from which excess rewards are withdrawn.
     * @param Admin Address of the admin withdrawing rewards.
     * @param to Address of the recipient.
     * @param amount Amount of excess rewards withdrawn.
     * @param timestamp Timestamp when the withdrawal occurred.
     */
    event ExcessRewardsWithdrawn(
        address indexed fromContract,
        address indexed Admin,
        address indexed to,
        uint256 amount,
        uint256 timestamp
    );

    /**
     * @dev Emitted when staked tokens are burned.
     * @param fromContract Address of the contract initiating the burn.
     * @param Admin Address of the admin executing the burn.
     * @param timestamp Timestamp when the burn occurred.
     * @param burnedAmount Amount of staked tokens burned.
     */
    event BurnedStakedTokens(
        address indexed fromContract,
        address indexed Admin,
        uint256 indexed timestamp,
        uint256 burnedAmount
    );

    /**
     * @dev Emitted when a contract is whitelisted.
     * @param callerContract Address of the whitelisted contract.
     */
    event CallerWhitelisted(address indexed callerContract);

    /**
     * @dev Emitted when a contract is removed from the whitelist.
     * @param callerContract Address of the removed contract.
     */
    event RemoveWhitelistedCaller(address indexed callerContract);

    /**
     * @dev Modifier to restrict access to only whitelisted contracts.
     */
    modifier onlyWhitelisted() {
        require(whitelistedCallers[msg.sender], "Caller not whitelisted!");
        _;
    }

    /**
     * @dev Emits an event to signal the start of staking.
     * Can only be called by a whitelisted contract.
     * @param fromContract Address of the contract initiating staking.
     * @param Admin Address of the admin who started staking.
     * @param stakeStartTime Timestamp when staking started.
     */
    function startStaking(
        address fromContract,
        address Admin,
        uint256 stakeStartTime
    ) external onlyWhitelisted {
        emit StakingStarted(fromContract, Admin, stakeStartTime);
    }

    /**
     * @dev Emits an event when a user stakes tokens.
     * Can only be called by a whitelisted contract.
     * @param fromContract Address of the contract processing the stake.
     * @param user Address of the user staking tokens.
     * @param amount Amount of tokens staked.
     * @param stakeTime Timestamp when staking occurred.
     */
    function stake(
        address fromContract,
        address user,
        uint256 amount,
        uint256 stakeTime
    ) external onlyWhitelisted {
        emit Staked(fromContract, user, stakeTime, amount);
    }

    /**
     * @dev Emits an event when rewards are funded.
     * Can only be called by a whitelisted contract.
     * @param fromContract Address of the contract funding rewards.
     * @param Admin Address of the admin funding rewards.
     * @param timestamp Timestamp when rewards were funded.
     * @param amount Amount of rewards funded.
     */
    function fundRewards(
        address fromContract,
        address Admin,
        uint256 timestamp,
        uint256 amount
    ) external onlyWhitelisted {
        emit RewardsFunded(fromContract, Admin, timestamp, amount);
    }

    /**
     * @dev Emits an event when rewards are airdropped.
     * Can only be called by a whitelisted contract.
     * @param fromContract Address of the contract executing the airdrop.
     * @param Admin Address of the admin performing the airdrop.
     * @param user Address of the user receiving the airdrop.
     * @param amount Amount of rewards airdropped.
     * @param timestamp Timestamp when the airdrop occurred.
     */
    function rewardsAirdrop(
        address fromContract,
        address Admin,
        address user,
        uint256 amount,
        uint256 timestamp
    ) external onlyWhitelisted {
        emit RewardsAirdropped(fromContract, Admin, user, amount, timestamp);
    }

    /**
     * @dev Emits an event when excess rewards are withdrawn.
     * Can only be called by a whitelisted contract.
     * @param fromContract Address of the contract from which excess rewards are withdrawn.
     * @param Admin Address of the admin withdrawing rewards.
     * @param to Address of the recipient.
     * @param amount Amount of excess rewards withdrawn.
     * @param timestamp Timestamp when the withdrawal occurred.
     */
    function withdrawExcessRewards(
        address fromContract,
        address Admin,
        address to,
        uint256 amount,
        uint256 timestamp
    ) external onlyWhitelisted {
        emit ExcessRewardsWithdrawn(fromContract, Admin, to, amount, timestamp);
    }

    /**
     * @dev Emits an event when staked tokens are burned.
     * Can only be called by a whitelisted contract.
     * @param fromContract Address of the contract initiating the burn.
     * @param Admin Address of the admin executing the burn.
     * @param timestamp Timestamp when the burn occurred.
     * @param burnedAmount Amount of staked tokens burned.
     */
    function burnStakedTokens(
        address fromContract,
        address Admin,
        uint256 timestamp,
        uint256 burnedAmount
    ) external onlyWhitelisted {
        emit BurnedStakedTokens(fromContract, Admin, timestamp, burnedAmount);
    }

    /**
     * @dev Whitelists a contract to allow event emission.
     * Can only be called by the owner.
     * @param _address Address of the contract to be whitelisted.
     */
    function whitelistCallerContract(address _address) public onlyOwner {
        require(!whitelistedCallers[_address], "Already whitelisted!");
        whitelistedCallers[_address] = true;
        emit CallerWhitelisted(_address);
    }

    /**
     * @dev Removes a contract from the whitelist.
     * Can only be called by the owner.
     * @param _address Address of the contract to be removed.
     */
    function removeWhitelistedCallerContract(
        address _address
    ) public onlyOwner {
        require(whitelistedCallers[_address], "Not whitelisted!");
        whitelistedCallers[_address] = false;
        emit RemoveWhitelistedCaller(_address);
    }
}
