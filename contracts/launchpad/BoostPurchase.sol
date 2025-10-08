// SPDX-License-Identifier: GPL-3.0-or-later
pragma solidity 0.8.21;

import { ILetshypeLaunchpad } from "./interfaces/ILetshypeLaunchpad.sol";
import { ILetshypeConfig } from "../interfaces/ILetshypeConfig.sol";
import { LetshypeConstants } from "../utils/LetshypeConstants.sol";
import { ReentrancyGuardUpgradeable } from "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import { PausableUpgradeable } from "@openzeppelin/contracts-upgradeable/security/PausableUpgradeable.sol";
import { RoleCheckerLib } from "../libraries/RoleCheckerLib.sol";

/**
 * @title BoostPurchase
 * @notice Handles boost purchases for meme tokens using HYPE
 * @dev Separate contract for boost functionality
 */
contract BoostPurchase is ReentrancyGuardUpgradeable, PausableUpgradeable {
    
    // Reference to the main launchpad contract
    ILetshypeLaunchpad public launchpad;
    
    // Reference to letshype config
    ILetshypeConfig public letshypeConfig;

    // These can be updated by admin if needed
    mapping(uint256 => uint256) public boostPricing;
    mapping(uint256 => uint256) public boostDuration;

    /**
     * @notice Event emitted when a user purchases boost for a meme token
     * @param memeTokenAddress Address of the MEME token
     * @param boostAmount Amount of boost purchased
     * @param hypeAmount Amount of HYPE paid
     * @param boostPurchaser Address of the boost purchaser
     * @param expireTime Expiration timestamp of the boost
     */
    event BoostPurchase(
        address indexed memeTokenAddress, 
        uint256 boostAmount, 
        uint256 hypeAmount, 
        address indexed boostPurchaser, 
        uint256 expireTime
    );

    /**
     * @notice Event emitted when boost pricing is updated
     * @param boostAmount The boost amount
     * @param usdPrice The USD price for this boost
     * @param duration The duration in seconds
     */
    event BoostPricingUpdated(uint256 indexed boostAmount, uint256 usdPrice, uint256 duration);

    // Custom errors
    error InvalidTokenAddress();
    error InvalidBoostAmount();
    error InsufficientHypeAmount();
    error LaunchpadNotSet();
    error OnlyAdmin();

    /**
     * @notice Initializes the contract
     * @param _launchpad Address of the main launchpad contract
     * @param _letshypeConfig Address of the LetshypeConfig contract
     */
    function initialize(address _launchpad, address _letshypeConfig) external initializer {
        if (_launchpad == address(0) || _letshypeConfig == address(0)) {
            revert InvalidTokenAddress();
        }

        __ReentrancyGuard_init();
        __Pausable_init();

        launchpad = ILetshypeLaunchpad(_launchpad);
        letshypeConfig = ILetshypeConfig(_letshypeConfig);

        // Initialize default pricing (USD values)
        boostPricing[10] = 2 ether;      // 99 USD
        boostPricing[30] = 5 ether;     // 249 USD
        boostPricing[50] = 8 ether;     // 399 USD
        boostPricing[100] = 18 ether;    // 899 USD
        boostPricing[500] = 80 ether;   // 3999 USD

        // Initialize default durations
        boostDuration[10] = 12 hours;
        boostDuration[30] = 12 hours;
        boostDuration[50] = 12 hours;
        boostDuration[100] = 1 days;
        boostDuration[500] = 1 days;
    }

    /**
     * @notice Purchase boost for a meme token using HYPE
     * @param _memeToken Address of the MEME token
     * @param _boostAmount Amount of boost to purchase (must be 10, 30, 50, 100, or 500)
     */
    function purchaseBoost(address _memeToken, uint256 _boostAmount) external payable nonReentrant whenNotPaused {
        // Validate that the launch exists in the main launchpad
        ILetshypeLaunchpad.LaunchInfo memory launchInfo = launchpad.getLaunchInfo(_memeToken);
        if (launchInfo.memeToken == address(0)) {
            revert InvalidTokenAddress();
        }

        // Validate boost amount is one of the allowed values
        if (_boostAmount != 10 && _boostAmount != 30 && _boostAmount != 50 && _boostAmount != 100 && _boostAmount != 500) {
            revert InvalidBoostAmount();
        }

        // Get required HYPE amount (assuming 1 HYPE = 1 USD for simplicity)
        uint256 requiredHypeAmount = boostPricing[_boostAmount];
        uint256 expireTime = block.timestamp + boostDuration[_boostAmount];

        // Validate user sent enough HYPE
        if (msg.value < requiredHypeAmount) {
            revert InsufficientHypeAmount();
        }

        // Emit the BoostPurchase event
        emit BoostPurchase(_memeToken, _boostAmount, requiredHypeAmount, msg.sender, expireTime);
    }

    /**
     * @notice Update boost pricing and duration (admin only)
     * @param _boostAmount The boost amount to update
     * @param _usdPrice The USD price for this boost
     * @param _duration The duration in seconds
     */
     
    function updateBoostPricing(uint256 _boostAmount, uint256 _usdPrice, uint256 _duration) external {
        RoleCheckerLib.onlyDefaultAdmin(address(letshypeConfig));

        // Validate boost amount is one of the allowed values
        if (_boostAmount != 10 && _boostAmount != 30 && _boostAmount != 50 && _boostAmount != 100 && _boostAmount != 500) {
            revert InvalidBoostAmount();
        }

        boostPricing[_boostAmount] = _usdPrice;
        boostDuration[_boostAmount] = _duration;

        emit BoostPricingUpdated(_boostAmount, _usdPrice, _duration);
    }

    /**
     * @notice Get boost information
     * @param _boostAmount The boost amount
     * @return hypeAmount Required HYPE amount
     * @return duration Duration in seconds
     */
    function getBoostInfo(uint256 _boostAmount) external view returns (uint256 hypeAmount, uint256 duration) {
        hypeAmount = boostPricing[_boostAmount];
        duration = boostDuration[_boostAmount];
    }

    /**
     * @notice Pause the contract
     */
    function pause() external {
        RoleCheckerLib.onlyPauser(address(letshypeConfig));
        _pause();
    }

    /**
     * @notice Unpause the contract
     */
    function unpause() external {
        RoleCheckerLib.onlyDefaultAdmin(address(letshypeConfig));
        _unpause();
    }

    /**
     * @notice Update launchpad address (admin only)
     * @param _launchpad New launchpad address
     */
    function updateLaunchpad(address _launchpad) external {
        RoleCheckerLib.onlyDefaultAdmin(address(letshypeConfig));
        if (_launchpad == address(0)) {
            revert InvalidTokenAddress();
        }
        launchpad = ILetshypeLaunchpad(_launchpad);
    }

    /**
     * @notice Withdraw HYPE from contract (admin only)
     * @param _amount Amount to withdraw
     * @param _to Recipient address
     */
    function withdrawHype(uint256 _amount, address _to) external {
        RoleCheckerLib.onlyDefaultAdmin(address(letshypeConfig));
        if (_to == address(0)) {
            revert InvalidTokenAddress();
        }
        
        (bool success, ) = _to.call{value: _amount}("");
        require(success, "Transfer failed");
    }

    receive() external payable {}
}
