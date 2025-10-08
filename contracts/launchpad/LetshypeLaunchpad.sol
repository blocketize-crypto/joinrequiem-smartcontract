// SPDX-License-Identifier: GPL-3.0-or-later
pragma solidity 0.8.21;

import { UtilLib } from "../utils/UtilLib.sol";
import { MEMEToken } from "./MEMEToken.sol";
import { ILetshypeLaunchpad } from "./interfaces/ILetshypeLaunchpad.sol";
import { IMEMEToken } from "./interfaces/IMEMEToken.sol";
import { LaunchpadLibrary } from "./libraries/LaunchpadLibrary.sol";
import { LetshypeConstants } from "../utils/LetshypeConstants.sol";
import { ILetshypeConfig } from "../interfaces/ILetshypeConfig.sol";
import { IERC20 } from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import { SafeERC20 } from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import { Create2 } from "@openzeppelin/contracts/utils/Create2.sol";
import { PausableUpgradeable } from "@openzeppelin/contracts-upgradeable/security/PausableUpgradeable.sol";
import { ReentrancyGuardUpgradeable } from "@openzeppelin/contracts-upgradeable/security/ReentrancyGuardUpgradeable.sol";
import { ICurveCalculator } from "./interfaces/ICurveCalculator.sol";
import { ILaunchpadStorage } from "./interfaces/ILaunchpadStorage.sol";
import { IWHYPE } from "./interfaces/IWHYPE.sol";
import { RoleCheckerLib } from "../libraries/RoleCheckerLib.sol";

/**
 * @title LetshypeLaunchpad
 * @notice Manages the bonding phase for MEME tokens and handles liquidity pool creation
 * @dev Implements anti-sniping measures to protect new token launches
 */
