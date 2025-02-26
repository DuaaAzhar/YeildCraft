// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "@openzeppelin/contracts/access/Ownable.sol";


/**
 * @title EventContract
 * @dev A contract to manage events related to staking, rewards, and pool management.
 */
contract EventContract is Ownable {
    // Mapping to track whitelisted validator contracts
    mapping(address => bool) private whitelistedCallers;

    event Staked(address indexed user, uint256 stakeTime, uint256 amount);
    event RewardsAirdropped(address indexed Admin, address indexed user, uint256 amount, uint256 timestamp);
    event PoolEndedAndBurned(address indexed Admin, uint256 indexed timestamp, uint256 burnedAmount);
    event RewardsFunded(address indexed Admin, uint256 timestamp, uint256 amount);
    event ExcessRewardsWithdrawn(address indexed Admin, address indexed to, uint256 amount, uint256 timestamp);
    event CallerWhitelisted(address indexed validator);
    event RemoveWhitelistedCaller(address indexed validator);

    modifier onlyWhitelisted() {
        require(whitelistedCallers[msg.sender], "Caller not whitelisted!");
        _;
    }

    function whitelistCallerContract(address _address) public onlyOwner {
        require(!whitelistedCallers[_address], "Already whitelisted!");
        whitelistedCallers[_address] = true;
        emit CallerWhitelisted(_address);
    }

    function removeWhitelistedCallerContract(address _address) public onlyOwner {
        require(whitelistedCallers[_address], "Not whitelisted!");
        whitelistedCallers[_address] = false;
        emit RemoveWhitelistedCaller(_address);
    }

    function stake(address user, uint256 amount, uint256 stakeTime) external onlyWhitelisted {
        emit Staked(user, stakeTime, amount);
    }

    function rewardsAirdrop(address Admin, address user, uint256 amount, uint256 timestamp) external onlyWhitelisted {
        emit RewardsAirdropped(Admin, user, amount, timestamp);
    }

    function endPoolAndBurn(address Admin, uint256 timestamp, uint256 burnedAmount) external onlyWhitelisted {
        emit PoolEndedAndBurned(Admin, timestamp, burnedAmount);
    }

    function fundRewards(address Admin, uint256 timestamp, uint256 amount) external onlyWhitelisted {
        emit RewardsFunded(Admin, timestamp, amount);
    }

    function withdrawExcessRewards(address Admin, address to, uint256 amount, uint256 timestamp) external onlyWhitelisted {
        emit ExcessRewardsWithdrawn(Admin, to, amount, timestamp);
    }
}
