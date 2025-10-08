// SPDX-License-Identifier: GPL-3.0-or-later
pragma solidity 0.8.21;

import { ILaunchpadStorage } from "./interfaces/ILaunchpadStorage.sol";
import { UtilLib } from "../utils/UtilLib.sol";
import { LetshypeConstants } from "../utils/LetshypeConstants.sol";
import { Initializable } from "@openzeppelin/contracts/proxy/utils/Initializable.sol";
import { ILetshypeConfig } from "../interfaces/ILetshypeConfig.sol";
import { LaunchpadLibrary } from "./libraries/LaunchpadLibrary.sol";
import { RoleCheckerLib } from "../libraries/RoleCheckerLib.sol";
import { ILetshypeLaunchpad } from "./interfaces/ILetshypeLaunchpad.sol";
import { ICurveCalculator } from "./interfaces/ICurveCalculator.sol";

contract LaunchpadStorage is ILaunchpadStorage, Initializable {

    ILetshypeConfig public letshypeConfig;

    // Fees
    FeeInfo[] public tradingFeeInfos;
    FeeInfo[] public poolCreationFeeInfos;

    uint256 public tokenCreatorFee;
    uint256 public totalTradingFee;
    uint256 public totalPoolCreationFee;

    // Max creator buy amount percentage
    uint256 public maxCreatorBuyAmountPercentage;

    // Maps curve type to curve calculator
    mapping(uint8 => address) public curveCalculators;

    // Maps deposit tokens to their information for LetshypeLaunchpad
    // Info of each deposit token [_curveType][_depositToken]
    mapping(uint8 => mapping(address => ILaunchpadStorage.MemeDepositTokenInfo)) public memeDepositTokenInfo;

    // Array of all deposit tokens
    address[] public allDepositTokens;

    /*//////////////////////////////////////////////////////////////
                            CONSTRUCTOR & INITIALIZER
    //////////////////////////////////////////////////////////////*/
    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor() {
        _disableInitializers();
    }

    /**
     * @notice Initializes the contract
     * @param _letshypeConfig Address of the LetshypeConfig contract
     */
    function initialize(address _letshypeConfig) external initializer {
        UtilLib.checkNonZeroAddress(_letshypeConfig);

        letshypeConfig = ILetshypeConfig(_letshypeConfig);

        emit UpdatedLetshypeConfig(_letshypeConfig);
    }

    /**
     * @notice Get all trading fee infos
     * @return tradingFeeInfos The trading fee infos
     */
    function allTradingFeeInfos() external view returns (FeeInfo[] memory) {
        return tradingFeeInfos;
    }

    /**
     * @notice Get all pool creation fee infos
     * @return poolCreationFeeInfos The pool creation fee infos
     */
    function allPoolCreationFeeInfos() external view returns (FeeInfo[] memory) {
        return poolCreationFeeInfos;
    }

    /**
     * @notice Get the information for a specific deposit token
     * @param _curveType The type of curve
     * @param _depositToken The deposit token address
     * @return depositTokenInfo The information for the deposit token
     */
    function getDepositTokenInfo(
        uint8 _curveType,
        address _depositToken
    )
        external
        view
        returns (ILaunchpadStorage.MemeDepositTokenInfo memory)
    {
        return memeDepositTokenInfo[_curveType][_depositToken];
    }

    /**
     * @notice Get the length of all deposit tokens
     * @return length The length of all deposit tokens
     */
    function getDepositTokensLength() external view returns (uint256) {
        return allDepositTokens.length;
    }

    /**
     * @notice Set the fee percent.
     * @param _index Index of the fee info
     * @param _feePercent Fee percent
     * @param _feeDestination Fee destination
     * @param _isTradingFee Whether the fee is a trading fee
     */
    function setFeeInfo(
        uint256 _index,
        uint256 _feePercent,
        address _feeDestination,
        bool _isTradingFee
    )
        external
    {
        RoleCheckerLib.onlyDefaultAdmin(address(letshypeConfig));

        UtilLib.checkNonZeroAddress(_feeDestination);
        if (
            _isTradingFee && _index >= tradingFeeInfos.length || !_isTradingFee && _index >= poolCreationFeeInfos.length
        ) {
            revert InvalidIndex();
        }

        FeeInfo storage feeInfo = _isTradingFee ? tradingFeeInfos[_index] : poolCreationFeeInfos[_index];

        uint256 totalFeePercent = _isTradingFee ? totalTradingFee : totalPoolCreationFee;
        totalFeePercent += _feePercent;
        totalFeePercent -= feeInfo.feePercent;
        if (totalFeePercent > LetshypeConstants.DENOMINATOR) {
            revert FeeTooHigh();
        }

        _isTradingFee ? totalTradingFee = totalFeePercent : totalPoolCreationFee = totalFeePercent;

        feeInfo.feePercent = _feePercent;
        feeInfo.feeDestination = _feeDestination;

        emit FeePercentSet(_index, _feePercent, _feeDestination, _isTradingFee);
    }

    /**
     * @notice Add a new fee info
     * @param _feePercent Fee percent
     * @param _feeDestination Fee destination
     * @param _isTradingFee Whether the fee is a trading fee
     */
    function addFeeInfo(uint256 _feePercent, address _feeDestination, bool _isTradingFee) external {
        RoleCheckerLib.onlyDefaultAdmin(address(letshypeConfig));

        UtilLib.checkNonZeroAddress(_feeDestination);

        uint256 totalFeePercent = _isTradingFee ? totalTradingFee : totalPoolCreationFee;
        totalFeePercent += _feePercent;
        if (totalFeePercent > LetshypeConstants.DENOMINATOR) {
            revert FeeTooHigh();
        }

        _isTradingFee ? totalTradingFee = totalFeePercent : totalPoolCreationFee = totalFeePercent;

        FeeInfo[] storage feeInfo = _isTradingFee ? tradingFeeInfos : poolCreationFeeInfos;
        feeInfo.push(FeeInfo({ feePercent: _feePercent, feeDestination: _feeDestination }));

        emit FeeInfoAdded(_feePercent, _feeDestination, _isTradingFee);
    }

    /**
     * @notice Set the token creator fee
     * @param _feePercent The fee percent
     */
    function setTokenCreatorFee(uint256 _feePercent) external {
        RoleCheckerLib.onlyDefaultAdmin(address(letshypeConfig));

        totalTradingFee -= tokenCreatorFee;
        tokenCreatorFee = _feePercent;

        totalTradingFee += tokenCreatorFee;
        if (totalTradingFee > LetshypeConstants.DENOMINATOR) {
            revert FeeTooHigh();
        }

        emit TokenCreatorFeeSet(tokenCreatorFee);
    }

    /**
     * @notice Set the max creator buy amount percentage
     * @param _maxCreatorBuyAmountPercentage The max creator buy amount percentage
     */
    function setMaxCreatorBuyAmountPercentage(uint256 _maxCreatorBuyAmountPercentage) external {
        RoleCheckerLib.onlyDefaultAdmin(address(letshypeConfig));

        if (_maxCreatorBuyAmountPercentage > LetshypeConstants.DENOMINATOR) {
            revert MaxCreatorBuyAmountTooHigh();
        }

        maxCreatorBuyAmountPercentage = _maxCreatorBuyAmountPercentage;
        emit MaxCreatorBuyAmountPercentageSet(maxCreatorBuyAmountPercentage);
    }

    /**
     * @notice Set the curve calculator
     * @param _curveType The type of curve
     * @param _curveCalculator The curve calculator address
     */
    function setCurveCalculator(uint8 _curveType, address _curveCalculator) external {
        RoleCheckerLib.onlyDefaultAdmin(address(letshypeConfig));

        if (_curveType > LaunchpadLibrary.CURVE_TYPE_UNIV2) {
            revert InvalidCurveType();
        }
        UtilLib.checkNonZeroAddress(_curveCalculator);
        curveCalculators[_curveType] = _curveCalculator;
        emit CurveCalculatorSet(_curveType, _curveCalculator);
    }

    /**
     * @notice Add or remove a supported deposit token for LetshypeLaunchpad
     * @param _depositToken Address of the token to add or remove
     * @param _curveType The type of curve
     * @param _isSupported Whether the token should be supported
     */
    function updateSupportedDepositToken(
        address _depositToken,
        uint8 _curveType,
        bool _isSupported
    )
        external
    {
        RoleCheckerLib.onlyDefaultAdmin(address(letshypeConfig));

        UtilLib.checkNonZeroAddress(_depositToken);

        if (memeDepositTokenInfo[_curveType][_depositToken].depositTokenAmountTarget == 0) {
            revert DepositTokenNotSet();
        }

        memeDepositTokenInfo[_curveType][_depositToken].isSupported = _isSupported;
        emit DepositTokenUpdated(_depositToken, _isSupported);
    }

    /**
     * @notice Set the information for a specific deposit token
     * @param _depositToken Address of the deposit token
     * @param _targetRaise The target raise amount for the token
     * @param _initialPrice The initial price per token in deposit token
     * @param _coefficient The leading coefficient for the bonding curve
     * @param _totalTokensForBondingCurve The total tokens for the bonding curve
     * @param _isSupported Whether the token is supported
     * @param _curveType The type of curve
     */
    function setDepositTokenInfo(
        address _depositToken,
        uint256 _targetRaise,
        uint256 _initialPrice,
        uint256 _coefficient,
        uint256 _totalTokensForBondingCurve,
        uint256 _initialX,
        uint256 _initialY,
        bool _isSupported,
        uint8 _curveType
    )
        external
    {
        RoleCheckerLib.onlyDefaultAdmin(address(letshypeConfig));

        UtilLib.checkNonZeroAddress(_depositToken);

        // Check if the deposit token is already in the allDepositTokens array
        if (!LaunchpadLibrary.checkDepositTokenAlreadySet(_depositToken, allDepositTokens)) {
            allDepositTokens.push(_depositToken);
        }

        if (_curveType > LaunchpadLibrary.CURVE_TYPE_UNIV2) {
            revert InvalidCurveType();
        }

        MemeDepositTokenInfo storage depositTokenInfo = memeDepositTokenInfo[_curveType][_depositToken];
        depositTokenInfo.depositTokenAmountTarget = _targetRaise;
        depositTokenInfo.initialMemeTokenPrice = _initialPrice;
        depositTokenInfo.coefficient = _coefficient;
        depositTokenInfo.bondingCurveMemeTokenSupply = _totalTokensForBondingCurve;
        depositTokenInfo.initialX = _initialX;
        depositTokenInfo.initialY = _initialY;
        depositTokenInfo.isSupported = _isSupported;

        emit DepositTokenInfoUpdated(
            _depositToken,
            _targetRaise,
            _initialPrice,
            _coefficient,
            _totalTokensForBondingCurve,
            _initialX,
            _initialY,
            _isSupported,
            _curveType
        );
    }

    function updateConfig(address _letshypeConfig) external {
        UtilLib.checkNonZeroAddress(_letshypeConfig);
        RoleCheckerLib.onlyDefaultAdmin(address(letshypeConfig));
        letshypeConfig = ILetshypeConfig(_letshypeConfig);
        emit UpdatedLetshypeConfig(_letshypeConfig);
    }

    /**
     * @notice Set the referral for a user
     * @param _referral Referral address
     * @dev This function emits an event that is tracked by a subgraph to maintain referral relationships
     */
    function setUserReferral(address _referral) external {
        UtilLib.checkNonZeroAddress(_referral);
        if (msg.sender == _referral) {
            revert ReferralCannotBeSelf();
        }

        emit UserReferralSet(msg.sender, _referral);
    }

    /**
     * @notice Quote the amount of deposit tokens needed to buy, _amount of MEME tokens
     * @param _memeToken Address of the MEME token
     * @param _memeTokenAmount Amount of MEME tokens to buy. The step size is 10^18. so, it should be a multiple
     * of 10^18.
     * @return depositTokenAmount Amount of deposit tokens needed to buy, _memeTokenAmount of MEME tokens
     */
    function quoteBuyDepositTokenAmount(
        address _memeToken,
        uint256 _memeTokenAmount
    )
        public
        view
        returns (uint256 depositTokenAmount)
    {
        address letshypeLaunchpad = letshypeConfig.getAddress(LetshypeConstants.MEME_LAUNCHPAD);
        ILetshypeLaunchpad.LaunchInfo memory launchInfo = ILetshypeLaunchpad(letshypeLaunchpad).getLaunchInfo(_memeToken);

        return ICurveCalculator(launchInfo.curveCalculator).calculateBuyDepositTokenQuote(
            launchInfo, _memeTokenAmount, totalTradingFee
        );
    }
}
