// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";

contract LaunchPool is AccessControl {
    // Define role constants
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    // Struct to represent each currency
    struct Currency {
        uint256 stakeStartTime;
        uint256 lockStartTime;
        uint256 stakeEndTime;
        bool isActive;
        bool penaltyActive; // Added penalty active flag
        // Add more attributes as needed
    }

    // Struct to represent user stakes
    struct Stake {
        uint256 amount;
        uint256 lockedUntil;
    }

    uint256 public penaltyPercent;

    // Mapping to store supported currencies
    mapping(address => Currency) public currencies;

    // Mapping to store user stakes
    mapping(address => mapping(address => Stake)) public stakes;

    // Event to log when a new currency is added
    event CurrencyAdded(
        address indexed currency,
        uint256 stakeStartTime,
        uint256 lockStartTime,
        uint256 stakeEndTime
    );
    // Event to log when a user stakes
    event Staked(
        address indexed user,
        address indexed currency,
        uint256 amount,
        uint256 lockedUntil
    );
    // Event to log when a user unstakes
    event Unstaked(
        address indexed user,
        address indexed currency,
        uint256 amount
    );
    // Event to log when currency state is changed
    event CurrencyStateChanged(address indexed currency, bool isActive);
    // Event to log when a user unstakes Ether
    event EtherUnstaked(address indexed user, uint256 amount);
    // Event to log when a penalty is applied
    event PenaltyApplied(
        address indexed user,
        address indexed currency,
        uint256 penaltyAmount
    );
    event CurrencyToggled(address indexed currency, bool isActive);

    // Modifier to restrict access to the admin
    modifier onlyAdmin() {
        require(
            hasRole(ADMIN_ROLE, msg.sender),
            "Only admin can perform this action"
        );
        _;
    }

    constructor() {
        _setupRole(ADMIN_ROLE, msg.sender);
    }

    function addCurrency(
        address _currency,
        uint256 _stakeStartTime,
        uint256 _lockStartTime,
        uint256 _stakeEndTime
    ) external onlyAdmin {
        currencies[_currency] = Currency(
            _stakeStartTime,
            _lockStartTime,
            _stakeEndTime,
            true,
            false // Initialize penaltyActive to false
        );
        emit CurrencyAdded(
            _currency,
            _stakeStartTime,
            _lockStartTime,
            _stakeEndTime
        );
    }

    // Function to stake ERC20 tokens
    function stakeERC20(address _currency, uint256 _amount) external {
        require(
            currencies[_currency].stakeStartTime <= block.timestamp &&
                currencies[_currency].stakeEndTime > block.timestamp,
            "Staking period invalid"
        );
        require(_amount > 0, "Amount must be greater than zero");
        require(
            currencies[_currency].stakeStartTime != 0,
            "Currency not supported"
        );

        // Transfer tokens from user to contract
        IERC20 token = IERC20(_currency);
        bool success = token.transferFrom(msg.sender, address(this), _amount);
        require(success, "Transfer failed");
        stakes[msg.sender][_currency] = Stake(
            _amount,
            currencies[_currency].lockStartTime
        );
        emit Staked(
            msg.sender,
            _currency,
            _amount,
            currencies[_currency].lockStartTime
        );
    }

    // Function to stake Ether
    function stakeEther() external payable {
        require(
            currencies[address(0)].stakeStartTime <= block.timestamp &&
                currencies[address(0)].stakeEndTime > block.timestamp,
            "Staking period invalid"
        );
        require(msg.value > 0, "Amount must be greater than zero");

        stakes[msg.sender][address(0)] = Stake(
            msg.value,
            currencies[address(0)].lockStartTime
        );
        emit Staked(
            msg.sender,
            address(0),
            msg.value,
            currencies[address(0)].lockStartTime
        );
    }

    function unstakeERC20(address _currency) external {
        require(
            block.timestamp < currencies[_currency].stakeEndTime,
            "Staking period ended"
        );
        require(
            stakes[msg.sender][_currency].amount > 0,
            "No tokens staked for this currency"
        );

        uint256 penaltyAmount = 0;
        if (
            currencies[_currency].penaltyActive &&
            block.timestamp < stakes[msg.sender][_currency].lockedUntil
        ) {
            // Calculate penalty only if penalty is active and unstake is before lock time
            penaltyAmount =
                (stakes[msg.sender][_currency].amount * penaltyPercent) /
                1000; // Calculate penalty based on percentage
        }

        uint256 unstakeAmount = stakes[msg.sender][_currency].amount -
            penaltyAmount;
        delete stakes[msg.sender][_currency];

        // Transfer unstaked tokens back to the user
        require(
            IERC20(_currency).transfer(msg.sender, unstakeAmount),
            "Token transfer failed"
        );

        emit Unstaked(msg.sender, _currency, unstakeAmount);
        if (penaltyAmount > 0) {
            // Penalty will be withdrawn by admin manually
            emit PenaltyApplied(msg.sender, _currency, penaltyAmount);
        }
    }

    // Function to unstake Ether with penalty
    function unstakeEther() external payable {
        require(
            block.timestamp < currencies[address(0)].stakeEndTime,
            "Staking period ended"
        );
        require(stakes[msg.sender][address(0)].amount > 0, "No Ether staked");

        uint256 penaltyAmount = 0;
        if (
            currencies[address(0)].penaltyActive &&
            block.timestamp < stakes[msg.sender][address(0)].lockedUntil
        ) {
            // Calculate penalty only if penalty is active and unstake is before lock time
            penaltyAmount =
                (stakes[msg.sender][address(0)].amount * penaltyPercent) /
                1000; // Calculate penalty based on percentage
        }

        uint256 unstakeAmount = stakes[msg.sender][address(0)].amount -
            penaltyAmount;
        delete stakes[msg.sender][address(0)];

        // Transfer Ether back to user
        payable(msg.sender).transfer(unstakeAmount);

        emit EtherUnstaked(msg.sender, unstakeAmount);
        if (penaltyAmount > 0) {
            // Penalty will be withdrawn by admin manually
            emit PenaltyApplied(msg.sender, address(0), penaltyAmount);
        }
    }

    // Function to set penalty percentage, only accessible by admin
    function setPenaltyPercent(uint256 _penaltyPercent) external onlyAdmin {
        require(
            _penaltyPercent <= 1000,
            "Penalty percentage should be less than or equal to 100%"
        );
        penaltyPercent = _penaltyPercent;
    }

    // Function to toggle the state of a currency (pause/start)
    function toggleCurrencyState(address _currency) external onlyAdmin {
        currencies[_currency].isActive = !currencies[_currency].isActive;
        emit CurrencyToggled(_currency, currencies[_currency].isActive);
    }

    // Function to toggle the penalty state of a currency
    function togglePenaltyState(address _currency) external onlyAdmin {
        currencies[_currency].penaltyActive = !currencies[_currency].penaltyActive;
    }
}
