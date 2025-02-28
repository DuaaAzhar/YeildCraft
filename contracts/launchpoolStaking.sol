// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "./IEventContract.sol";


interface IERC20Burnable is IERC20 {
    function burn(uint256 amount) external;
}

contract StakingRewards is AccessControl {

    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");

    IERC20Burnable public immutable stakingToken; // Token A
    IERC20Burnable public immutable rewardToken; // Token B
    IEventContract public eventContract; //Event Contract

    uint256 public immutable rewardPool;
    uint256 public immutable stakingDuration;
    uint256 public immutable rewardRate; // Tokens per second
    uint8 public immutable rewardTokenDecimals;

    uint256 public totalStaked;
    uint256 public lastUpdateTime;
    uint256 public rewardPerTokenStored;
    uint256 public stakingStartTime;
    uint256 public stakingEndTime;
    uint256 public lastAirdropIndex; // Tracks the last processed index in the staker list
    bool public rewardsDistributed; //Tracks when all airdrops have done
    uint256 public totalRewardFunds; // Tracks funded rewards


    address[] public stakerList; // List of stakers
    mapping(address => Staker) public stakers;
    mapping(address => bool) public hasReceivedAirdrop; // Tracks if a user received an airdrop


    event EventContractUpdated(address indexed _prevEventContract, address indexed _updatedEventContract);

    struct Staker {
        uint256 stakedAmount;
        uint256 rewardPerTokenPaid;
        uint256 rewards;
    }


    modifier onlyAdmin() {
        require(hasRole(ADMIN_ROLE, msg.sender), "Only admin can perform this action");
        _;
    }

    constructor(address _stakingToken, address _rewardToken, address _eventContract, uint8 _rewardTokenDecimals, uint256 _stakingDuration, uint256 _rewardPool) {
        stakingToken = IERC20Burnable(_stakingToken);
        rewardToken = IERC20Burnable(_rewardToken);
        eventContract = IEventContract(_eventContract);
        rewardPool = _rewardPool * (10 ** uint256(_rewardTokenDecimals));
        stakingDuration = _stakingDuration;
        rewardRate = rewardPool / stakingDuration; // Reward distributed per second
        rewardTokenDecimals = _rewardTokenDecimals;
        
        _setupRole(ADMIN_ROLE, msg.sender); // Grant admin role to contract deployer
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
    }

    modifier updateReward(address account) {
        if (block.timestamp >= stakingEndTime) {
            lastUpdateTime = stakingEndTime;
        }
        rewardPerTokenStored = rewardPerToken();
        lastUpdateTime = block.timestamp;
        if (account != address(0)) {
            stakers[account].rewards = earned(account);
            stakers[account].rewardPerTokenPaid = rewardPerTokenStored;
        }
        _;
    }

    function rewardPerToken() public view returns (uint256) {
        if (totalStaked == 0) {
            return rewardPerTokenStored;
        }
        return rewardPerTokenStored + ((min(block.timestamp, stakingEndTime) - lastUpdateTime) * rewardRate * 1e18) / normalizeAmount(totalStaked);
    }

    function earned(address account) public view returns (uint256) {
        if (hasReceivedAirdrop[account]) {
            return 0; // If reward is already claimed, return 0
        }
        return ((normalizeAmount(stakers[account].stakedAmount) * (rewardPerToken() - stakers[account].rewardPerTokenPaid)) / 1e18) + stakers[account].rewards;
    }

    function startStaking(uint256 _stakingStartTime) public onlyAdmin {
        require(_stakingStartTime >= block.timestamp,"Start time must be in future");
        if(stakingStartTime!= 0){
            require(block.timestamp < stakingStartTime, "Staking already started");
        }
        stakingStartTime = _stakingStartTime;
        stakingEndTime = stakingStartTime + stakingDuration;
        lastUpdateTime = stakingStartTime;

        eventContract.startStaking(address(this), msg.sender, stakingStartTime);
    }

    function stake(uint256 amount) external updateReward(msg.sender) {
        require(stakingStartTime!=0 && block.timestamp >= stakingStartTime, "Staking has not started yet");
        require(block.timestamp < stakingEndTime, "Staking period has ended");
        require(amount > 0, "Cannot stake 0");

        stakingToken.transferFrom(msg.sender, address(this), amount);
        
        if (stakers[msg.sender].stakedAmount == 0) {
            stakerList.push(msg.sender); // Add to staker list if first time staking
        }

        stakers[msg.sender].stakedAmount += amount;
        totalStaked += amount;
        eventContract.stake( address(this), msg.sender, amount, block.timestamp);
    }

    function normalizeAmount(uint256 amount) internal view returns (uint256) {
        if (rewardTokenDecimals < 18) {
            return amount / (10 ** (18 - rewardTokenDecimals));
        } else {
            return amount;
        }
    }

    function getUserRewardDetails(address account) external view returns (
        uint256 reward,
        uint256 timestamp,
        uint256 timeDifference,
        uint256 rewardPerSecond,
        uint256 stakingPercentage
    ) {
        reward = earned(account);
        timestamp = block.timestamp;
        timeDifference = block.timestamp > stakingEndTime ? stakingEndTime - lastUpdateTime : block.timestamp - lastUpdateTime;
        rewardPerSecond = rewardRate;
        stakingPercentage = totalStaked > 0 ? (stakers[account].stakedAmount * 1e18) / totalStaked : 0;
    }
    
    
    
    function burnStakedTokens() external onlyAdmin {
        require(rewardsDistributed, "Rewards not Airdropped yet");
        require(
            block.timestamp >= stakingEndTime,
            "Staking period not yet over"
        );

        uint256 amountToBurn = totalStaked;
        totalStaked = 0;
        stakingToken.burn(amountToBurn);

        eventContract.burnStakedTokens(address(this), msg.sender, block.timestamp, amountToBurn);
    }

    function min(uint256 a, uint256 b) internal pure returns (uint256) {
        return a < b ? a : b;
    }

    /**
     * @dev Admin-only function to distribute rewards via airdrop after staking period ends.
     * This function processes up to 50 users per call to avoid gas limit issues.
     */
    function airdropRewards(uint256 batchSize) external onlyAdmin {
        require(block.timestamp >= stakingEndTime, "Airdrop can only be executed after staking period");
        require(lastAirdropIndex < stakerList.length, "All users have received airdrop");

        uint256 endIndex = min(lastAirdropIndex + batchSize, stakerList.length); // Process max 50 users per call

        for (uint256 i = lastAirdropIndex; i < endIndex; i++) {
            address user = stakerList[i];

            if (!hasReceivedAirdrop[user] && stakers[user].stakedAmount > 0) {
                uint256 reward = earned(user);

                if (reward > 0) {
                    hasReceivedAirdrop[user] = true; // Mark user as rewarded
                    totalRewardFunds -= (reward / (10 ** uint256(rewardTokenDecimals)));
                    rewardToken.transfer(user, reward);
                    eventContract.rewardsAirdrop(address(this), msg.sender, user, reward, block.timestamp);
                }
            }
        }

        lastAirdropIndex = endIndex; // Update the index for the next batch
        if (lastAirdropIndex == stakerList.length) {
            rewardsDistributed = true;
        }
    }

     function fundRewards(uint256 amount) external onlyAdmin {
        require(
            ((totalRewardFunds + amount)*(10 ** uint256(rewardTokenDecimals))) <= rewardPool,
            "Cannot fund beyond rewardPool"
        );

        rewardToken.transferFrom(
            msg.sender,
            address(this),
            amount * (10 ** uint256(rewardTokenDecimals))
        );
        totalRewardFunds += amount;

        eventContract.fundRewards(address(this), msg.sender, block.timestamp, amount);
    }

     function withdrawExcessRewards(
        address to
    ) external onlyAdmin {
        require(to != address(0), "Invalid recipient address");
        require(totalRewardFunds >0 ,"No excess rewards");
        require(rewardsDistributed, "Rewards not distributed yet");

        
        rewardToken.transfer(to, totalRewardFunds* (10 ** uint256(rewardTokenDecimals)));
        

        eventContract.withdrawExcessRewards(
            address(this), 
            msg.sender,
            to,
            totalRewardFunds,
            block.timestamp
        );
        totalRewardFunds = 0 ;
    }

    function updateEventContract(address _eventContract)external onlyAdmin {
        require(eventContract != IEventContract(_eventContract), "Already set");
        address prevEventContract = address(eventContract);
        eventContract = IEventContract(_eventContract);
        emit EventContractUpdated(prevEventContract, address(eventContract));
    }

    /**
     * @dev Returns the total number of stakers
     */
    function getStakerCount() external view returns (uint256) {
        return stakerList.length;
    }
}