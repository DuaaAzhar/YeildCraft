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

    event Staked(address indexed fromContract, address indexed user, uint256 stakeTime, uint256 amount);
    event RewardsAirdropped(address indexed fromContract,address indexed Admin, address indexed user, uint256 amount, uint256 timestamp);
    event BurnedStakedTokens(address indexed fromContract, address indexed Admin, uint256 indexed timestamp, uint256 burnedAmount);
    event RewardsFunded(address indexed fromContract, address indexed Admin, uint256 timestamp, uint256 amount);
    event ExcessRewardsWithdrawn(address indexed fromContract, address indexed Admin, address indexed to, uint256 amount, uint256 timestamp);
    event CallerWhitelisted(address indexed callerContract);
    event RemoveWhitelistedCaller(address indexed callerContract);
    event StakingStarted(address indexed fromContract, address indexed Admin, uint256 indexed stakeStartTime);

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

    function stake(address fromContract, address user, uint256 amount, uint256 stakeTime) external onlyWhitelisted {
        emit Staked(fromContract, user, stakeTime, amount);
    }

    function rewardsAirdrop(address fromContract, address Admin, address user, uint256 amount, uint256 timestamp) external onlyWhitelisted {
        emit RewardsAirdropped(fromContract, Admin, user, amount, timestamp);
    }

    function burnStakedTokens(address fromContract, address Admin, uint256 timestamp, uint256 burnedAmount) external onlyWhitelisted {
        emit BurnedStakedTokens(fromContract, Admin, timestamp, burnedAmount);
    }

    function fundRewards(address fromContract, address Admin, uint256 timestamp, uint256 amount) external onlyWhitelisted {
        emit RewardsFunded(fromContract, Admin, timestamp, amount);
    }

    function withdrawExcessRewards(address fromContract, address Admin, address to, uint256 amount, uint256 timestamp) external onlyWhitelisted {
        emit ExcessRewardsWithdrawn(fromContract, Admin, to, amount, timestamp);
    }

    function startStaking(address fromContract, address Admin, uint256 stakeStartTime) external onlyWhitelisted {
        emit StakingStarted(fromContract, Admin, stakeStartTime);
    }
    
}
