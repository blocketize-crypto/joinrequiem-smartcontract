# Contract Deployment Scripts

This directory contains scripts for deploying and upgrading the Party contracts through proxies.

## Scripts

### 1. `deployVault.js` - Initial Deployment
Deploys all three contracts through transparent proxies:
- **PartyVaultImpl** - Vault contract for managing tokens
- **PartyStarterImpl** - Party creation and management contract  
- **InstantStarterImpl** - Instant party creation contract

#### Usage
```bash
# Deploy to local network
npx hardhat run scripts/deployVault.js

# Deploy to specific network
npx hardhat run scripts/deployVault.js --network sepolia
npx hardhat run scripts/deployVault.js --network base
```

#### What it does
1. Deploys implementation contracts
2. Creates transparent proxies for each implementation
3. Initializes the proxies with required parameters
4. Sets up the vault address in InstantStarterImpl
5. Verifies deployment and initialization

### 2. `upgradeContracts.js` - Contract Upgrades
Upgrades existing proxy contracts to new implementations.

#### Usage
```bash
# First, update the proxy addresses in the script
# Then run:
npx hardhat run scripts/upgradeContracts.js --network <network>
```

#### Important Notes
- **Always backup your private keys and proxy addresses**
- **Test upgrades on testnet first**
- **Ensure new implementations are compatible with existing storage layout**

## Contract Architecture

### Proxy Pattern
All contracts use the **Transparent Upgradeable Proxy** pattern:
- **Implementation Contract**: Contains the logic (upgradeable)
- **Proxy Contract**: Contains the storage and delegates calls to implementation
- **ProxyAdmin**: Manages proxy upgrades and admin functions

### Storage Layout
- Implementation contracts use `uint256[50] private __gap` to prevent storage collisions
- Storage variables are declared in the proxy contract
- Implementation contracts access storage through the proxy

## Network Configuration

The scripts work with the networks configured in `hardhat.config.js`:
- `mainnet` - Ethereum mainnet
- `base` - Base network
- `goerli` - Goerli testnet
- `sepolia` - Sepolia testnet

## Environment Variables

Set these in your `.env` file:
```bash
PRIVATE_KEY=your_private_key_here
MAINNET_URL=your_mainnet_rpc_url
BASE_URL=your_base_rpc_url
GOERLI_URL=your_goerli_rpc_url
SEPOLIA_URL=your_sepolia_rpc_url
```

## Verification

After deployment, verify your contracts on block explorers:
- **Etherscan**: For mainnet and testnets
- **Basescan**: For Base network

## Troubleshooting

### Common Issues
1. **Insufficient gas**: Increase gas limit in hardhat config
2. **Nonce issues**: Check account nonce on the network
3. **Storage collision**: Ensure storage gap is sufficient in implementations
4. **Initialization failure**: Check constructor parameters and initializer function

### Debug Commands
```bash
# Check contract compilation
npx hardhat compile

# Run tests
npx hardhat test

# Check network status
npx hardhat console --network <network>
```

## Security Considerations

- **Proxy Admin**: The deployer becomes the proxy admin by default
- **Upgrade Control**: Only the proxy admin can upgrade contracts
- **Storage Safety**: Never remove or reorder storage variables in upgrades
- **Access Control**: Ensure proper access control in implementation contracts

