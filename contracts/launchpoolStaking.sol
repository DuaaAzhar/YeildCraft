// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";
import "./DLP.sol";
import "./IEventContract.sol";

abstract contract IERC20Extented is IERC20 {
    function decimals() public view virtual returns (uint8);
}

contract LaunchpoolStaking is AccessControl {
    using SafeERC20 for IERC20Extented;

    DLP public immutable stakingToken;
    IERC20Extented public immutable rewardToken;
    IEventContract private eventContract; // Contract for handling events related to staking.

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
        uint256 _stakeDuration,
        IEventContract _eventContract
    ) {
        require(
            _stakingStartTime >= block.timestamp,
            "Start time must be in future"
        );

        stakingToken = DLP(_stakingToken);
        rewardToken = IERC20Extented(_rewardToken);
        eventContract = _eventContract;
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
        // Ensure lastUpdateTime is never beyond stakingEndTime
        lastUpdateTime = block.timestamp > stakingEndTime
            ? stakingEndTime
            : block.timestamp;
        if (account != address(0)) {
            stakers[account].rewards = earned(account);
            stakers[account].rewardPerTokenPaid = rewardPerTokenStored;
        }
        _;
    }

    modifier onlyAdmin() {
        require(
            hasRole(ADMIN_ROLE, msg.sender),
            "Only admin can perform this action"
        );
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

        uint256 applicableTime = block.timestamp > stakingEndTime
            ? stakingEndTime
            : block.timestamp;
        uint256 lastApplicableTime = lastUpdateTime > stakingEndTime
            ? stakingEndTime
            : lastUpdateTime;

        return
            rewardPerTokenStored +
            (((applicableTime - lastApplicableTime) *
                rewardRate *
                1e18) / totalStaked);
    }

    function earned(address account) public view returns (uint256) {
        uint256 rewardInStakingDecimals = ((stakers[account].stakedAmount *
            (rewardPerToken() - stakers[account].rewardPerTokenPaid)) /
            1e18);

        return rewardInStakingDecimals;
    }

    function stake(
        uint256 amount
    ) external stakingOpen updateReward(msg.sender) {
        require(amount > 0, "Cannot stake 0");

        if (stakers[msg.sender].stakedAmount == 0) {
            stakerAddresses.push(msg.sender);
        }

        stakingToken.transferFrom(msg.sender, address(this), amount);
        stakers[msg.sender].stakedAmount += amount;
        totalStaked += amount;

        eventContract.stake(address(this) ,msg.sender, block.timestamp, amount);
    }

    function getUserRewardDetails(address account) external view returns (
        uint256 reward,
        uint256 timestamp,
        uint256 timeDifference,
        uint256 rewardPerSecond,
        uint256 stakingPercentage
    ) {
        reward = getAdjustedReward(account);
        timestamp = block.timestamp;
        timeDifference = block.timestamp - lastUpdateTime;
        rewardPerSecond = rewardRate;
        stakingPercentage = totalStaked > 0 ? (stakers[account].stakedAmount * 1e18) / totalStaked : 0;
    }

    function fundRewards(uint256 amount) external onlyAdmin {
        require(
            totalRewardFunded + amount <= rewardPool,
            "Cannot fund beyond rewardPool"
        );

        rewardToken.safeTransferFrom(
            msg.sender,
            address(this),
            amount * rewardTokenDecimals
        );
        totalRewardFunded += amount;

        eventContract.fundRewards(address(this), msg.sender, block.timestamp, amount);
    }

    function withdrawExcessRewards(
        address to
    ) external onlyAdmin {
        require(to != address(0), "Invalid recipient address");
        require(rewardToken.balanceOf(address(this))>0 ,"No excess rewards");
        require(rewardsDistributed, "Rewards not distributed yet");

        rewardToken.safeTransfer(to, rewardToken.balanceOf(address(this)));
        eventContract.withdrawExcessRewards(
            address(this), 
            msg.sender,
            to,
            rewardToken.balanceOf(address(this)),
            block.timestamp
        );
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
                    uint256 adjustedReward = getAdjustedReward(stakerAddress);
                    rewardToken.safeTransfer(stakerAddress, adjustedReward);
                    stakers[stakerAddress].rewards = 0;
                    airdropped[stakerAddress] = true;
                    eventContract.rewardsAirdrop(address(this), msg.sender, stakerAddress, adjustedReward, block.timestamp);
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
        require(
            block.timestamp >= stakingEndTime,
            "Staking period not yet over"
        );

        uint256 amountToBurn = totalStaked;
        totalStaked = 0;
        stakingToken.burn(amountToBurn);

        eventContract.endPoolAndBurn(address(this), msg.sender, block.timestamp, amountToBurn);
    }

    function getStakers() external view returns (address[] memory) {
        return stakerAddresses;
    }

    function hasAirdropped(address account) external view returns (bool) {
        return airdropped[account];
    }

    function getAdjustedReward(
        address account
    ) public view returns (uint256) {
        uint256 reward = earned(account);
        return (reward / 1e18) * rewardTokenDecimals ;
    }
}
