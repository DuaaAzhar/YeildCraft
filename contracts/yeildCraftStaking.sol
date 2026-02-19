// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "./IEventContract.sol";
import "hardhat/console.sol";
/**
 * @dev Interface for a burnable ERC20 token.
 */
interface IERC20Burnable is IERC20 {
    function burn(uint256 amount) external;
}
/**
 * @title StakingRewards
 * @dev A contract for staking and distributing rewards over a fixed duration.
 */
contract StakingRewards is AccessControl, ReentrancyGuard {
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    
    
    // Immutable state variables for staking and reward tokens
    IERC20Burnable public immutable stakingToken; // Token A
    IERC20Burnable public immutable rewardToken; // Token B
    IEventContract public eventContract; // Event contract for logging actions
    
    
    // Immutable reward parameters
    uint256 public immutable rewardPool;
    uint256 private immutable rewardPoolAmount;
    uint256 public immutable stakingDuration;
    uint256 public immutable rewardRate; // Tokens rewarded per second
    uint8 public immutable rewardTokenDecimals;
    uint8 constant fixedTokenDecimals = 18;
    // Staking and reward tracking variables
    uint256 public totalStaked;
    uint256 public lastUpdateTime;
    uint256 public rewardPerTokenStored;
    uint256 public stakingStartTime;
    uint256 public stakingEndTime;
    uint256 public lastAirdropIndex; // Tracks the last processed index in the staker list
    bool public rewardsDistributed; //Tracks when all airdrops have done
    uint256 public totalRewardFunds; // Tracks funded rewards
    
    
    // List of stakers and mappings for tracking stakes
    address[] private stakerList;
    mapping(address => Staker) private stakers;
    mapping(address => bool) public hasReceivedAirdrop; // Tracks if a user received an airdrop
    
    
    /**
     * @dev Event emitted when the event contract is updated.
     * @param _prevEventContract The previous event contract address.
     * @param _updatedEventContract The new event contract address.
     */
    event EventContractUpdated(
        address indexed _prevEventContract,
        address indexed _updatedEventContract
    );
    
    /**
     * @dev Struct to store staker details.
     */
    struct Staker {
        uint256 stakedAmount;
        uint256 rewardPerTokenPaid;
        uint256 rewards;
    }
    
    
    /**
     * @dev Modifier to restrict access to admin-only functions.
     */
    modifier onlyAdmin() {
        require(
            hasRole(ADMIN_ROLE, msg.sender),
            "Only admin can perform this action"
        );
        _;
    }
    /**
     * @dev Constructor to initialize staking and reward parameters.
     * @param _stakingToken Address of the staking token.
     * @param _rewardToken Address of the reward token.
     * @param _eventContract Address of the event contract.
     * @param _rewardTokenDecimals Number of decimals for the reward token.
     * @param _stakingDuration Duration of the staking period.
     * @param _rewardPool Total reward pool available.
     */
    constructor(
        address _stakingToken,
        address _rewardToken,
        address _eventContract,
        uint8 _rewardTokenDecimals,
        uint256 _stakingDuration,
        uint256 _rewardPool
    ) {
        stakingToken = IERC20Burnable(_stakingToken);
        rewardToken = IERC20Burnable(_rewardToken);
        eventContract = IEventContract(_eventContract);
        rewardPool = _rewardPool * (10 ** uint256(fixedTokenDecimals));
        rewardPoolAmount = _rewardPool;
        stakingDuration = _stakingDuration;
        rewardRate = rewardPool / stakingDuration; // Reward distributed per second
        rewardTokenDecimals = _rewardTokenDecimals;
        _setupRole(ADMIN_ROLE, msg.sender); // Grant admin role to contract deployer
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
    }
    /**
     * @dev Modifier to update reward details before executing a function.
     */
    modifier updateReward(address account) {
        if (block.timestamp >= stakingEndTime) {
            lastUpdateTime = stakingEndTime;
        }
        rewardPerTokenStored = rewardPerToken();
        console.log("rewardPerTokenStored: ",rewardPerTokenStored);
        lastUpdateTime = block.timestamp;
        if (account != address(0)) {
            stakers[account].rewards = earned(account);
            console.log("staker rewards: ",stakers[account].rewards);
            stakers[account].rewardPerTokenPaid = rewardPerTokenStored;
        }
        _;
    }
    /**
     * @dev Starts the staking process by setting the staking start time.
     * @param _stakingStartTime The timestamp for when staking begins.
     */
    function startStaking(uint256 _stakingStartTime) public onlyAdmin {
        require(
            _stakingStartTime >= block.timestamp,
            "Start time must be in future"
        );
        if (stakingStartTime != 0) {
            require(
                block.timestamp < stakingStartTime,
                "Staking already started"
            );
        }
        stakingStartTime = _stakingStartTime;
        stakingEndTime = stakingStartTime + stakingDuration;
        lastUpdateTime = stakingStartTime;
        eventContract.startStaking(address(this), msg.sender, stakingStartTime);
    }
    
    /**
     * @dev Allows users to stake tokens.
     * @param amount The amount of tokens to stake.
     */
    function stake(uint256 amount) external nonReentrant updateReward(msg.sender) {
        require(
            stakingStartTime != 0 && block.timestamp >= stakingStartTime,
            "Staking has not started yet"
        );
        require(block.timestamp < stakingEndTime, "Staking period has ended");
        require(amount > 0, "Cannot stake 0");
        
        if (stakers[msg.sender].stakedAmount == 0) {
            stakerList.push(msg.sender); // Add to staker list if first time staking
        }
        stakers[msg.sender].stakedAmount += amount;
        totalStaked += amount;
        // stakingToken.transferFrom(msg.sender, address(this), amount);
        eventContract.stake(address(this), msg.sender, amount, block.timestamp);
    }
    
    /**
     * @dev Admin-only function to fund rewards pool.
     * Ensures total funds do not exceed the allocated reward pool.
     * @param amount The amount of rewards to be funded.
     */
    function fundRewards(uint256 amount) external onlyAdmin {
        require(amount > 0, "Invalid Amount");
        require(
            (totalRewardFunds + amount) <= (rewardPoolAmount * (10 ** uint256(rewardTokenDecimals))),
            "Cannot fund beyond rewardPool"
        );
        rewardToken.transferFrom(msg.sender, address(this), amount);
        totalRewardFunds += amount;
        eventContract.fundRewards(
            address(this),
            msg.sender,
            block.timestamp,
            amount
        );
    }
    
    /**
     * @dev Distributes staking rewards via airdrop after the staking period.
     * Processes rewards for a batch of users per call to prevent gas issues.
     * @param batchSize The number of users to process in one transaction.
     */
    function airdropRewards(uint256 batchSize) external onlyAdmin {
        // require(batchSize > 0, "Invalid Batchsize");
        // require(
        //     stakingStartTime != 0 && block.timestamp >= stakingEndTime,
        //     "Airdrop can only be executed after staking period"
        // );
        // require(
        //     stakerList.length > 0,
        //     "No stakers available for airdrop"
        //     );
        // require(
        //     lastAirdropIndex < stakerList.length,
        //     "All users have received airdrop"
        // );
        require(totalRewardFunds >0, "No Funds Available");
        uint256 endIndex = min(lastAirdropIndex + batchSize, stakerList.length); // Process max 50 users per call
        for (uint256 i = lastAirdropIndex; i < endIndex; i++) {
            address user = stakerList[i];
            if (!hasReceivedAirdrop[user] && stakers[user].stakedAmount > 0) {
                uint256 reward = getAdjustedReward(user);
                if (reward > 0) {
                    require(rewardToken.balanceOf(address(this)) >= reward, "Insufficient Reward funds");
                    hasReceivedAirdrop[user] = true; // Mark user as rewarded
                    totalRewardFunds -= reward;
                    rewardToken.transfer(user, reward);
                    eventContract.rewardsAirdrop(
                        address(this),
                        msg.sender,
                        user,
                        reward,
                        block.timestamp
                    );
                }
            }
        }
        lastAirdropIndex = endIndex; // Update the index for the next batch
        if (lastAirdropIndex == stakerList.length) {
            rewardsDistributed = true;
        }
    }
    /**
     * @dev Withdraws excess rewards after distribution is complete.
     * Only callable by the admin
     * @param to The recipient address for the excess rewards.
     */
    function withdrawExcessRewards(address to) external onlyAdmin {
        require(to != address(0), "Invalid recipient address");
        require(totalRewardFunds > 0, "No excess rewards");
        rewardToken.transfer(to, totalRewardFunds);
        eventContract.withdrawExcessRewards(
            address(this),
            msg.sender,
            to,
            totalRewardFunds,
            block.timestamp
        );
        totalRewardFunds = 0;
    }
    
    /**
     * @dev Burns all staked tokens after the staking period ends.
     * Can only be called by the admin.
     */
    function burnStakedTokens() external onlyAdmin {
        require(totalStaked >0, "No Stake Found");
        require(rewardsDistributed, "Rewards not Airdropped yet");
        require(
            block.timestamp >= stakingEndTime,
            "Staking period not yet over"
        );
        uint256 amountToBurn = totalStaked;
        totalStaked = 0;
        stakingToken.burn(amountToBurn);
        eventContract.burnStakedTokens(
            address(this),
            msg.sender,
            block.timestamp,
            amountToBurn
        );
    }
    /**
     * @dev Updates the address of the event contract.
     * Only callable by the admin.
     * @param _eventContract The new event contract address.
     */
    function updateEventContract(address _eventContract) external onlyAdmin {
        require(eventContract != IEventContract(_eventContract), "Already set");
        address prevEventContract = address(eventContract);
        eventContract = IEventContract(_eventContract);
        emit EventContractUpdated(prevEventContract, address(eventContract));
    }
    /**
     * @dev Calculates the reward per token.
     * @return The reward per token value.
     */
    function rewardPerToken() public view returns (uint256) {
        if (totalStaked == 0) {
            return rewardPerTokenStored;
        }
        console.log("reward per token upper value: ", 
            ((min(block.timestamp, stakingEndTime) - lastUpdateTime) *
                rewardRate *
                1e18));
        return
            rewardPerTokenStored +
            ((min(block.timestamp, stakingEndTime) - lastUpdateTime) *
                rewardRate *
                1e18) /
            totalStaked;
    }
    /**
     * @dev Calculates the earned rewards for an account.
     * @param account The address of the staker.
     * @return The earned rewards.
     */
    function earned(address account) internal view returns (uint256) {
        if (hasReceivedAirdrop[account]) {
            return 0; // If reward is already claimed, return 0
        }
        console.log("rewardPerToken in earned: ",rewardPerToken());
        console.log("rewardPerTokenPaid in earned: ",stakers[account].rewardPerTokenPaid);
        return
            ((stakers[account].stakedAmount *
                (rewardPerToken() - stakers[account].rewardPerTokenPaid)) /
                1e18) + stakers[account].rewards;
    }
    function getAdjustedReward(address account) public view returns (uint256) {
        if (rewardTokenDecimals < 18) {
            return earned(account) / (10 ** (18 - rewardTokenDecimals));
        }
        return earned(account);
    }
    /**
     * @dev Returns the minimum of two given numbers.
     * @param a First number.
     * @param b Second number.
     * @return The smaller of the two numbers.
     */
    function min(uint256 a, uint256 b) internal pure returns (uint256) {
        return a < b ? a : b;
    }
    /**
     * @dev Returns the total number of stakers.
     * @return The total count of unique stakers.
     */
    function getStakerCount() external view returns (uint256) {
        return stakerList.length;
    }
    /**
     * @dev Returns the list of total number of stakers.
     * @return The array of stakers addresses
     */
    function getStakerList() external view returns (address[] memory) {
        return stakerList;
    }
    /**
     * @dev Returns the reward details of a user, including reward amount, timestamps, and staking percentage.
     * @param account The address of the user.
     * @return userStake The total staked amount of user.
     * @return reward The total earned reward of the user.
     * @return timestamp The current block timestamp.
     * @return timeDifference The time difference from the last update or staking end.
     * @return rewardPerSecond The current reward rate per second.
     * @return stakingPercentage The percentage of the total staked amount that belongs to the user.
     */
    function getUserRewardDetails(
        address account
    )
        external
        view
        returns (
            uint256 userStake,
            uint256 reward,
            uint256 timestamp,
            uint256 timeDifference,
            uint256 rewardPerSecond,
            uint256 stakingPercentage
        )
    {
        userStake = totalStaked > 0 ? stakers[account].stakedAmount : 0;
        reward = getAdjustedReward(account);
        timestamp = block.timestamp;
        timeDifference = block.timestamp > stakingEndTime
            ? stakingEndTime - lastUpdateTime
            : block.timestamp - lastUpdateTime;
        rewardPerSecond = rewardRate;
        stakingPercentage = totalStaked > 0
            ? (stakers[account].stakedAmount * 1e18) / totalStaked
            : 0;
    }
}