contract LetshypeLaunchpad is ILetshypeLaunchpad, ReentrancyGuardUpgradeable, PausableUpgradeable {
    using SafeERC20 for IERC20;

    uint256 private constant NO_MINIMUM_AMOUNT = 0;

    // launchpad storage variables
    ILaunchpadStorage public launchpadStorage;

    // native token wrapper
    IWHYPE public wNative;

    ILetshypeConfig public letshypeConfig;

    // Mapping of token address to launch info
    mapping(address => LaunchInfo) public launches;

    // Array of all tokens launched through this contract
    address[] public allLaunches;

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
    function initialize(address _letshypeConfig, address _launchpadStorage, address _wNative) external initializer {
        UtilLib.checkNonZeroAddress(_letshypeConfig);

        __ReentrancyGuard_init();
        __Pausable_init();

        wNative = IWHYPE(_wNative);
        letshypeConfig = ILetshypeConfig(_letshypeConfig);
        launchpadStorage = ILaunchpadStorage(_launchpadStorage);

        emit UpdatedLetshypeConfig(_letshypeConfig);
    }

    receive() external payable {
        if (msg.sender != address(wNative)) revert OnlyWETH();
    }

    /**
     * @notice Get the total number of launches
     * @return Total launch count
     */
    function getLaunchCount() external view returns (uint256) {
        return allLaunches.length;
    }

    /**
     * @notice Get launch info
     * @param _token Address of the MEME token
     * @return LaunchInfo Launch information
     */
    function getLaunchInfo(address _token) external view returns (LaunchInfo memory) {
        return launches[_token];
    }

    /**
     * @notice Quote the amount of deposit tokens needed to buy or received upon selling, _amount of MEME tokens
     * @param _memeToken Address of the MEME token
     * @param _memeTokenAmount Amount of MEME tokens to buy or sell. The step size is 10^18. so, it should be a multiple
     * of 10^18.
     * @return depositTokenAmountRecAfterFee Amount of deposit tokens received after fees
     */
    function quoteSellMemeTokenAmount(
        address _memeToken,
        uint256 _memeTokenAmount
    )
        public
        view
        returns (uint256 depositTokenAmountRecAfterFee)
    {
        LaunchInfo memory launchInfo = launches[_memeToken];

        uint256 depositTokenAmountRecBeforeFee =
            ICurveCalculator(launchInfo.curveCalculator).calculateSellQuote(launchInfo, _memeTokenAmount);
        depositTokenAmountRecAfterFee = LaunchpadLibrary.afterFee(
            depositTokenAmountRecBeforeFee, ILaunchpadStorage(launchpadStorage).totalTradingFee()
        );
    }

    /**
     * @notice Quote the amount of MEME tokens needed to buy or received upon selling, _amount of deposit tokens
     * @param _memeToken Address of the MEME token
     * @param _depositTokenAmount Amount of deposit tokens to buy or sell. The step size is 10^18. so, it should be a
     * multiple of 10^18.
     * @return memeTokenAmount Amount of MEME tokens needed to buy or received upon selling, _amount of deposit tokens
     */
    function quoteBuyMemeTokenAmount(
        address _memeToken,
        uint256 _depositTokenAmount
    )
        public
        view
        returns (uint256 memeTokenAmount)
    {
        LaunchInfo memory launchInfo = launches[_memeToken];

        return ICurveCalculator(launchInfo.curveCalculator).calculateBuyMEMETokenQuote(
            launchInfo, _depositTokenAmount, ILaunchpadStorage(launchpadStorage).totalTradingFee()
        );
    }

    /**
     * @notice Quote the maximum amount of deposit token that can be inputted into the bonding curve
     * @param _memeToken Address of the MEME token
     * @return remainingDepositTokenAmountBeforeFee Maximum amount of deposit token that can be inputted into the
     * bonding curve
     */
    function quoteMaxDepositTokenInputAmount(address _memeToken) public view returns (uint256) {
        LaunchInfo memory launchInfo = launches[_memeToken];

        uint256 remainingDepositTokenAmountAfterFee =
            launchInfo.depositTokenInfo.depositTokenAmountTarget - launchInfo.depositTokenAmountRaised;
        uint256 remainingDepositTokenAmountBeforeFee = LaunchpadLibrary.beforeFee(
            remainingDepositTokenAmountAfterFee, ILaunchpadStorage(launchpadStorage).totalTradingFee()
        );

        return remainingDepositTokenAmountBeforeFee;
    }

    /**
     * @notice Create a new token launch
     * @param _params Launch creation parameters
     * @return memeTokenAddress Address of the newly created MEME token
     */
    function createLaunch(LaunchCreationParams memory _params)
        external
        payable
        nonReentrant
        whenNotPaused
        returns (address memeTokenAddress)
    {
        address curveCalculator = ILaunchpadStorage(launchpadStorage).curveCalculators(_params.curveType);
        uint256 maxCreatorBuyAmountPercentage = ILaunchpadStorage(launchpadStorage).maxCreatorBuyAmountPercentage();

        LaunchpadLibrary.createLaunchPreChecks(
            _params,
            curveCalculator,
            ILaunchpadStorage(launchpadStorage).getDepositTokenInfo(_params.curveType, _params.depositToken),
            maxCreatorBuyAmountPercentage
        );

        // memeTokenAddress = address(new MEMEToken(_params.tokenName, _params.tokenSymbol));
        memeTokenAddress = Create2.deploy(
            0,
            _params.salt,
            abi.encodePacked(type(MEMEToken).creationCode, abi.encode(_params.tokenName, _params.tokenSymbol))
        );

        LaunchInfo storage launchInfo = launches[memeTokenAddress];
        launchInfo.memeToken = memeTokenAddress;
        launchInfo.memeTokenCreator = msg.sender;
        launchInfo.curveType = _params.curveType;
        launchInfo.depositTokenAddress = _params.depositToken;
        launchInfo.launchTimestamp = block.timestamp;
        launchInfo.depositTokenAmountRaised = 0;
        launchInfo.soldMemeTokenAmount = 0;
        launchInfo.positionId = 0;
        launchInfo.depositTokenInfo =
            ILaunchpadStorage(launchpadStorage).getDepositTokenInfo(_params.curveType, _params.depositToken);
        launchInfo.curveCalculator = curveCalculator;
        launchInfo.tags = _params.tags;
        launchInfo.tokenURI = _params.tokenURI;

        allLaunches.push(memeTokenAddress);

        emit UserReferralSet(msg.sender, _params.referral);

        emit LaunchCreated(
            memeTokenAddress,
            msg.sender,
            _params.curveType,
            _params.depositToken,
            launchInfo.depositTokenInfo.depositTokenAmountTarget,
            launchInfo.depositTokenInfo.initialMemeTokenPrice,
            launchInfo.depositTokenInfo.initialX,
            launchInfo.depositTokenInfo.initialY,
            block.timestamp,
            MEMEToken(memeTokenAddress).totalSupply(),
            _params.creatorBuyAmount,
            _params.creatorBuyAmountNative,
            launchInfo.curveCalculator,
            launchInfo.tags,
            launchInfo.tokenURI
        );

        if (_params.creatorBuyAmountNative > 0) {
            LaunchpadLibrary.buyMemeTokenPreChecksNative(launchInfo, address(wNative), msg.value);

            uint256 wrappedNativeAmount = LaunchpadLibrary.wrapNative(wNative, msg.value);
            _buyMemeToken(launchInfo, wrappedNativeAmount, NO_MINIMUM_AMOUNT, true, _params.referral);
        } else if (_params.creatorBuyAmount > 0) {
            _buyMemeToken(launchInfo, _params.creatorBuyAmount, NO_MINIMUM_AMOUNT, false, _params.referral);
        }
    }

    // /**
    //  * @notice Buy MEME tokens in a token launch
    //  * @param _memeToken Address of the MEME token
    //  * @param _depositTokenAmount Amount of deposit token to contribute
    //  * @param _minReceivedMemeTokenAmount Minimum amount of Meme tokens to receive
    //  */
    // function buyMemeTokenWithoutPoolCreation(
    //     address _memeToken,
    //     uint256 _depositTokenAmount,
    //     uint256 _minReceivedMemeTokenAmount,
    //     address _referral
    // )
    //     external
    //     nonReentrant
    //     whenNotPaused
    // {
    //     LaunchInfo storage launchInfo = launches[_memeToken];
    //     LaunchpadLibrary.tradePreChecks(launchInfo, _memeToken, _depositTokenAmount);

    //     _buyMemeToken(launchInfo, _depositTokenAmount, _minReceivedMemeTokenAmount, false, _referral);
    // }

    // function buyMemeTokenWithoutPoolCreationNative(
    //     address _memeToken,
    //     uint256 _minReceivedMemeTokenAmount,
    //     address _referral
    // )
    //     external
    //     payable
    //     nonReentrant
    //     whenNotPaused
    // {
    //     LaunchInfo storage launchInfo = launches[_memeToken];
    //     LaunchpadLibrary.buyMemeTokenPreChecksNative(launchInfo, address(wNative), msg.value);
    //     LaunchpadLibrary.tradePreChecks(launchInfo, _memeToken, msg.value);

    //     uint256 wrappedNativeAmount = LaunchpadLibrary.wrapNative(wNative, msg.value);
    //     _buyMemeToken(launchInfo, wrappedNativeAmount, _minReceivedMemeTokenAmount, true, _referral);
    // }

    // /**
    //  * @notice Buy MEME tokens in a token launch and also finalize the launch if the bonding curve is filled and the
    //  * extra deposit token is swapped for the meme token in pool created.
    //  * @param _memeToken Address of the MEME token
    //  * @param _depositTokenAmount Amount of deposit token to contribute before fees
    //  * @param _minReceivedMemeTokenAmount Minimum amount of Meme tokens to receive
    //  */
    function buyMemeTokenWithPoolCreationAndSwap(
        address _memeToken,
        uint256 _depositTokenAmount,
        uint256 _minReceivedMemeTokenAmount,
        address _referral
    )
        external
        nonReentrant
        whenNotPaused
    {
        LaunchInfo storage launchInfo = launches[_memeToken];
        LaunchpadLibrary.tradePreChecks(launchInfo, _memeToken, _depositTokenAmount);

        _buyMemeTokenWithPoolCreationAndSwap(launchInfo, _depositTokenAmount, _minReceivedMemeTokenAmount, false, _referral);
    }

    function buyMemeTokenWithPoolCreationAndSwapNative(
        address _memeToken,
        uint256 _minReceivedMemeTokenAmount,
        address _referral
    )
        external
        payable
        nonReentrant
        whenNotPaused
    {
        LaunchInfo storage launchInfo = launches[_memeToken];
        LaunchpadLibrary.buyMemeTokenPreChecksNative(launchInfo, address(wNative), msg.value);
        LaunchpadLibrary.tradePreChecks(launchInfo, _memeToken, msg.value);

        uint256 wrappedNativeAmount = LaunchpadLibrary.wrapNative(wNative, msg.value);
        _buyMemeTokenWithPoolCreationAndSwap(launchInfo, wrappedNativeAmount, _minReceivedMemeTokenAmount, true, _referral);
    }

    /**
     * @notice Sell MEME tokens in a token launch
     * @param _memeToken Address of the MEME token
     * @param _memeTokenAmount Amount of Meme tokens to sell
     * @param _minDepositTokenAmount Minimum amount of deposit token to receive
     */
    function sellMemeToken(
        address _memeToken,
        uint256 _memeTokenAmount,
        uint256 _minDepositTokenAmount,
        address _referral
    )
        external
        nonReentrant
        whenNotPaused
    {
        LaunchInfo storage launchInfo = launches[_memeToken];
        LaunchpadLibrary.tradePreChecks(launchInfo, _memeToken, _memeTokenAmount);
        if (_memeTokenAmount > launchInfo.soldMemeTokenAmount) {
            revert InsufficientMemeTokenBalance();
        }

        _sellMemeToken(launchInfo, _memeTokenAmount, _minDepositTokenAmount, _referral);
    }

    function collectFees(
        address _memeToken
    ) external nonReentrant returns (uint256 amount0, uint256 amount1) {
        LaunchInfo storage launchInfo = launches[_memeToken];
        require(
            launchInfo.memeTokenCreator == msg.sender,
            "Only creator can collect fees"
        );

        uint256 positionId = launchInfo.positionId;
        require(positionId != 0, "No position found");

        (uint256 collected0, uint256 collected1) = LaunchpadLibrary._collectFees(
            launchInfo,
            letshypeConfig.getAddress(LetshypeConstants.LETSHYPE_POSITION_MANAGER),
            positionId,
            msg.sender,
            ILaunchpadStorage(launchpadStorage).allPoolCreationFeeInfos(),
            wNative
        );
        return (collected0, collected1);
    }

    /**
     * @notice Internal function to finalize a launch and create liquidity pool
     * @param _memeTokens Addresses of the MEME token
     */
    function finalizeLaunch(address[] calldata _memeTokens) external nonReentrant whenNotPaused {
        RoleCheckerLib.onlyAllowedBot(address(letshypeConfig));
        for (uint256 i = 0; i < _memeTokens.length; i++) {
            _finalizeLaunch(_memeTokens[i]);
        }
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

    function updateConfig(address _letshypeConfig) external {
        UtilLib.checkNonZeroAddress(_letshypeConfig);
        RoleCheckerLib.onlyDefaultAdmin(address(letshypeConfig));
        letshypeConfig = ILetshypeConfig(_letshypeConfig);
        emit UpdatedLetshypeConfig(_letshypeConfig);
    }
    
    // This will also redeict creator fee to the new creator 
    function _buyMemeToken(
        ILetshypeLaunchpad.LaunchInfo storage launchInfo,
        uint256 _depositTokenAmountBeforeFee,
        uint256 _minReceivedMemeTokenAmount,
        bool _isNative,
        address _referral
    )
        internal
    {
        uint256 memeTokenAmount = LaunchpadLibrary.buyMemeToken(
            launchInfo,
            _depositTokenAmountBeforeFee,
            _minReceivedMemeTokenAmount,
            ILaunchpadStorage(launchpadStorage).totalTradingFee(),
            ILaunchpadStorage(launchpadStorage).tokenCreatorFee(),
            ILaunchpadStorage(launchpadStorage).allTradingFeeInfos(),
            _isNative,
            wNative
        );

        emit UserReferralSet(msg.sender, _referral);

        emit MemeTokenBuy(launchInfo.memeToken, msg.sender, _depositTokenAmountBeforeFee, memeTokenAmount, launchInfo.depositTokenAmountRaised,  MEMEToken(launchInfo.memeToken).totalSupply() - launchInfo.soldMemeTokenAmount);

        if (launchInfo.depositTokenAmountRaised >= launchInfo.depositTokenInfo.depositTokenAmountTarget) {
            MEMEToken(launchInfo.memeToken).setMode(IMEMEToken.TransferMode.Restricted); // Set token to restricted mode
            emit PreLaunchPhaseStarted(launchInfo.memeToken, launchInfo.depositTokenAmountRaised);
        }
    }

    function _buyMemeTokenWithPoolCreationAndSwap(
        ILetshypeLaunchpad.LaunchInfo storage launchInfo,
        uint256 _depositTokenAmount,
        uint256 _minReceivedMemeTokenAmount,
        bool _isNative,
        address _referral
    )
        internal
    {
        uint256 purchaseInBondingCurve = quoteMaxDepositTokenInputAmount(launchInfo.memeToken);
        uint256 purchaseInGraduatePool;
        if (_depositTokenAmount > purchaseInBondingCurve) {
            purchaseInGraduatePool = _depositTokenAmount - purchaseInBondingCurve;
        } else {
            purchaseInBondingCurve = _depositTokenAmount;
        }

        _buyMemeToken(launchInfo, purchaseInBondingCurve, _minReceivedMemeTokenAmount, _isNative, _referral);

        if (launchInfo.depositTokenAmountRaised >= launchInfo.depositTokenInfo.depositTokenAmountTarget) {
            _finalizeLaunch(launchInfo.memeToken);

            if (purchaseInGraduatePool > 0) {
                LaunchpadLibrary._executeSwapAndDistribute(
                    launchInfo,
                    letshypeConfig.getAddress(LetshypeConstants.LETSHYPE_ROUTER),
                    purchaseInGraduatePool,
                    msg.sender,
                    _isNative
                );
            }
        }
    }

    function _sellMemeToken(
        ILetshypeLaunchpad.LaunchInfo storage launchInfo,
        uint256 _memeTokenAmount,
        uint256 _minDepositTokenAmount,
        address _referral
    )
        internal
    {
        uint256 depositTokenAmountRecAfterFee = LaunchpadLibrary.sellMemeToken(
            launchInfo,
            _memeTokenAmount,
            _minDepositTokenAmount,
            ILaunchpadStorage(launchpadStorage).totalTradingFee(),
            ILaunchpadStorage(launchpadStorage).tokenCreatorFee(),
            ILaunchpadStorage(launchpadStorage).allTradingFeeInfos(),
            wNative
        );

        emit UserReferralSet(msg.sender, _referral);

        emit MemeTokenSell(launchInfo.memeToken, msg.sender, _memeTokenAmount, depositTokenAmountRecAfterFee, launchInfo.depositTokenAmountRaised,  MEMEToken(launchInfo.memeToken).totalSupply() - launchInfo.soldMemeTokenAmount);
    }

    function _finalizeLaunch(address _memeToken) internal {
        LaunchInfo storage launchInfo = launches[_memeToken];

        LaunchpadLibrary.finalizeLaunch(
            _memeToken,
            launchInfo,
            letshypeConfig.getAddress(LetshypeConstants.LETSHYPE_POSITION_MANAGER),
            ILaunchpadStorage(launchpadStorage).allPoolCreationFeeInfos()
        );

        emit LaunchFinalized(_memeToken, launchInfo.positionId);
    }
}
