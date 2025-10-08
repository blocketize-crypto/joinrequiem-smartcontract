// SPDX-License-Identifier: GPL-3.0-or-later
pragma solidity 0.8.21;

import { UtilLib } from "./UtilLib.sol";
import { LetshypeConstants } from "./LetshypeConstants.sol";

import { ILetshypeConfig } from "../interfaces/ILetshypeConfig.sol";

import { IAccessControl } from "@openzeppelin/contracts/access/IAccessControl.sol";

/// @title LetshypeConfigRoleChecker - Role checker for Letshype Config
/// @notice Provides role checking functionality for Letshype Config
abstract contract LetshypeConfigRoleChecker {
    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/
    ILetshypeConfig public letshypeConfig;
    uint256[49] private __gap; // reserve for upgrade

    /*//////////////////////////////////////////////////////////////
                                EVENTS
    //////////////////////////////////////////////////////////////*/
    event UpdatedLetshypeConfig(address indexed letshypeConfig);

    /*//////////////////////////////////////////////////////////////
                                MODIFIERS
    //////////////////////////////////////////////////////////////*/
    modifier onlyRole(bytes32 role) {
        if (!IAccessControl(address(letshypeConfig)).hasRole(role, msg.sender)) {
            string memory roleStr = string(abi.encodePacked(role));
            revert ILetshypeConfig.CallerNotLetshypeConfigAllowedRole(roleStr);
        }
        _;
    }

    modifier onlyPriceProvider() {
        if (!IAccessControl(address(letshypeConfig)).hasRole(LetshypeConstants.PRICE_PROVIDER_ROLE, msg.sender)) {
            revert ILetshypeConfig.CallerNotLetshypeConfigPriceProvider();
        }
        _;
    }

    modifier onlyLetshypeManager() {
        if (!IAccessControl(address(letshypeConfig)).hasRole(LetshypeConstants.MANAGER, msg.sender)) {
            revert ILetshypeConfig.CallerNotLetshypeConfigManager();
        }
        _;
    }

    modifier onlyDefaultAdmin() {
        if (!IAccessControl(address(letshypeConfig)).hasRole(LetshypeConstants.DEFAULT_ADMIN_ROLE, msg.sender)) {
            revert ILetshypeConfig.CallerNotLetshypeConfigAdmin();
        }
        _;
    }

    modifier onlyMinter() {
        if (!IAccessControl(address(letshypeConfig)).hasRole(LetshypeConstants.MINTER_ROLE, msg.sender)) {
            revert ILetshypeConfig.CallerNotLetshypeConfigMinter();
        }
        _;
    }

    modifier onlyBurner() {
        if (!IAccessControl(address(letshypeConfig)).hasRole(LetshypeConstants.BURNER_ROLE, msg.sender)) {
            revert ILetshypeConfig.CallerNotLetshypeConfigBurner();
        }
        _;
    }

    modifier onlyOracleAdmin() {
        if (!IAccessControl(address(letshypeConfig)).hasRole(LetshypeConstants.ORACLE_ADMIN_ROLE, msg.sender)) {
            revert ILetshypeConfig.CallerNotLetshypeConfigOracleAdmin();
        }
        _;
    }

    modifier onlyOracle() {
        if (!IAccessControl(address(letshypeConfig)).hasRole(LetshypeConstants.ORACLE_ROLE, msg.sender)) {
            revert ILetshypeConfig.CallerNotLetshypeConfigOracle();
        }
        _;
    }

    modifier onlyPauser() {
        if (!IAccessControl(address(letshypeConfig)).hasRole(LetshypeConstants.PAUSER_ROLE, msg.sender)) {
            revert ILetshypeConfig.CallerNotLetshypePauser();
        }
        _;
    }

    modifier onlyAllowedBot() {
        if (!IAccessControl(address(letshypeConfig)).hasRole(LetshypeConstants.ALLOWED_BOT_ROLE, msg.sender)) {
            revert ILetshypeConfig.CallerNotLetshypeConfigAllowedBot();
        }
        _;
    }

    modifier onlyOracleOrLetshypeStaking() {
        address letshypeStaking = letshypeConfig.getAddress(LetshypeConstants.LETSHYPE_STAKING);
        bool isOracle = IAccessControl(address(letshypeConfig)).hasRole(LetshypeConstants.ORACLE_ROLE, msg.sender);
        bool isLetshypeStaking = msg.sender == letshypeStaking;
        
        if (!isOracle && !isLetshypeStaking) {
            revert ILetshypeConfig.CallerNotLetshypeConfigOracle();
        }
        _;
    }

    /*//////////////////////////////////////////////////////////////
                            ADMIN FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @notice Updates the Letshype config contract
    /// @dev only callable by Letshype default
    /// @param letshypeConfigAddr the new Letshype config contract Address
    function updateLetshypeConfig(address letshypeConfigAddr) external virtual onlyDefaultAdmin {
        UtilLib.checkNonZeroAddress(letshypeConfigAddr);
        letshypeConfig = ILetshypeConfig(letshypeConfigAddr);
        emit UpdatedLetshypeConfig(letshypeConfigAddr);
    }
}
