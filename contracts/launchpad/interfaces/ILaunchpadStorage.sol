// SPDX-License-Identifier: GPL-3.0-or-later
pragma solidity 0.8.21;

interface ILaunchpadStorage {
    /**
     * @notice Structure to store fee info
     * @param feePercent Fee percent
     * @param feeDestination Fee destination
     */
    struct FeeInfo {
        uint256 feePercent;
        address feeDestination;
    }

    /**
     * @notice Struct to store deposit token information
     * @param depositTokenAmountTarget The target raise amount for the token
     * @param initialMemeTokenPrice The initial price per token in deposit token
     * @param coefficient The leading coefficient for the bonding curve
     * @param bondingCurveMemeTokenSupply The total tokens for the bonding curve
     * @param initialX The initial x value for the bonding curve
     * @param initialY The initial y value for the bonding curve
     * @param isSupported Whether the deposit token is supported
     */
    struct MemeDepositTokenInfo {
        uint256 depositTokenAmountTarget;
        uint256 initialMemeTokenPrice; // scaled by 10^36
        uint256 coefficient; // scaled by 10^36
        uint256 bondingCurveMemeTokenSupply;
        uint256 initialX;
        uint256 initialY;
        bool isSupported;
    }

    error FeeTooHigh();
    error InvalidIndex();
    error InvalidCurveType();
    error DepositTokenNotSet();
    error MaxCreatorBuyAmountTooHigh();
    error ReferralCannotBeSelf();

    /**
     * @notice Event emitted when the fee percent is set
     * @param _index Index of the fee info
     * @param _feePercent Fee percent
     * @param _feeDestination Fee destination
     * @param _isTradingFee Whether the fee is for trading
     */
    event FeePercentSet(uint256 indexed _index, uint256 _feePercent, address _feeDestination, bool _isTradingFee);

    /**
     * @notice Event emitted when a new fee info is added
     * @param _feePercent Fee percent
     * @param _feeDestination Fee destination
     * @param _isTradingFee Whether the fee is for trading
     */
    event FeeInfoAdded(uint256 _feePercent, address _feeDestination, bool _isTradingFee);

    /**
     * @notice Event emitted when the token creator fee is set
     * @param _feePercent Fee percent
     */
    event TokenCreatorFeeSet(uint256 _feePercent);

    /**
     * @notice Event emitted when the max creator buy amount percentage is set
     * @param _maxCreatorBuyAmountPercentage Max creator buy amount percentage
     */
    event MaxCreatorBuyAmountPercentageSet(uint256 _maxCreatorBuyAmountPercentage);

    /**
     * @notice Event emitted when the curve calculator is set
     * @param _curveType Curve type
     * @param _curveCalculator Curve calculator address
     */
    event CurveCalculatorSet(uint8 _curveType, address _curveCalculator);

    /**
     * @notice Event emitted when a deposit token is updated
     * @param token Address of the deposit token
     * @param isSupported Whether the token is supported
     */
    event DepositTokenUpdated(address indexed token, bool isSupported);

    /**
     * @notice Event emitted when a deposit token info is updated
     * @param token Address of the deposit token
     * @param targetRaise Target raise amount
     * @param initialPrice Initial price per token in deposit token
     * @param coefficient Coefficient for the bonding curve
     * @param totalTokensForBondingCurve Total tokens for the bonding curve
     * @param isSupported Whether the token is supported
     * @param curveType The type of curve
     */
    event DepositTokenInfoUpdated(
        address indexed token,
        uint256 targetRaise,
        uint256 initialPrice,
        uint256 coefficient,
        uint256 totalTokensForBondingCurve,
        uint256 initialX,
        uint256 initialY,
        bool isSupported,
        uint256 curveType
    );

    /**
     * @notice Event emitted when the letshype config is updated
     * @param _letshypeConfig Letshype config address
     */
    event UpdatedLetshypeConfig(address _letshypeConfig);

