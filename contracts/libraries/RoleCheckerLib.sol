// SPDX-License-Identifier: GPL-3.0-or-later
pragma solidity 0.8.21;

import { ILetshypeConfig } from "../utils/LetshypeConfigRoleChecker.sol";
import { LetshypeConstants } from "../utils/LetshypeConstants.sol";
import { IAccessControl } from "@openzeppelin/contracts/access/IAccessControl.sol";


library RoleCheckerLib {

  
    /*//////////////////////////////////////////////////////////////
                                MODIFIERS
    //////////////////////////////////////////////////////////////*/
    function onlyRole(bytes32 role, address letshypeConfig) external view {
        if (!IAccessControl(letshypeConfig).hasRole(role, msg.sender)) {
            string memory roleStr = string(abi.encodePacked(role));
            revert ILetshypeConfig.CallerNotLetshypeConfigAllowedRole(roleStr);
        }
    }

    function onlyPriceProvider(address letshypeConfig) external view {
        if (!IAccessControl(letshypeConfig).hasRole(LetshypeConstants.PRICE_PROVIDER_ROLE, msg.sender)) {
            revert ILetshypeConfig.CallerNotLetshypeConfigPriceProvider();
        }
    }

    function onlyLetshypeManager(address letshypeConfig) external view {
        if (!IAccessControl(letshypeConfig).hasRole(LetshypeConstants.MANAGER, msg.sender)) {
            revert ILetshypeConfig.CallerNotLetshypeConfigManager();
        }
    }

    function onlyDefaultAdmin(address letshypeConfig) external view {
        if (!IAccessControl(letshypeConfig).hasRole(LetshypeConstants.DEFAULT_ADMIN_ROLE, msg.sender)) {
            revert ILetshypeConfig.CallerNotLetshypeConfigAdmin();
        }
    }

    function onlyMinter(address letshypeConfig) external view {
        if (!IAccessControl(letshypeConfig).hasRole(LetshypeConstants.MINTER_ROLE, msg.sender)) {
            revert ILetshypeConfig.CallerNotLetshypeConfigMinter();
        }
    }

    function onlyBurner(address letshypeConfig) external view {
        if (!IAccessControl(letshypeConfig).hasRole(LetshypeConstants.BURNER_ROLE, msg.sender)) {
            revert ILetshypeConfig.CallerNotLetshypeConfigBurner();
        }
    }

    function onlyOracleAdmin(address letshypeConfig) external view {
        if (!IAccessControl(letshypeConfig).hasRole(LetshypeConstants.ORACLE_ADMIN_ROLE, msg.sender)) {
            revert ILetshypeConfig.CallerNotLetshypeConfigOracleAdmin();
        }
    }

    function onlyOracle(address letshypeConfig) external view {
        if (!IAccessControl(letshypeConfig).hasRole(LetshypeConstants.ORACLE_ROLE, msg.sender)) {
            revert ILetshypeConfig.CallerNotLetshypeConfigOracle();
        }
    }

    function onlyPauser(address letshypeConfig) external view {
        if (!IAccessControl(letshypeConfig).hasRole(LetshypeConstants.PAUSER_ROLE, msg.sender)) {
            revert ILetshypeConfig.CallerNotLetshypePauser();
        }
    }

    function onlyAllowedBot(address letshypeConfig) external view {
        if (!IAccessControl(letshypeConfig).hasRole(LetshypeConstants.ALLOWED_BOT_ROLE, msg.sender)) {
            revert ILetshypeConfig.CallerNotLetshypeConfigAllowedBot();
        }
    }

    function onlyFeeManager(address letshypeConfig) external view {
        if (!IAccessControl(letshypeConfig).hasRole(LetshypeConstants.FEE_MANAGER_ROLE, msg.sender)) {
            revert ILetshypeConfig.CallerNotLetshypeConfigFeeManager();
        }
    }

    function onlyMetaConfigRole(address letshypeConfig) external view {
        if (!IAccessControl(letshypeConfig).hasRole(LetshypeConstants.LETSHYPE_V2_META_CONFIG_ROLE, msg.sender)) {
            revert ILetshypeConfig.CallerNotLetshypeConfigMetaConfig();
        }
    }
}
