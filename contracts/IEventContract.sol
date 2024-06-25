// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

interface IEventContract {
    // Function to emit the CurrencyAdded event
    function addCurrency(
        address currency,
        uint256 stakeStartTime,
        uint256 stakeEndTime
    ) external;

    function updateCurrency(
        address currency,
        uint256 stakeStartTime,
        uint256 stakeEndTime
    ) external;

    // Function to emit the Staked event
    function stake(
        address user,
        address currency,
        uint256 amount,
        uint256 stakeTime
    ) external;

    function adminStake(
        address admin,
        address user,
        address currency,
        uint256 amount,
        uint256 stakeTime
    ) external;

    // Function to emit the Unstaked event
    function unstake(
        address user,
        address currency,
        uint256 amount,
        uint256 unstakeTime
    ) external;

    function depositLiquidity(
        address admin,
        address currency,
        uint256 amount,
        uint256 depostTime
    ) external;

    function withdrawLiquidity(
        address admin,
        address currency,
        uint256 amount,
        uint256 withdrawTime
    ) external;
    // Function to emit the CurrencyStateChanged event
    function changeCurrencyState(address currency, bool isActive) external;

    function eventContractUpdated(address eventContract) external;

    // Function to emit the NativeUnstaked event
    function unstakeNative(
        address user,
        uint256 amount,
        bool isPreStake,
        uint256 unstakeTime
    ) external;

    // Function to emit the PenaltyApplied event
    function applyPenalty(
        address user,
        address currency,
        uint256 penaltyAmount
    ) external;

    function setPenaltyPercent(
        address user,
        uint256 penaltyPercent
    ) external;

    // Function to emit the CurrencyToggled event
    function toggleCurrencyStatus(address currency, bool isActive) external;
    function toggleCurrencyPenalty(address currency, bool isActive) external;

    // Function to emit the AdminAdded event
    function addAdmin(address admin, address updatedBy) external;

    // Function to emit the AdminRemoved event
    function removeAdmin(address admin, address updatedBy) external;

    function withdrawPenalties(
        address admin,
        address currency,
        uint256 amount
    ) external;
}
