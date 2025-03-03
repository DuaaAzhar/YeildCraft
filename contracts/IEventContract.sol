// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title IEventContract
 * @dev Interface for the EventContract, which defines functions for logging staking, rewards,
 * and pool-related events. This interface is implemented by the EventContract.
 */
interface IEventContract {
    /**
     * @dev Logs the start of staking.
     * @param fromContract Address of the contract initiating staking.
     * @param Admin Address of the admin who started staking.
     * @param stakeStartTime Timestamp when staking started.
     */
    function startStaking(
        address fromContract,
        address Admin,
        uint256 stakeStartTime
    ) external;

    /**
     * @dev Logs an event when a user stakes tokens.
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
    ) external;

    /**
     * @dev Logs an event when rewards are funded.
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
    ) external;

    /**
     * @dev Logs an event when rewards are airdropped to users.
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
    ) external;

    /**
     * @dev Logs an event when excess rewards are withdrawn.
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
    ) external;

    /**
     * @dev Logs an event when staked tokens are burned.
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
    ) external;

    /**
     * @dev Whitelists a contract to allow event emission.
     * @param _address Address of the contract to be whitelisted.
     */
    function whitelistCallerContract(address _address) external;

    /**
     * @dev Removes a contract from the whitelist.
     * @param _address Address of the contract to be removed.
     */
    function removeWhitelistedCallerContract(address _address) external;
}
