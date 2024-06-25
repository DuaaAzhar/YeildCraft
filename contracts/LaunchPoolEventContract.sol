// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/access/Ownable.sol";

contract LaunchPoolEventContract is Ownable {
    mapping(address => bool) private whitelistedPool;
    // Event to log when a new currency is added
    event CurrencyAdded(
        address indexed byContract,
        address indexed currency,
        uint256 stakeStartTime,
        uint256 stakeEndTime
    );
    event CurrencyUpdated(
        address indexed byContract,
        address indexed currency,
        uint256 stakeStartTime,
        uint256 stakeEndTime
    );

    // Event to log when a user stakes
    event Staked(
        address indexed byContract,
        address indexed user,
        address indexed currency,
        uint256 amount,
        uint256 stakeTime
    );

    // Event to log when a user unstakes
    event Unstaked(
        address indexed byContract,
        address indexed user,
        address indexed currency,
        uint256 amount,
        uint256 unstakeTime
    );
    event DepositLiquidity(
        address indexed byContract,
        address indexed admin,
        address indexed currency,
        uint256 amount,
        uint256 depositTime
    );
    event WithdrawLiquidity(
        address indexed byContract,
        address indexed admin,
        address indexed currency,
        uint256 amount,
        uint256 witdrawTime
    );

    // Event to log when a user unstakes
    event AdminStaked(
        address indexed byContract,
        address admin,
        address indexed user,
        address indexed currency,
        uint256 amount,
        uint256 stakeTime
    );

    // Event to log when currency state is changed
    event CurrencyStateChanged(
        address indexed byContract,
        address indexed currency,
        bool indexed isActive
    );

    // Event to log when a user unstakes Native
    event NativeUnstaked(
        address indexed byContract,
        address indexed user,
        uint256 amount,
        bool isPreStake,
        uint256 unstakeTime
    );

    // Event to log when a penalty is applied
    event PenaltyApplied(
        address indexed byContract,
        address indexed user,
        address indexed currency,
        uint256 penaltyAmount
    );
    // Event to log penalty price set
    event SetPenalty(
        address indexed byContract,
        address indexed user,
        uint256 penaltyPercent
    );

    // Events to log when a currency is toggled
    event CurrencyStatusToggled(
        address indexed byContract,
        address indexed currency,
        bool isActive
    );
    event CurrencyPenaltyToggled(
        address indexed byContract,
        address indexed currency,
        bool isActive
    );

    // Event to log when an admin is added
    event AdminAdded(
        address indexed byContract,
        address indexed admin,
        address indexed updatedBy
    );

    // Event to log when an admin is removed
    event AdminRemoved(
        address indexed byContract,
        address indexed admin,
        address indexed updatedBy
    );
    event PenaltiesWithdrawn(
        address indexed byContract,
        address indexed admin,
        address indexed currency,
        uint256 amount
    );
    event EventContractUpdated(
        address indexed byContract,
        address indexed newEventContract
    );

    // Event to log when a pool contract is whitelisted
    event PoolWhitelisted(address indexed pool);

    // Event to log when a pool contract is removed from the whitelist
    event PoolWhitelistRemoved(address indexed pool);

    modifier onlyWhitelisted() {
        require(
            whitelistedPool[msg.sender] == true,
            "Events: Caller not whitelisted!"
        );
        _;
    }

    function whitelistPoolContract(address _address) public onlyOwner {
        require(
            whitelistedPool[_address] == false,
            "Events: Pool already whitelisted!"
        );
        whitelistedPool[_address] = true;
        emit PoolWhitelisted(_address);
    }

    function removeWhitelistPoolContrac(address _address) public onlyOwner {
        require(whitelistedPool[_address] == true, "Pool does not Exists!");
        whitelistedPool[_address] = false;
        emit PoolWhitelistRemoved(_address);
    }

    // Function to emit the CurrencyAdded event
    function addCurrency(
        address currency,
        uint256 stakeStartTime,
        uint256 stakeEndTime
    ) external onlyWhitelisted {
        emit CurrencyAdded(msg.sender, currency, stakeStartTime, stakeEndTime);
    }
    // Function to emit the CurrencyAdded event
    function updateCurrency(
        address currency,
        uint256 stakeStartTime,
        uint256 stakeEndTime
    ) external onlyWhitelisted {
        emit CurrencyUpdated(msg.sender, currency, stakeStartTime, stakeEndTime);
    }

    function depositLiquidity(
        address admin,
        address currency,
        uint256 amount,
        uint256 depostTime
    ) external onlyWhitelisted {
        emit DepositLiquidity(msg.sender, admin, currency, amount, depostTime);
    }
    function withdrawLiquidity(
        address admin,
        address currency,
        uint256 amount,
        uint256 withdrawTime
    ) external onlyWhitelisted {
        emit WithdrawLiquidity(msg.sender, admin, currency, amount, withdrawTime);
    }
    // Function to emit the Staked event
    function stake(
        address user,
        address currency,
        uint256 amount,
        uint256 stakeTime
    ) external onlyWhitelisted {
        emit Staked(msg.sender, user, currency, amount, stakeTime);
    }
    // Function to emit the Staked event
    function adminStake(
        address admin,
        address user,
        address currency,
        uint256 amount,
        uint256 stakeTime
    ) external onlyWhitelisted {
        emit AdminStaked(msg.sender,admin, user, currency, amount, stakeTime);
    }

    // Function to emit the Unstaked event
    function unstake(
        address user,
        address currency,
        uint256 amount,
        uint256 unstakeTime
    ) external onlyWhitelisted {
        emit Unstaked(msg.sender, user, currency, amount,unstakeTime);
    }

    // Function to emit the CurrencyStateChanged event
    function changeCurrencyState(
        address currency,
        bool isActive
    ) external onlyWhitelisted {
        emit CurrencyStateChanged(msg.sender, currency, isActive);
    }

    // Function to emit the NativeUnstaked event
    function unstakeNative(
        address user,
        uint256 amount,
        bool isPreStake,
        uint256 unstakeTime
    ) external onlyWhitelisted {
        emit NativeUnstaked(msg.sender, user, amount, isPreStake, unstakeTime);
    }

    // Function to emit the PenaltyApplied event
    function applyPenalty(
        address user,
        address currency,
        uint256 penaltyAmount
    ) external onlyWhitelisted {
        emit PenaltyApplied(msg.sender, user, currency, penaltyAmount);
    }
    function setPenaltyPercent(
        address user,
        uint256 penaltyPercent
    ) external onlyWhitelisted {
        emit SetPenalty(msg.sender, user, penaltyPercent);
    }

    // Function to emit the CurrencyStatusToggled event
    function toggleCurrencyStatus(
        address currency,
        bool isActive
    ) external onlyWhitelisted {
        emit CurrencyStatusToggled(msg.sender, currency, isActive);
    }

    function toggleCurrencyPenalty(
        address currency,
        bool isActive
    ) external onlyWhitelisted {
        emit CurrencyPenaltyToggled(msg.sender, currency, isActive);
    }

    function eventContractUpdated(address eventContract) external onlyWhitelisted{
        emit EventContractUpdated(msg.sender, eventContract);
    }

    // Function to emit the AdminAdded event
    function addAdmin(
        address admin,
        address updatedBy
    ) external onlyWhitelisted {
        emit AdminAdded(msg.sender, admin, updatedBy);
    }

    // Function to emit the AdminRemoved event
    function removeAdmin(
        address admin,
        address updatedBy
    ) external onlyWhitelisted {
        emit AdminRemoved(msg.sender, admin, updatedBy);
    }
    function withdrawPenalties(address admin, address currency, uint256 amount) external onlyWhitelisted() {
        emit PenaltiesWithdrawn(msg.sender, admin, currency, amount);
    }
}
