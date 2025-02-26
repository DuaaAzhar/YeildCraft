// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IEventContract {
    function whitelistCallerContract(address _address) external;
    function removeWhitelistedCallerContract(address _address) external;
    function stake(address user, uint256 amount, uint256 stakeTime) external;
    function rewardsAirdrop(address Admin, address user, uint256 amount, uint256 timestamp) external;
    function endPoolAndBurn(address Admin, uint256 timestamp, uint256 burnedAmount) external;
    function fundRewards(address Admin, uint256 timestamp, uint256 amount) external;
    function withdrawExcessRewards(address Admin, address to, uint256 amount, uint256 timestamp) external;

}