    /**
     * @notice Event emitted when the referral is set
     * @param _user User address
     * @param _referral Referral address
     */
    event UserReferralSet(address indexed _user, address indexed _referral);

    /**
     * @notice Get the total trading fee
     * @return Total trading fee
     */
    function totalTradingFee() external view returns (uint256);

    /**
     * @notice Get the total pool creation fee
     * @return Total pool creation fee
     */
    function totalPoolCreationFee() external view returns (uint256);

    /**
     * @notice Get all the trading fee infos
     * @return Trading fee infos
     */
    function allTradingFeeInfos() external view returns (FeeInfo[] memory);

    /**
     * @notice Get all the pool creation fee infos
     * @return Pool creation fee infos
     */
    function allPoolCreationFeeInfos() external view returns (FeeInfo[] memory);

    /**
     * @notice Get the curve calculator
     * @param _curveType Curve type
     * @return Curve calculator
     */
    function curveCalculators(uint8 _curveType) external view returns (address);

    /**
     * @notice Get the deposit token info
     * @param _curveType Curve type
     * @param _depositToken Deposit token address
     * @return Deposit token info
     */
    function getDepositTokenInfo(
        uint8 _curveType,
        address _depositToken
    )
        external
        view
        returns (MemeDepositTokenInfo memory);

    /**
     * @notice Get the number of deposit tokens
     * @return Number of deposit tokens
     */
    function getDepositTokensLength() external view returns (uint256);

    /**
     * @notice Get the max creator buy amount percentage
     * @return Max creator buy amount percentage
     */
    function maxCreatorBuyAmountPercentage() external view returns (uint256);

    /**
     * @notice Get the token creator fee
     * @return Token creator fee
     */
    function tokenCreatorFee() external view returns (uint256);

    /**
     * @notice Set the max creator buy amount percentage
     * @param _maxCreatorBuyAmountPercentage Max creator buy amount percentage
     */
    function setMaxCreatorBuyAmountPercentage(uint256 _maxCreatorBuyAmountPercentage) external;

    /**
     * @notice Set the token creator fee
     * @param _tokenCreatorFee Token creator fee
     */
    function setTokenCreatorFee(uint256 _tokenCreatorFee) external;

    /**
     * @notice Set the curve calculator
     * @param _curveType Curve type
     * @param _curveCalculator Curve calculator address
     */
    function setCurveCalculator(uint8 _curveType, address _curveCalculator) external;

    /**
     * @notice Set the information for a specific deposit token
     * @param token Address of the deposit token
     * @param targetRaise The target raise amount for the token
     * @param initialPrice The initial price per token in deposit token
     * @param coefficient The leading coefficient for the bonding curve
     * @param totalTokensForBondingCurve The total tokens for the bonding curve
     * @param isSupported Whether the token is supported
     * @param curveType The type of curve
     */
    function setDepositTokenInfo(
        address token,
        uint256 targetRaise,
        uint256 initialPrice,
        uint256 coefficient,
        uint256 totalTokensForBondingCurve,
        uint256 initialX,
        uint256 initialY,
        bool isSupported,
        uint8 curveType
    )
        external;

    /**
     * @notice Update the letshype config
     * @param _letshypeConfig Letshype config address
     */
    function updateConfig(address _letshypeConfig) external;

    /**
     * @notice Set the referral for a user
     * @param _referral Referral address
     * @dev This function emits an event that is tracked by a subgraph to maintain referral relationships
     */
    function setUserReferral(address _referral) external;

    /**
     * @notice Quote the amount of deposit token required to buy _memeTokenAmount of MEME tokens
     * @param _memeToken Address of the MEME token
     * @param _memeTokenAmount Amount of MEME tokens to buy or sell
     * @return depositTokenAmount Amount of deposit token required to buy _memeTokenAmount of MEME tokens
     */
    function quoteBuyDepositTokenAmount(address _memeToken, uint256 _memeTokenAmount) external view returns (uint256);
}
