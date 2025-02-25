// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";
import "./DLP.sol";

interface IEventContract {
    event Staked(address indexed user, uint256 stakeTime, uint256 amount);
    event RewardsAirdropped(address indexed Admin,address indexed user, uint256 amount, uint256 timestamp);
    event PoolEndedAndBurned(address indexed Admin, uint256 indexed timestamp, uint256 burnedAmount);
    event RewardsFunded(address indexed Admin, uint256 timestamp, uint256 amount);
    event ExcessRewardsWithdrawn(address indexed Admin, address indexed to, uint256 amount, uint256 timestamp);
}

abstract contract IERC20Extented is IERC20 {
    function decimals() public view virtual returns (uint8);
}

contract LaunchpoolStaking is AccessControl, IEventContract {
    using SafeERC20 for IERC20Extented;

    DLP public immutable stakingToken;
    IERC20Extented public immutable rewardToken;

    uint256 public immutable rewardPool;
    uint256 public immutable rewardRate;
    uint256 public immutable rewardTokenDecimals;
    uint256 public immutable stakingStartTime;
    uint256 public immutable stakingEndTime;
    uint256 public immutable stakingDuration;

    uint256 public totalRewardFunded; // Tracks funded rewards
    bool public rewardsDistributed;
    
    address[] private stakerAddresses;
    uint256 public totalStaked;
    uint256 public lastUpdateTime;
    uint256 public rewardPerTokenStored;

    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");

    struct Staker {
        uint256 stakedAmount;
        uint256 rewardPerTokenPaid;
        uint256 rewards;
    }

    mapping(address => Staker) public stakers;
    mapping(address => bool) public airdropped;
    uint256 public lastAirdroppedIndex = 0;

    constructor(
        address _stakingToken,
        address _rewardToken,
        uint256 _rewardPool,
        uint256 _stakingStartTime,
        uint256 _stakeDuration
    ) {
        require(_stakingStartTime >= block.timestamp, "Start time must be in future");

        stakingToken = DLP(_stakingToken);
        rewardToken = IERC20Extented(_rewardToken);
        rewardPool = _rewardPool;
        stakingDuration = _stakeDuration;
        stakingStartTime = _stakingStartTime;
        stakingEndTime = stakingStartTime + stakingDuration;
        rewardTokenDecimals = 10 ** rewardToken.decimals();
        rewardRate = (rewardPool * 1e18) / stakingDuration;
        lastUpdateTime = stakingStartTime;

        _grantRole(ADMIN_ROLE, msg.sender);
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
    }

    modifier updateReward(address account) {
        rewardPerTokenStored = rewardPerToken();
        lastUpdateTime = block.timestamp;
        if (account != address(0)) {
            stakers[account].rewards = earned(account);
            stakers[account].rewardPerTokenPaid = rewardPerTokenStored;
        }
        _;
    }

    modifier onlyAdmin() {
        require(hasRole(ADMIN_ROLE, msg.sender), "Only admin can perform this action");
        _;
    }

    modifier stakingOpen() {
        require(block.timestamp >= stakingStartTime, "Staking not started yet");
        require(block.timestamp < stakingEndTime, "Staking period ended");
        _;
    }

    function rewardPerToken() public view returns (uint256) {
        if (totalStaked == 0) {
            return rewardPerTokenStored;
        }
        return
            rewardPerTokenStored +
            (((block.timestamp - lastUpdateTime) * rewardRate) / totalStaked);
    }

    function earned(address account) public view returns (uint256) {
        return
            ((stakers[account].stakedAmount * (rewardPerToken() - stakers[account].rewardPerTokenPaid)) / 1e18) +
            stakers[account].rewards;
    }

    function stake(uint256 amount) external stakingOpen updateReward(msg.sender) {
        require(amount > 0, "Cannot stake 0");

        if (stakers[msg.sender].stakedAmount == 0) {
            stakerAddresses.push(msg.sender);
        }

        stakingToken.transferFrom(msg.sender, address(this), amount);
        stakers[msg.sender].stakedAmount += amount;
        totalStaked += amount;

        emit Staked(msg.sender, block.timestamp, amount);
    }

    function fundRewards(uint256 amount) external onlyAdmin {
        require(totalRewardFunded + amount <= rewardPool, "Cannot fund beyond rewardPool");

        rewardToken.safeTransferFrom(msg.sender, address(this), amount * rewardTokenDecimals);
        totalRewardFunded += amount;

        emit RewardsFunded(msg.sender, block.timestamp, amount);
    }

    function withdrawExcessRewards(address to, uint256 amount) external onlyAdmin {
        require(to != address(0), "Invalid recipient address");
        require(amount > 0, "Amount must be greater than zero");

        uint256 excessAmount = rewardToken.balanceOf(address(this)) - (rewardPool - totalRewardFunded);
        require(amount <= excessAmount, "Cannot withdraw more than excess");

        rewardToken.safeTransfer(to, amount);
        emit ExcessRewardsWithdrawn(msg.sender,to, amount, block.timestamp);
    }

    function airdropRewards(uint256 batchSize) external onlyAdmin {
        require(block.timestamp >= stakingEndTime, "Staking period not yet over");
        require(!rewardsDistributed, "Rewards already distributed");

        uint256 count = 0;
        uint256 i = lastAirdroppedIndex;

        while (i < stakerAddresses.length && count < batchSize) {
            address stakerAddress = stakerAddresses[i];

            if (!airdropped[stakerAddress]) {
                uint256 reward = earned(stakerAddress);

                if (reward > 0) {
                    uint256 adjustedReward = reward * rewardTokenDecimals;
                    rewardToken.safeTransfer(stakerAddress, adjustedReward);
                    stakers[stakerAddress].rewards = 0;
                    airdropped[stakerAddress] = true;
                    emit RewardsAirdropped(msg.sender, stakerAddress, adjustedReward, block.timestamp);
                }
                count++;
            }
            i++;
        }

        lastAirdroppedIndex = i;

        if (i == stakerAddresses.length) {
            rewardsDistributed = true;
        }

       
    }

    function burnStakedTokens() external onlyAdmin {
        require(rewardsDistributed, "Rewards not Airdropped yet");
        require(block.timestamp >= stakingEndTime, "Staking period not yet over");

        uint256 amountToBurn = totalStaked;
        totalStaked = 0;
        stakingToken.burn(amountToBurn);

        emit PoolEndedAndBurned(msg.sender, block.timestamp, amountToBurn);
    }

    function getStakers() external view returns (address[] memory) {
        return stakerAddresses;
    }

    function hasAirdropped(address account) external view returns (bool) {
        return airdropped[account];
    }

    function getAdjustedReward(address account) external view returns (uint256) {
        uint256 reward = earned(account);
        return (reward * rewardTokenDecimals);
    }
}
