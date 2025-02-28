// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IEventContract {
    function whitelistCallerContract(address _address) external;
    function removeWhitelistedCallerContract(address _address) external;
    function stake(address fromContract, address user, uint256 amount, uint256 stakeTime) external;
    function rewardsAirdrop(address fromContract, address Admin, address user, uint256 amount, uint256 timestamp) external;
    function burnStakedTokens(address fromContract, address Admin, uint256 timestamp, uint256 burnedAmount) external;
    function fundRewards(address fromContract, address Admin, uint256 timestamp, uint256 amount) external;
    function withdrawExcessRewards(address fromContract, address Admin, address to, uint256 amount, uint256 timestamp) external;
    function startStaking(address fromContract, address Admin, uint256 stakeStartTime) external;
}