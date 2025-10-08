// SPDX-License-Identifier: GPL-3.0-or-later
pragma solidity 0.8.21;

import { ILaunchpadStorage } from "./ILaunchpadStorage.sol";

/**
 * @title ILetshypeLaunchpad
 * @notice Interface for the MEME token launchpad
 */
interface ILetshypeLaunchpad {

    /**
     * @notice Tags for the token created, MEME by default
     */
    enum Tags {
        Meme,
        AI,
        Defi,
        Games,
        Infra,
        DeSci,
        Social,
        Depin,
        Charity,
        Others
    }
    /**
     * @notice Structure to store launch creation parameters
     */
    struct LaunchCreationParams {
        string tokenName;
        string tokenSymbol;
        address depositToken;
        uint256 creatorBuyAmount;
        uint256 creatorBuyAmountNative;
        uint8 curveType;
        bytes32 salt;
        Tags tags;
        string tokenURI; // Token URI
        address referral;
    }

    /**
     * @notice Structure to store launch information
     */
    struct LaunchInfo {
        address memeToken; // MEME token address
        address memeTokenCreator; // Creator address
        address depositTokenAddress; // Token used for payment
        uint256 launchTimestamp; // Launch start time
        uint256 depositTokenAmountRaised; // Total amount raised so far after trading fees
        uint256 soldMemeTokenAmount; // Total tokens sold so far
        uint256 positionId; // Pair address once the meme is finalized
        uint8 curveType; // The type of curve
        ILaunchpadStorage.MemeDepositTokenInfo depositTokenInfo; // Deposit token info
        address curveCalculator; // Curve calculator address
        Tags tags; // Tags for the token created
        string tokenURI; // Token URI
    }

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
     * @notice Event emitted when a new launch is created
     * @param memeTokenAddress Address of the MEME token
     * @param memeTokenCreator Address of the launch creator
     * @param curveType The type of curve
     * @param depositTokenAddress Address of the deposit token
     * @param depositTokenAmountTarget Target amount to raise
     * @param initialMemeTokenPrice Initial price per token in deposit token
     * @param launchTimestamp Launch start time
     * @param totalTokens Total tokens for the launch
     * @param creatorMemeTokenBuyAmount Amount of MEME tokens from creator
     */
    event LaunchCreated(
        address indexed memeTokenAddress,
        address indexed memeTokenCreator,
        uint8 curveType,
        address indexed depositTokenAddress,
        uint256 depositTokenAmountTarget,
        uint256 initialMemeTokenPrice,
        uint256 virtualMemeToken,
        uint256 virtualDepositToken,
        uint256 launchTimestamp,
        uint256 totalTokens,
        uint256 creatorMemeTokenBuyAmount,
        uint256 creatorMemeTokenBuyAmountNative,
        address curveCalculator,
        Tags tags,
        string tokenURI
    );

    /**
     * @notice Event emitted when a user buys MEME tokens in a launch
     * @param memeToken Address of the MEME token
     * @param user Address of the participant
     * @param depositTokenAmount Amount of deposit token contributed
     * @param memeTokenAmountRec Amount of MEME tokens received
     */
    event MemeTokenBuy(
        address indexed memeToken, address indexed user, uint256 depositTokenAmount, uint256 memeTokenAmountRec, uint256 depositTokenAmountRealReserve, uint256 memeTokenAmountRealReserve
    );

    /**
     * @notice Event emitted when a user sells MEME tokens in a launch
     * @param memeToken Address of the MEME token
     * @param user Address of the participant
     * @param memeTokenAmount Amount of MEME tokens sold
     * @param depositTokenAmountRec Amount of deposit tokens received
     */
    event MemeTokenSell(
        address indexed memeToken, address indexed user, uint256 memeTokenAmount, uint256 depositTokenAmountRec, uint256 depositTokenAmountRealReserve, uint256 memeTokenAmountRealReserve
    );

    /**
     * @notice Event emitted when a launch is finalized
     * @param token Address of the MEME token
     * @param positionId position of the pool
     */
    event LaunchFinalized(address indexed token, uint256 indexed positionId);

    /**
     * @notice Event emitted when the pre-launch phase starts
     * @param token Address of the MEME token
     * @param totalRaised Total amount raised so far
     */
    event PreLaunchPhaseStarted(address indexed token, uint256 totalRaised);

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
    event CurveCalculatorSet(uint256 _curveType, address _curveCalculator);

    /**
     * @notice Get the total number of launches
     * @return Total launch count
     */
    function getLaunchCount() external view returns (uint256);

    /**
     * @notice Get launch info
     * @param _token Address of the MEME token
     * @return LaunchInfo Launch information
     */
    function getLaunchInfo(address _token) external view returns (LaunchInfo memory);

