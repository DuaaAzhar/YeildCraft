// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/utils/cryptography/EIP712.sol";
import "./IEventContract.sol";

contract LaunchPool is AccessControl, ReentrancyGuard, EIP712 {
    IEventContract private eventContract;

    // Define role constants
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant DEPOSIT_ROLE = keccak256("DEPOSIT_ROLE");
    bytes32 public constant WITHDRAW_ROLE = keccak256("WITHDRAW_ROLE");

    //depositer and withdarwer role + modifier
    bytes32 public constant ACTION_STAKE_NATIVE = keccak256("STAKE_NATIVE");
    bytes32 public constant ACTION_UNSTAKE_NATIVE = keccak256("UNSTAKE_NATIVE");
    bytes32 public constant ACTION_STAKE_ERC20 = keccak256("STAKE_ERC20");
    bytes32 public constant ACTION_UNSTAKE_ERC20 = keccak256("UNSTAKE_ERC20");
    using ECDSA for bytes32;
    // Struct to represent each currency
    struct Currency {
        uint256 stakeStartTime;
        uint256 stakeEndTime;
        uint256 totalStake;
        bool isActive;
        bool penaltyActive;
    }

    // Struct to represent user stakes
    struct Stake {
        uint256 amount;
        uint256 lastStakeTime;
    }

    uint256 public penaltyPercent = 25;

    // Mapping to store supported currencies
    mapping(address => Currency) private currencies;

    // Mapping to store user stakes
    mapping(address => mapping(address => Stake)) private stakes;

    mapping(bytes => bool) private usedSignature;
    mapping(address => bool) private isAdmin;
    mapping(address => uint256) public penaltyBalances;

    // Modifier to restrict access to the admin
    modifier onlyAdmin() {
        require(
            hasRole(ADMIN_ROLE, msg.sender),
            "Only admin can perform this action"
        );
        _;
    }

    // Modifier to check DEPOSIT_ROLE
    modifier onlyDepositor() {
        require(
            hasRole(DEPOSIT_ROLE, msg.sender),
            "Caller does not have DEPOSIT_ROLE"
        );
        _;
    }

    // Modifier to check WITHDRAW_ROLE
    modifier onlyWithdrawer() {
        require(
            hasRole(WITHDRAW_ROLE, msg.sender),
            "Caller does not have WITHDRAW_ROLE"
        );
        _;
    }

    constructor(address _eventContract) EIP712("LaunchPool", "1") {
        eventContract = IEventContract(_eventContract);
        _setupRole(ADMIN_ROLE, msg.sender);
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
    }

    function addCurrency(
        address _currency,
        uint256 _stakeStartTime,
        uint256 _stakeEndTime
    ) external onlyAdmin {
        // Check if the currency already exists
        require(
            currencies[_currency].stakeStartTime == 0,
            "Currency already exists"
        );

        // Check that the stake start and end times are non-zero
        require(_stakeStartTime != 0, "Stake start time cannot be zero");
        require(_stakeEndTime != 0, "Stake end time cannot be zero");

        // Check that the stake start time is before the end time
        require(
            _stakeStartTime < _stakeEndTime,
            "Stake start time must be before end time"
        );

        // Check that the stake start time is in the future
        require(
            _stakeStartTime >= block.timestamp,
            "Stake start time must be in the future"
        );

        currencies[_currency] = Currency(
            _stakeStartTime,
            _stakeEndTime,
            0,
            true,
            false
        );
        eventContract.addCurrency(_currency, _stakeStartTime, _stakeEndTime);
    }

    function updateCurrencyOld(
        address _currency,
        uint256 _stakeStartTime,
        uint256 _stakeEndTime
    ) external onlyAdmin {
        // Check if the currency exists
        require(
            currencies[_currency].stakeStartTime != 0,
            "Currency does not exist"
        );

        // Check that the stake start and end times are non-zero
        require(_stakeStartTime != 0, "Stake start time cannot be zero");
        require(_stakeEndTime != 0, "Stake end time cannot be zero");

        // Check that the stake start time is before the end time
        require(
            _stakeStartTime < _stakeEndTime,
            "Stake start time must be before end time"
        );

        // Check that the stake start time is in the future
        require(
            _stakeStartTime >= block.timestamp,
            "Stake start time must be in the future"
        );

        currencies[_currency].stakeStartTime = _stakeStartTime;
        currencies[_currency].stakeEndTime = _stakeEndTime;

        eventContract.updateCurrency(_currency, _stakeStartTime, _stakeEndTime);
    }
    function updateCurrency(
        address _currency,
        uint256 _stakeStartTime,
        uint256 _stakeEndTime
    ) external onlyAdmin {
        // Check if the currency exists
        require(
            currencies[_currency].stakeStartTime != 0,
            "Currency does not exist"
        );

        // Retrieve the current stake start and end times
        uint256 currentStakeStartTime = currencies[_currency].stakeStartTime;
        uint256 currentStakeEndTime = currencies[_currency].stakeEndTime;

        // Check if the stake end time is non-zero
        require(_stakeEndTime != 0, "Stake end time cannot be zero");

        if (block.timestamp < currentStakeStartTime) {
            // If stake has not started, both times can be updated

            // Check that the stake start time is non-zero
            require(_stakeStartTime != 0, "Stake start time cannot be zero");

            // Check that the stake start time is before the end time
            require(
                _stakeStartTime < _stakeEndTime,
                "Stake start time must be before end time"
            );

            // Check that the stake start time is in the future
            require(
                _stakeStartTime >= block.timestamp,
                "Stake start time must be in the future"
            );

            currencies[_currency].stakeStartTime = _stakeStartTime;
            currencies[_currency].stakeEndTime = _stakeEndTime;
        } else if (block.timestamp < currentStakeEndTime) {
            // If stake has started but not ended, only end time can be updated

            // Check that the new end time is after the current end time
            require(
                _stakeEndTime > currentStakeEndTime,
                "New stake end time must be after current end time"
            );

            currencies[_currency].stakeEndTime = _stakeEndTime;
        } else {
            // If both times have passed, nothing can be changed
            revert("Cannot update times after stake has ended");
        }

        eventContract.updateCurrency(_currency, _stakeStartTime, _stakeEndTime);
    }

    // Function to stake ERC20 tokens
    function stakeERC20(
        address _currency,
        uint256 _amount,
        uint256 _salt,
        bytes memory _sig
    ) external {
        require(
            currencies[_currency].isActive,
            "LaunchPool: Currency not active"
        );
        require(!usedSignature[_sig], "LaunchPool: Signature already used");
        require(
            currencies[_currency].stakeStartTime <= block.timestamp &&
                currencies[_currency].stakeEndTime > block.timestamp,
            "LaunchPool: Staking period invalid"
        );
        require(_amount > 0, "LaunchPool: Amount must be greater than zero");
        require(
            currencies[_currency].stakeStartTime != 0,
            "LaunchPool: Currency not supported"
        );
        bytes32 msgHash = getStandardMessageHash(
            _currency,
            _amount,
            _salt,
            msg.sender,
            ACTION_STAKE_ERC20
        );

        require(
            isAdmin[ECDSA.recover(msgHash, _sig)],
            "LaunchPool: Exchange: Invalid Signer"
        );

        usedSignature[_sig] = true;

        // Transfer tokens from user to contract
        IERC20 token = IERC20(_currency);
        bool success = token.transferFrom(msg.sender, address(this), _amount);
        require(success, "LaunchPool: Transfer failed");
        Stake storage userStake = stakes[msg.sender][_currency];

        // Update the stake amount and last stake time
        userStake.amount += _amount;
        userStake.lastStakeTime = block.timestamp;

        // Update totalStake for the currency
        currencies[_currency].totalStake += _amount;

        eventContract.stake(msg.sender, _currency, _amount, block.timestamp);
    }

    // Function to stake native
    function stakeNative(
        uint256 _salt,
        bytes memory _sig
    ) external payable nonReentrant {
        require(
            currencies[address(0)].isActive,
            "LaunchPool: Currency not active"
        );
        require(!usedSignature[_sig], "LaunchPool: Signature already used");
        require(
            currencies[address(0)].stakeStartTime <= block.timestamp &&
                currencies[address(0)].stakeEndTime > block.timestamp,
            "LaunchPool: Staking period invalid"
        );
        require(msg.value > 0, "LaunchPool: Amount must be greater than zero");

        bytes32 msgHash = getStandardMessageHash(
            address(0),
            msg.value,
            _salt,
            msg.sender,
            ACTION_STAKE_NATIVE
        );

        require(
            isAdmin[ECDSA.recover(msgHash, _sig)],
            "LaunchPool: Invalid Signer"
        );

        usedSignature[_sig] = true;
        // Retrieve existing stake
        Stake storage userStake = stakes[msg.sender][address(0)];

        // Update the stake amount and last stake time
        userStake.amount += msg.value;
        userStake.lastStakeTime = block.timestamp;

        // Update totalStake for the native currency
        currencies[address(0)].totalStake += msg.value;
        eventContract.stake(msg.sender, address(0), msg.value, block.timestamp);
    }

    // msg.value = amount

    function adminStake(
        address[] memory _users,
        uint256[] memory _amount,
        uint256[] memory _salt,
        bytes[] memory _sig
    ) external payable onlyAdmin nonReentrant {
        require(
            _users.length == _amount.length &&
                _amount.length == _salt.length &&
                _salt.length == _sig.length,
            "LaunchPool: Arrays length not matched"
        );

        require(
            currencies[address(0)].stakeEndTime > block.timestamp,
            "LaunchPool: Staking period invalid"
        );

        require(
            currencies[address(0)].isActive,
            "LaunchPool: Currency is not active"
        );
        uint256 totalAmount = 0;
        for (uint256 index = 0; index < _sig.length; index++) {
            require(
                !usedSignature[_sig[index]],
                "LaunchPool: Signature already used"
            );
            totalAmount = totalAmount + _amount[index];
        }

        require(msg.value == totalAmount, "LaunchPool: Invalid amount");

        for (uint index = 0; index < _sig.length; index++) {
            bytes32 msgHash = getStandardMessageHash(
                address(0),
                _amount[index],
                _salt[index],
                _users[index],
                ACTION_STAKE_NATIVE
            );

            require(
                isAdmin[ECDSA.recover(msgHash, _sig[index])],
                "LaunchPool: Invalid Signer"
            );

            usedSignature[_sig[index]] = true;
            Stake storage userStake = stakes[_users[index]][address(0)];
            // Update the stake amount and last stake time
            userStake.amount += _amount[index];
            if (block.timestamp > currencies[address(0)].stakeStartTime) {
                userStake.lastStakeTime = block.timestamp;
            } else {
                userStake.lastStakeTime = currencies[address(0)].stakeStartTime;
            }

            // Update totalStake for the native currency
            currencies[address(0)].totalStake += _amount[index];

            eventContract.adminStake(
                msg.sender,
                _users[index],
                address(0),
                _amount[index],
                userStake.lastStakeTime
            );
        }
    }
    // partial staking panelty on amount its deducting
    function unstakeERC20(
        address _currency,
        uint256 _amount,
        uint256 _salt,
        bytes memory _sig
    ) external {
        require(!usedSignature[_sig], "LaunchPool: Signature already used");
        require(
            stakes[msg.sender][_currency].amount >= _amount && _amount > 0,
            "LaunchPool: Insufficient staked tokens or invalid amount"
        );

        bytes32 msgHash = getStandardMessageHash(
            _currency,
            _amount,
            _salt,
            msg.sender,
            ACTION_UNSTAKE_ERC20
        );

        require(
            isAdmin[ECDSA.recover(msgHash, _sig)],
            "LaunchPool: Invalid Signer"
        );
        usedSignature[_sig] = true;

        uint256 penaltyAmount = 0;
        if (
            currencies[_currency].penaltyActive &&
            block.timestamp < currencies[_currency].stakeEndTime
        ) {
            // Calculate penalty only if penalty is active and unstake is before lock time
            penaltyAmount = (_amount * penaltyPercent) / 1000; // Calculate penalty based on percentage
            penaltyBalances[_currency] += penaltyAmount;
        }

        uint256 unstakeAmount = _amount - penaltyAmount;
        stakes[msg.sender][_currency].amount -= _amount;
        if (stakes[msg.sender][_currency].amount == 0) {
            delete stakes[msg.sender][_currency];
        }

        // Update totalStake for the currency
        currencies[_currency].totalStake -= _amount;

        // Transfer unstaked tokens back to the user
        require(
            IERC20(_currency).transfer(msg.sender, unstakeAmount),
            "LaunchPool: Token transfer failed"
        );

        eventContract.unstake(
            msg.sender,
            _currency,
            unstakeAmount,
            block.timestamp
        );
        if (penaltyAmount > 0) {
            // Penalty will be withdrawn by admin manually
            eventContract.applyPenalty(msg.sender, _currency, penaltyAmount);
        }
    }

    // Function to unstake Native with penalty
    function unstakeNative(
        uint256 _amount,
        bool _isPreStake,
        uint256 _salt,
        bytes memory _sig
    ) external nonReentrant {
        require(!usedSignature[_sig], "LaunchPool: Signature already used");
        require(
            stakes[msg.sender][address(0)].amount >= _amount && _amount > 0,
            "Insufficient staked amount or invalid amount"
        );

        bytes32 msgHash = getStandardMessageHash(
            address(0),
            _amount,
            _salt,
            msg.sender,
            ACTION_UNSTAKE_NATIVE
        );

        require(
            isAdmin[ECDSA.recover(msgHash, _sig)],
            "Exchange: Invalid Signer"
        );

        usedSignature[_sig] = true;

        uint256 penaltyAmount = 0;
        if (
            currencies[address(0)].penaltyActive &&
            block.timestamp < currencies[address(0)].stakeEndTime
        ) {
            // Calculate penalty only if penalty is active and unstake is before lock time
            penaltyAmount = (_amount * penaltyPercent) / 1000; // Calculate penalty based on percentage
            penaltyBalances[address(0)] += penaltyAmount;
        }

        uint256 unstakeAmount = _amount - penaltyAmount;
        stakes[msg.sender][address(0)].amount -= _amount;
        if (stakes[msg.sender][address(0)].amount == 0) {
            delete stakes[msg.sender][address(0)];
        }

        // Transfer native back to user
        payable(msg.sender).transfer(unstakeAmount);

        // Update totalStake for the currency
        currencies[address(0)].totalStake -= _amount;

        eventContract.unstakeNative(
            msg.sender,
            unstakeAmount,
            _isPreStake,
            block.timestamp
        );
        if (penaltyAmount > 0) {
            // Penalty will be withdrawn by admin manually
            eventContract.applyPenalty(msg.sender, address(0), penaltyAmount);
        }
    }

    // Function to set penalty percentage, only accessible by admin
    function setPenaltyPercent(uint256 _penaltyPercent) external onlyAdmin {
        require(
            _penaltyPercent <= 100,
            "Penalty percentage should be less than or equal to 10%"
        );
        penaltyPercent = _penaltyPercent;
        eventContract.setPenaltyPercent(msg.sender, _penaltyPercent);
    }

    // Function to toggle the state of a currency (pause/start)
    function toggleCurrencyState(address _currency) external onlyAdmin {
        currencies[_currency].isActive = !currencies[_currency].isActive;
        eventContract.toggleCurrencyStatus(
            _currency,
            currencies[_currency].isActive
        );
    }

    // Function to toggle the penalty state of a currency
    function togglePenaltyState(address _currency) external onlyAdmin {
        currencies[_currency].penaltyActive = !currencies[_currency]
            .penaltyActive;
        eventContract.toggleCurrencyPenalty(
            _currency,
            currencies[_currency].isActive
        );
    }

    // Function to update the event contract
    function updateEventContract(address _eventContract) external onlyAdmin {
        require(_eventContract != address(0), "Invalid event contract address");
        eventContract = IEventContract(_eventContract);
        eventContract.eventContractUpdated(_eventContract);
    }

    // Function for admin to withdraw collected penalties
    // Function for admin to withdraw specified amount of collected penalties
    function withdrawPenalties(
        address _currency,
        uint256 _amount
    ) external onlyAdmin {
        // balance check
        uint256 totalPenalties = penaltyBalances[_currency];
        require(
            totalPenalties >= _amount && _amount > 0,
            "Invalid withdraw amount"
        );

        penaltyBalances[_currency] -= _amount;

        if (_currency == address(0)) {
            require(
                address(this).balance >= _amount,
                "Insufficient contract Native Currency balance"
            );
            // Withdraw Native penalties
            payable(msg.sender).transfer(_amount);
        } else {
            require(
                IERC20(_currency).balanceOf(address(this)) >= _amount,
                "Insufficient contract token balance"
            );
            // Withdraw ERC20 penalties
            require(
                IERC20(_currency).transfer(msg.sender, _amount),
                "Token transfer failed"
            );
        }

        eventContract.withdrawPenalties(msg.sender, _currency, _amount);
    }

    function depositLiquidity(
        address _currency,
        uint256 _amount
    ) external payable onlyDepositor nonReentrant {
        require(currencies[_currency].isActive, "Currency is not active");
        require(_amount > 0, "Amount must be greater than zero");

        // Transfer the amount to the contract
        if (_currency == address(0)) {
            require(
                msg.value == _amount,
                "Incorrect native currency amount sent"
            );
        } else {
            require(
                IERC20(_currency).transferFrom(
                    msg.sender,
                    address(this),
                    _amount
                ),
                "Token transfer failed"
            );
        }

        // Emit deposit event
        eventContract.depositLiquidity(
            msg.sender,
            _currency,
            _amount,
            block.timestamp
        );
    }

    function removeAllLiquidity(
        address _currency
    ) external payable onlyWithdrawer nonReentrant {
        uint256 amount;

        if (_currency == address(0)) {
            amount = address(this).balance;
            require(amount > 0, "No native currency to withdraw");
            payable(msg.sender).transfer(amount);
        } else {
            amount = IERC20(_currency).balanceOf(address(this));
            require(amount > 0, "No tokens to withdraw");
            require(
                IERC20(_currency).transfer(msg.sender, amount),
                "Token transfer failed"
            );
        }

        // Emit withdrawal event
        eventContract.withdrawLiquidity(
            msg.sender,
            _currency,
            amount,
            block.timestamp
        );
    }

    function getStandardMessageHash(
        address _currency,
        uint256 _amount,
        uint256 _salt,
        address _sender,
        bytes32 _action
    ) public view returns (bytes32 messageHash) {
        messageHash = _hashTypedDataV4(
            keccak256(
                abi.encode(
                    keccak256(
                        "set(address currency,uint256 amount,uint256 salt,address sender,bytes32 action)"
                    ),
                    _currency,
                    _amount,
                    _salt,
                    _sender,
                    _action
                )
            )
        );
    }

    /// @dev Adds a new admin
    /// @param _admin The address of the new admin
    function addAdmin(address _admin) external onlyAdmin {
        require(!isAdmin[_admin], "LaunchPool: Already added as admin");
        isAdmin[_admin] = true;
        eventContract.addAdmin(_admin, msg.sender);
    }

    /// @dev Removes an admin
    /// @param _admin The address of the admin to remove
    function removeAdmin(address _admin) external onlyAdmin {
        require(isAdmin[_admin], "LaunchPool: Not exists!");
        isAdmin[_admin] = false;
        eventContract.removeAdmin(_admin, msg.sender);
    }

    /// @dev Checks if an address is an admin
    /// @param _address The address to check
    /// @return True if the address is an admin, false otherwise
    function isAdminAddress(address _address) public view returns (bool) {
        return isAdmin[_address];
    }

    // Function to get the current event contract address
    function getEventContract() public view returns (address) {
        return address(eventContract);
    }

    // Getter for currencies mapping
    function getCurrency(address _addr) public view returns (Currency memory) {
        return currencies[_addr];
    }

    // Getter for stakes mapping
    function getStake(
        address _user,
        address _currency
    ) public view returns (Stake memory) {
        return stakes[_user][_currency];
    }

    // Getter for usedSignature mapping
    function isSignatureUsed(bytes memory _sig) public view returns (bool) {
        return usedSignature[_sig];
    }

    // Getter for isAdmin mapping
    function checkIsAdmin(address _addr) public view returns (bool) {
        return isAdmin[_addr];
    }

    function getTokenBalance(address _token) external view returns (uint256) {
        IERC20 token = IERC20(_token);
        return token.balanceOf(address(this));
    }
}
