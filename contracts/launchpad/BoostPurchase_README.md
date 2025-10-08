# BoostPurchase Contract

## Overview

The `BoostPurchase` contract is a separate, dedicated contract that handles boost purchases for meme tokens using HYPE. It provides a clean, focused interface for users to purchase boosts with configurable pricing and durations.

## Features

### ✅ **Core Functionality**
- **Boost Purchase**: Users can purchase boosts for meme tokens using HYPE
- **USD-based Pricing**: Prices are set in USD (assuming 1 HYPE = 1 USD)
- **Configurable Duration**: Each boost level has configurable expiration time
- **Admin Controls**: Owner can update pricing and pause/unpause functionality

### 💰 **Default Pricing (USD)**
- **10-boost**: 99 USD (99 HYPE)
- **30-boost**: 249 USD (249 HYPE)
- **50-boost**: 399 USD (399 HYPE)
- **100-boost**: 899 USD (899 HYPE)
- **500-boost**: 3999 USD (3999 HYPE)

### ⏰ **Default Durations**
- **10, 30, 50-boost**: 12 hours
- **100, 500-boost**: 1 day

## Functions

### Public Functions

#### `purchaseBoost(address _memeToken, uint256 _boostAmount)`
- **Purpose**: Purchase boost for a meme token
- **Parameters**:
  - `_memeToken`: Address of the MEME token
  - `_boostAmount`: Amount of boost (must be 10, 30, 50, 100, or 500)
- **Payment**: Send required HYPE amount via `msg.value`
- **Events**: Emits `BoostPurchase` event

#### `getBoostInfo(uint256 _boostAmount)`
- **Purpose**: Get boost pricing and duration information
- **Returns**: Required HYPE amount and duration in seconds

### Admin Functions

#### `updateBoostPricing(uint256 _boostAmount, uint256 _usdPrice, uint256 _duration)`
- **Purpose**: Update boost pricing and duration
- **Access**: Admin only
- **Events**: Emits `BoostConfigUpdated` event

#### `pause()` / `unpause()`
- **Purpose**: Pause/unpause the contract
- **Access**: Pauser/Admin only

#### `updateLaunchpad(address _launchpad)`
- **Purpose**: Update the launchpad contract address
- **Access**: Admin only

#### `withdrawHype(uint256 _amount, address _to)`
- **Purpose**: Withdraw HYPE from the contract
- **Access**: Admin only

## Events

### `BoostPurchase`
```solidity
event BoostPurchase(
    address indexed memeTokenAddress,
    uint256 boostAmount,
    uint256 hypeAmount,
    address indexed boostPurchaser,
    uint256 expireTime
);
```

### `BoostPricingUpdated`
```solidity
event BoostPricingUpdated(
    uint256 indexed boostAmount,
    uint256 usdPrice,
    uint256 duration
);
```

## Errors

- `InvalidTokenAddress()`: Invalid token address provided
- `InvalidBoostAmount()`: Boost amount is not one of the allowed values
- `InsufficientHypeAmount()`: User didn't send enough HYPE
- `LaunchpadNotSet()`: Launchpad address not set
- `OnlyAdmin()`: Caller is not authorized admin

## Deployment

1. Deploy the contract using the proxy pattern:
```bash
npx hardhat run scripts/deployBoostPurchase.js --network <network>
```

2. Initialize with launchpad and config addresses:
```bash
npx hardhat run scripts/initializeBoostPurchase.js --network <network>
```

## Usage Examples

### Purchase Boost
```solidity
// Purchase 10-boost for 99 HYPE
boostPurchase.purchaseBoost(memeTokenAddress, 10, {value: ethers.parseEther("99")});
```

### Update Pricing (Admin)
```solidity
// Update 10-boost to cost 150 USD for 24 hours
boostPurchase.updateBoostPricing(10, 150, 86400);
```

### Get Boost Info
```solidity
(uint256 hypeAmount, uint256 duration) = boostPurchase.getBoostInfo(100);
// Returns: 899 HYPE, 86400 seconds
```

## Integration

The contract integrates with:
- **LetshypeLaunchpad**: Validates that meme tokens exist
- **LetshypeConfig**: Manages admin roles and permissions
- **RoleCheckerLib**: Provides access control utilities

## Security Features

- **ReentrancyGuard**: Prevents reentrancy attacks
- **Pausable**: Allows emergency pausing
- **Access Control**: Admin-only functions protected by role-based access
- **Input Validation**: Validates boost amounts and token addresses
- **Amount Validation**: Ensures users send correct HYPE amounts
