# YieldCraft

**A Decentralized Launchpool Staking Platform on VanarChain**

YieldCraft is a smart contract-based staking and rewards distribution system designed for the VanarChain ecosystem. It enables projects to create time-bound staking pools where users can stake tokens and earn proportional rewards based on their contribution to the pool.

---

## Overview

YieldCraft provides a complete launchpool infrastructure that handles:

- **Time-bound staking periods** with automated start/end enforcement
- **Pro-rata reward distribution** based on stake percentage
- **Batch reward airdrops** for gas-efficient distribution to large user bases
- **Token burning mechanism** for staked tokens post-distribution
- **Centralized event logging** for off-chain analytics and monitoring

---

## Architecture

```
                         YieldCraft System
+----------------------------------------------------------------+
|                                                                |
|    +----------+     stake()     +------------------+           |
|    |  Users   | --------------> |  StakingRewards  |           |
|    +----------+                 |   (Core Logic)   |           |
|                                 +--------+---------+           |
|                                          |                     |
|          +---------------+---------------+---------------+     |
|          |               |                               |     |
|          v               v                               v     |
|    +-----------+   +-------------+               +----------+  |
|    | DLP Token |   | RewardToken |               |  Event   |  |
|    | (Staking) |   |  (Rewards)  |               | Contract |  |
|    +-----------+   +-------------+               +----------+  |
|                                                                |
+----------------------------------------------------------------+
```

---

## Smart Contracts

| Contract | Description |
|----------|-------------|
| **StakingRewards** | Core staking logic with reward calculations, batch airdrops, and token burning |
| **DLP** | Staking token with restricted transferability and whitelist system |
| **RewardToken** | ERC20 reward token with flexible decimal support |
| **EventContract** | Centralized event logging for audit trails and analytics |

---

## Features

### Staking Mechanism
- Users stake DLP tokens during an active staking window
- Rewards accumulate based on stake amount and time
- Automatic tracking of all unique stakers

### Reward Distribution
- Batch processing prevents gas limit issues with large user bases
- Rewards calculated as: `(user_stake / total_stake) x reward_pool`
- Supports tokens with varying decimal precisions

### Security
- ReentrancyGuard on critical functions
- State updates before token transfers
- Role-based access control (ADMIN_ROLE)
- Immutable core parameters post-deployment
- Whitelist system for authorized contracts

---

## Getting Started

### Prerequisites

- Node.js >= 16.x
- npm or yarn
- Hardhat

### Installation

```bash
# Clone the repository
git clone https://github.com/your-org/YieldCraft.git
cd YieldCraft

# Install dependencies
npm install
```

### Configuration

Create a `.env` file in the root directory:

```env
PRIVATE_KEY=your_wallet_private_key
VANGUARD_RPC_URL=https://rpc-vanguard.vanarchain.com
```

### Compile Contracts

```bash
npx hardhat compile
```

### Run Tests

```bash
npx hardhat test
```

---

## Deployment

### Deploy to VanarChain Vanguard

```bash
npx hardhat run scripts/deploy.js --network vanguard
```

### Deployed Addresses (Vanguard)

| Contract | Address |
|----------|---------|
| DLP Token | `0x1b51F54B4C210e33908B1a9A86488795e9D6d3B8` |
| Reward Token | `0xf88e79B51b921eFCDDE6E0A34791f0b880f1E278` |
| Event Contract | `0x047368fdA7B1eE7b4eC978F6A88Da08A7833158d` |
| LaunchPool | `0xD438Ec79660785C9bC5e12c1Fca6e4C075831Ab4` |

---

## Usage

### Admin Workflow

```solidity
// 1. Start the staking period
stakingRewards.startStaking(futureTimestamp);

// 2. Fund the reward pool
rewardToken.approve(stakingRewardsAddress, amount);
stakingRewards.fundRewards(amount);

// 3. After staking ends, distribute rewards in batches
stakingRewards.airdropRewards(50); // Process 50 users per tx

// 4. Burn staked tokens
stakingRewards.burnStakedTokens();
```

### User Workflow

```solidity
// Approve and stake tokens
dlpToken.approve(stakingRewardsAddress, amount);
stakingRewards.stake(amount);

// Check reward details
stakingRewards.getUserRewardDetails(userAddress);
```

---

## Testing

The test suite covers all critical functionality:

- Staking period initialization and validation
- Single and multiple stake operations
- Reward funding with overflow protection
- Batch reward distribution
- Token burning post-distribution
- Access control enforcement

```bash
# Run full test suite
npx hardhat test

# Run with gas reporting
REPORT_GAS=true npx hardhat test
```

---

## Configuration Parameters

| Parameter | Value | Description |
|-----------|-------|-------------|
| Staking Duration | 30 days | Length of staking window |
| Reward Pool | 1,000,000 tokens | Maximum distributable rewards |
| Token Decimals | 18 | Precision for calculations |

---

## Security Considerations

- All critical functions are protected by access control
- Reentrancy attacks prevented via OpenZeppelin's ReentrancyGuard
- State variables updated before external calls
- Batch processing prevents DoS via block gas limits
- Immutable parameters prevent post-deployment manipulation

---

## Tech Stack

- **Solidity** 0.8.20
- **Hardhat** 2.13.0
- **OpenZeppelin Contracts** 4.6.0
- **ethers.js** 5.7.1
- **Chai** for testing

---

## License

This project is licensed under the MIT License.

---

## Contributing

Contributions are welcome! Please open an issue or submit a pull request for any improvements.

---

<p align="center">
  Built for the <strong>VanarChain</strong> ecosystem
</p>
