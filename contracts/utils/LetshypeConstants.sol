// SPDX-License-Identifier: GPL-3.0-or-later
pragma solidity 0.8.21;

library LetshypeConstants {
    //contracts
    bytes32 public constant LETSHYPE_STAKING = keccak256("LETSHYPE_STAKING");
    bytes32 public constant PRICE_PROVIDER = keccak256("PRICE_PROVIDER");
    bytes32 public constant LETSHYPE_WITHDRAW_MANAGER = keccak256("LETSHYPE_WITHDRAW_MANAGER");
    bytes32 public constant FACTORY = keccak256("FACTORY");
    bytes32 public constant MEME_LAUNCHPAD = keccak256("MEME_LAUNCHPAD");
    bytes32 public constant LETSHYPE_ROUTER = keccak256("LETSHYPE_ROUTER");
    bytes32 public constant LETSHYPE_POSITION_MANAGER = keccak256("LETSHYPE_POSITION_MANAGER");

    //Roles
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;
    bytes32 public constant MANAGER = keccak256("MANAGER");
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    bytes32 public constant BURNER_ROLE = keccak256("BURNER_ROLE");
    bytes32 public constant PAUSER_ROLE = keccak256("PAUSER_ROLE");
    bytes32 public constant ORACLE_ROLE = keccak256("ORACLE_ROLE");
    bytes32 public constant ORACLE_ADMIN_ROLE = keccak256("ORACLE_ADMIN_ROLE");
    bytes32 public constant PRICE_PROVIDER_ROLE = keccak256("PRICE_PROVIDER_ROLE");
    bytes32 public constant ALLOWED_BOT_ROLE = keccak256("ALLOWED_BOT_ROLE");
    bytes32 public constant FEE_MANAGER_ROLE = keccak256("FEE_MANAGER_ROLE");
    bytes32 public constant LETSHYPE_V2_META_CONFIG_ROLE = keccak256("LETSHYPE_V2_META_CONFIG_ROLE");

    address public constant PLATFORM_TOKEN_ADDRESS = 0x0000000000000000000000000000000000000000; // LETSHYPE Token
    address public constant WHYPE = 0x5555555555555555555555555555555555555555; // Wrapped HYPE
    // For Native Restaking
    uint256 constant GWEI_TO_WEI = 1e9;

    uint256 public constant DENOMINATOR = 10_000;
    uint256 public constant MHYPE_FEE_DENOMINATOR = 1_000_000;
    uint256 public constant MHYPE_FEE_MAX_VALUE = 5_000; // Maximum ~0.5% inflation to prevent extreme inflation
    uint256 public constant ONE_WEEK = 7 days;
    uint256 public constant DECAY_RATE = 9900;

    // For DEX
    string public constant STABLE_PREFIX = "STABLE-";
    string public constant V2_PREFIX = "V2-";
    // FOR V2, SS FEE structure
    uint256 public constant MEME_TOKEN_DECIMAL = 18;
}