    /**
     * @notice Quote the amount of deposit token received upon selling, _memeTokenAmount of MEME tokens
     * @param _memeToken Address of the MEME token
     * @param _memeTokenAmount Amount of MEME tokens to buy or sell
     * @return depositTokenAmount Amount of deposit token received upon selling, _memeTokenAmount of MEME tokens
     */
    function quoteSellMemeTokenAmount(address _memeToken, uint256 _memeTokenAmount) external view returns (uint256);

    /**
     * @notice Quote the amount of MEME tokens received upon buying _depositTokenAmount of deposit token
     * @param _memeToken Address of the MEME token
     * @param _depositTokenAmount Amount of deposit token to buy or sell
     * @return memeTokenAmount Amount of MEME tokens received upon buying _depositTokenAmount of deposit token
     */
    function quoteBuyMemeTokenAmount(address _memeToken, uint256 _depositTokenAmount) external view returns (uint256);

    /**
     * @notice Quote the maximum amount of deposit token to buy and graduate the token
     * @param _memeToken Address of the MEME token
     * @return depositTokenAmount Amount of deposit token to buy and graduate the token
     */
    function quoteMaxDepositTokenInputAmount(address _memeToken) external view returns (uint256);

    /**
     * @notice Event emitted when the letshype config is updated
     * @param _letshypeConfig Address of the letshype config
     */
    event UpdatedLetshypeConfig(address _letshypeConfig);

    /**
     * @notice Event emitted when the referral is set
     * @param _user User address
     * @param _referral Referral address
     */
    event UserReferralSet(address indexed _user, address indexed _referral);

    /**
     * @notice Create a new token launch
     * @param params Launch creation parameters
     * @return tokenAddress Address of the newly created MEME token
     */
    function createLaunch(LaunchCreationParams memory params) external payable returns (address tokenAddress);

    // /**
    //  * @notice Buy MEME tokens in a token launch
    //  * @param _memeToken Address of the MEME token
    //  * @param _depositTokenAmount Amount of deposit token to contribute
    //  * @param _minReceivedMemeTokenAmount Minimum amount of Meme tokens to receive
    //  * @param _referral Address of the referral
    //  */
    // function buyMemeTokenWithoutPoolCreation(
    //     address _memeToken,
    //     uint256 _depositTokenAmount,
    //     uint256 _minReceivedMemeTokenAmount,
    //     address _referral
    // )
    //     external;

    // /**
    //  * @notice Buy MEME tokens in a token launch with native token
    //  * @param _memeToken Address of the MEME token
    //  * @param _minReceivedMemeTokenAmount Minimum amount of Meme tokens to receive
    //  * @param _referral Address of the referral
    //  */
    // function buyMemeTokenWithoutPoolCreationNative(
    //     address _memeToken,
    //     uint256 _minReceivedMemeTokenAmount,
    //     address _referral
    // )
    //     external
    //     payable;

    /**
     * @notice Buy MEME tokens in a token launch and also finalize the launch if the bonding curve is filled and the
     * extra deposit token is swapped for the meme token in pool created.
     * @param _memeToken Address of the MEME token
     * @param _depositTokenAmount Amount of deposit token to contribute
     * @param _minReceivedMemeTokenAmount Minimum amount of Meme tokens to receive
     * @param _referral Address of the referral
     */
    function buyMemeTokenWithPoolCreationAndSwap(
        address _memeToken,
        uint256 _depositTokenAmount,
        uint256 _minReceivedMemeTokenAmount,
        address _referral
    )
        external;

    /**
     * @notice Buy MEME tokens in a token launch with native token and also finalize the launch if the bonding curve is
     * filled and the
     * extra deposit token is swapped for the meme token in pool created.
     * @param _memeToken Address of the MEME token
     * @param _minReceivedMemeTokenAmount Minimum amount of Meme tokens to receive
     * @param _referral Address of the referral
     */
    function buyMemeTokenWithPoolCreationAndSwapNative(
        address _memeToken,
        uint256 _minReceivedMemeTokenAmount,
        address _referral
    )
        external
        payable;

    /**
     * @notice Sell MEME tokens in a token launch
     * @param _memeToken Address of the MEME token
     * @param _memeTokenAmount Amount of MEME tokens to sell
     * @param _minDepositTokenAmount Minimum amount of deposit token to receive
     * @param _referral Address of the referral
     */
    function sellMemeToken(address _memeToken, uint256 _memeTokenAmount, uint256 _minDepositTokenAmount, address _referral) external;

    /**
     * @notice Finalize token launches
     * @param _memeTokens Array of MEME token addresses
     */
    function finalizeLaunch(address[] calldata _memeTokens) external;

    /**
     * @notice Update the letshype config
     * @param _letshypeConfig Letshype config address
     */
    function updateConfig(address _letshypeConfig) external;

    // Custom error definitions
    error InsufficientMemeTokenBalance();
    error OnlyWETH();
}
