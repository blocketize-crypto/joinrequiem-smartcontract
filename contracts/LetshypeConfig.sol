// SPDX-License-Identifier: GPL-3.0-or-later
pragma solidity 0.8.21;

import { UtilLib } from "./utils/UtilLib.sol";
import { LetshypeConstants } from "./utils/LetshypeConstants.sol";
import { ILetshypeConfig } from "./interfaces/ILetshypeConfig.sol";

import { AccessControlUpgradeable } from "@openzeppelin/contracts-upgradeable/access/AccessControlUpgradeable.sol";

/// @title LetshypeConfig - Letshype Config Contract
/// @notice Handles Letshype configuration
contract LetshypeConfig is ILetshypeConfig, AccessControlUpgradeable {
    /*//////////////////////////////////////////////////////////////
                            STATE VARIABLES
    //////////////////////////////////////////////////////////////*/

    /// @notice Maps contract keys to their respective addresses
    /// @dev Used to store various contract addresses in the Letshype ecosystem
    mapping(bytes32 contractKey => address contractAddress) public contractMap;
    
    /// @notice Maps contract keys to their respective uint256 value
    /// @dev Used to store various uint256 value in the Letshype ecosystem
    mapping(bytes32 contractKey => uint256 uintValue) public uintValueMap;

    /// @notice Maps factory addresses to their respective approval status
    /// @dev Used to store various factory addresses in the Letshype ecosystem
    mapping(address factory => bool isApproved) public whitelistedFactories;

    uint256 public mHypeFeeValue;

    /// 1st upgrade
    bool public dexV2Pasued;

    /*//////////////////////////////////////////////////////////////
                            CONSTRUCTOR & INITIALIZER
    //////////////////////////////////////////////////////////////*/
    /// @custom:oz-upgrades-unsafe-allow constructor    
    constructor() {
        _disableInitializers();
    }

    /// @dev Initializes the contract
    /// @param admin Admin address
    function initialize(address admin) external initializer {
        UtilLib.checkNonZeroAddress(admin);

        __AccessControl_init();
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
    }

    /*//////////////////////////////////////////////////////////////
                            VIEW FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    function getAddress(bytes32 contractKey) external view override returns (address) {
        return contractMap[contractKey];
    }
    /// @notice Returns the uint256 value of a given key
    function getUint256Value(bytes32 valueKey) external view override returns (uint256) {
        return uintValueMap[valueKey];
    }

    function getMHypeFeeValue() external view override returns (uint256) {
        return mHypeFeeValue;
    }

    function isDexV2Paused() external view override returns (bool) {
        return dexV2Pasued;
    }

    /*//////////////////////////////////////////////////////////////
                            ADMIN FUNCTIONS
    //////////////////////////////////////////////////////////////*/
    /// @notice Sets a corresponding address for a given key
    /// @param key Key to set the address for
    /// @param addr Address to set
    function setAddress(bytes32 key, address addr) external onlyRole(DEFAULT_ADMIN_ROLE) {
        UtilLib.checkNonZeroAddress(addr);
        contractMap[key] = addr;
        emit SetAddress(key, addr);
    }

    /// @notice Sets the mHype fee value
    /// @param _mHypeFeeValue New mHype fee value
    function setMHypeFeeValue(uint256 _mHypeFeeValue) external onlyRole(DEFAULT_ADMIN_ROLE) {
        if (_mHypeFeeValue >= LetshypeConstants.MHYPE_FEE_DENOMINATOR) 
            revert InvalidFeeValue();
        
        if (_mHypeFeeValue > LetshypeConstants.MHYPE_FEE_MAX_VALUE)
            revert InvalidFeeValue();

        mHypeFeeValue = _mHypeFeeValue;
        emit MHypeFeeValueUpdated(_mHypeFeeValue);
    }
    
    /// @notice Sets a corresponding address for a given key
    /// @param key Key to set the address for
    /// @param value uint256 value to set
    function setUintValue(bytes32 key, uint256 value) external onlyRole(DEFAULT_ADMIN_ROLE) {
        if (value > LetshypeConstants.DENOMINATOR) {
            revert InvalidFeeValue();
        }
        uintValueMap[key] = value;
        emit SetUintValue(key, value);
    }
    
    /// @notice Sets the approval status for a given factory
    /// @param factory Factory address
    /// @param isApproved Approval status   
    function setWhitelistedFactory(address factory, bool isApproved) external onlyRole(DEFAULT_ADMIN_ROLE) {
        whitelistedFactories[factory] = isApproved;

        emit SetWhitelistedFactory(factory, isApproved);
    } 

    function pauseDexV2() external onlyRole(LetshypeConstants.PAUSER_ROLE) {
        dexV2Pasued = true;
        emit DexV2Paused(msg.sender);
    }

    function unpauseDexV2() external onlyRole(DEFAULT_ADMIN_ROLE) {
        dexV2Pasued = false;
        emit DexV2Unpaused(msg.sender);
    }
}
