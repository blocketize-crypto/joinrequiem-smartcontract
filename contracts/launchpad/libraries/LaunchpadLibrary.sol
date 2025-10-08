// SPDX-License-Identifier: GPL-3.0-or-later
pragma solidity 0.8.21;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

import {IWHYPE} from "../interfaces/IWHYPE.sol";
import {MEMEToken} from "../MEMEToken.sol";
import {IMEMEToken} from "../interfaces/IMEMEToken.sol";
import {ILetshypeLaunchpad} from "../interfaces/ILetshypeLaunchpad.sol";
import {ICurveCalculator} from "../interfaces/ICurveCalculator.sol";
import {ILaunchpadStorage} from "../interfaces/ILaunchpadStorage.sol";

import {LetshypeConstants} from "../../utils/LetshypeConstants.sol";
import {ISwapRouter} from "../../memedex/interfaces/ISwapRouter.sol";
import {INonfungiblePositionManager} from "../../memedex/interfaces/INonfungiblePositionManager.sol";
import {ILetshypeConfig} from "../../interfaces/ILetshypeConfig.sol";

library LaunchpadLibrary {
    using SafeERC20 for IERC20;

    uint256 private constant NO_MINIMUM_AMOUNT = 0;
    uint256 private constant ACCEPTABLE_SHORTFALL = 1 ether;

    uint8 public constant CURVE_TYPE_LINEAR = 0;
    uint8 public constant CURVE_TYPE_CUBIC = 1;
    uint8 public constant CURVE_TYPE_UNIV2 = 2;

    error StartTimeMustBeInFuture();
    error UnsupportedDepositToken();
    error LaunchNotFound();
    error LaunchNotStarted();
    error AlreadyFinalized();
    error NotFulfilled();
    error AmountMustBeGreaterThanZero();
    error InvalidTokenNameOrSymbol();
    error TokenNameOrSymbolTooLong();
    error FinalizationPending();
    error LaunchAlreadyFinalized();
    error DepositTokenNotWHYPE();
    error MinReceivedMemeTokenAmountNotMet();
    error MinDepositTokenAmountNotMet();
    error RouterNotSet();
    error FactoryNotSet();
    error MaxCreatorBuyAmountExceeded();
    error CurveCalculatorNotSet();
    error NativeTransferFailed();
    error InvalidTokenURI();

    event LiquidityPoolCreated(
        address indexed token,
        uint256 tokenAmount,
        uint256 depositAmount,
        uint256 lpTokenAmount
    );
    event ExtraDepositTokenSwappedForMemeToken(
        address _memeToken,
        uint256 _depositTokenAmount,
        uint256 _memeTokenAmount
    );
    event CollectFee(
        address indexed to, uint256 amount
    );

    event CreatorUpdated(address indexed _memeToken, address indexed _creator);

    /**
     * @notice Pre-checks for creating a launch
     * @param params The launch creation parameters
     * @param curveCalculator The curve calculator address
     * @param depositTokenInfo The deposit token information
     * @param maxCreatorBuyAmountPercentage The maximum creator buy amount percentage
     */
    function createLaunchPreChecks(
        ILetshypeLaunchpad.LaunchCreationParams memory params,
        address curveCalculator,
        ILaunchpadStorage.MemeDepositTokenInfo memory depositTokenInfo,
        uint256 maxCreatorBuyAmountPercentage
    ) external view {
        if (
            bytes(params.tokenName).length == 0 ||
            bytes(params.tokenSymbol).length == 0
        ) {
            revert InvalidTokenNameOrSymbol();
        }
        if (
            bytes(params.tokenName).length > 32 ||
            bytes(params.tokenSymbol).length > 32
        ) {
            revert TokenNameOrSymbolTooLong();
        }
        if (!depositTokenInfo.isSupported) {
            revert UnsupportedDepositToken();
        }
        if (curveCalculator == address(0)) {
            revert CurveCalculatorNotSet();
        }
        if (bytes(params.tokenURI).length == 0) {
            revert InvalidTokenURI();
        }
        uint256 maxCreatorBuyAmount = (depositTokenInfo
            .depositTokenAmountTarget * maxCreatorBuyAmountPercentage) /
            LetshypeConstants.DENOMINATOR;
        if (
            params.creatorBuyAmount + params.creatorBuyAmountNative >
            maxCreatorBuyAmount
        ) {
            revert MaxCreatorBuyAmountExceeded();
        }
    }

    /**
     * @notice Pre-checks for finalizing a launch
     * @param launchInfo The launch info
     * @param _memeToken The meme token address
     */
    function finalizeLaunchPreChecks(
        ILetshypeLaunchpad.LaunchInfo memory launchInfo,
        address _memeToken
    ) internal view {
        if (launchInfo.memeToken != _memeToken) {
            revert LaunchNotFound();
        }
        if (block.timestamp < launchInfo.launchTimestamp) {
            revert LaunchNotStarted();
        }
        if (launchInfo.positionId != 0) {
            revert AlreadyFinalized();
        }
        if (
            launchInfo.depositTokenAmountRaised + ACCEPTABLE_SHORTFALL <
            launchInfo.depositTokenInfo.depositTokenAmountTarget
        ) {
            revert NotFulfilled();
        }
    }

    /**
     * @notice Pre-checks for buy/sell meme token
     * @param launchInfo The launch info
     * @param _memeToken The meme token address
     * @param _tradeAmount The trade amount
     */
    function tradePreChecks(
        ILetshypeLaunchpad.LaunchInfo memory launchInfo,
        address _memeToken,
        uint256 _tradeAmount
    ) external view {
        if (launchInfo.memeToken != _memeToken) {
            revert LaunchNotFound();
        }
        if (block.timestamp < launchInfo.launchTimestamp) {
            revert LaunchNotStarted();
        }
        if (launchInfo.positionId != 0) {
            revert LaunchAlreadyFinalized();
        }
        if (
            launchInfo.depositTokenAmountRaised >=
            launchInfo.depositTokenInfo.depositTokenAmountTarget
        ) {
            revert FinalizationPending();
        }
        if (_tradeAmount == 0) {
            revert AmountMustBeGreaterThanZero();
        }
    }

    /**
     * @notice Pre-checks for buying meme token with native token
     * @param launchInfo The launch info
     * @param _nativeAmount The native token amount
     */
    function buyMemeTokenPreChecksNative(
        ILetshypeLaunchpad.LaunchInfo memory launchInfo,
        address _wNative,
        uint256 _nativeAmount
    ) external pure {
        if (launchInfo.depositTokenAddress != address(_wNative)) {
            revert DepositTokenNotWHYPE();
        }
        if (_nativeAmount == 0) {
            revert AmountMustBeGreaterThanZero();
        }
    }

    /**
     * @notice Transfer trading fees
     * @param launchInfo The launch info
     * @param _depositTokenAmount The deposit token amount
     * @param _tokenCreatorFeePercent The token creator fee percentage
     * @param _feeInfos The fee infos
     */
    function transferTradingFees(
        ILetshypeLaunchpad.LaunchInfo memory launchInfo,
        uint256 _depositTokenAmount,
        uint256 _tokenCreatorFeePercent,
        ILaunchpadStorage.FeeInfo[] memory _feeInfos,
        IWHYPE _wNative
    ) internal returns (uint256 totalFeeAmount) {
        uint256 tokenCreatorFeeAmount = (_tokenCreatorFeePercent *
            _depositTokenAmount) / LetshypeConstants.DENOMINATOR;
        if (tokenCreatorFeeAmount > 0) {
            if (launchInfo.depositTokenAddress == address(_wNative)) {
                uint256 nativeAmount = unwrapWNative(
                    _wNative,
                    tokenCreatorFeeAmount
                );
                safeTransferNative(launchInfo.memeTokenCreator, nativeAmount);
            } else {
                IERC20(launchInfo.depositTokenAddress).safeTransfer(
                    launchInfo.memeTokenCreator,
                    tokenCreatorFeeAmount
                );
            }
            emit CollectFee(launchInfo.memeTokenCreator, tokenCreatorFeeAmount);
            totalFeeAmount += tokenCreatorFeeAmount;
        }

        for (uint256 i = 0; i < _feeInfos.length; i++) {
            uint256 feeAmount = (_feeInfos[i].feePercent *
                _depositTokenAmount) / LetshypeConstants.DENOMINATOR;
            if (feeAmount > 0) {
                if (launchInfo.depositTokenAddress == address(_wNative)) {
                    uint256 nativeAmount = unwrapWNative(_wNative, feeAmount);
                    safeTransferNative(_feeInfos[i].feeDestination, nativeAmount);
                } else {
                    IERC20(launchInfo.depositTokenAddress).safeTransfer(
                        _feeInfos[i].feeDestination,
                        feeAmount
                    );
                }
                emit CollectFee(_feeInfos[i].feeDestination, feeAmount);
                totalFeeAmount += feeAmount;
            }
        }
    }

    /**
     * @notice Buy meme token
     * @param launchInfo The launch info
     * @param _depositTokenAmountBeforeFee The deposit token amount before fee
     * @param _minReceivedMemeTokenAmount The minimum received meme token amount
     * @param _totalTradingFee The total trading fee
     * @param _tokenCreatorFee The token creator fee
     * @param _feeInfos The fee infos
     * @return memeTokenAmount The amount of meme token received
     */
    function buyMemeToken(
        ILetshypeLaunchpad.LaunchInfo storage launchInfo,
        uint256 _depositTokenAmountBeforeFee,
        uint256 _minReceivedMemeTokenAmount,
        uint256 _totalTradingFee,
        uint256 _tokenCreatorFee,
        ILaunchpadStorage.FeeInfo[] memory _feeInfos,
        bool _isNative,
        IWHYPE _wNative
    ) external returns (uint256) {
        uint256 memeTokenAmount = ICurveCalculator(launchInfo.curveCalculator)
            .calculateBuyMEMETokenQuote(
                launchInfo,
                _depositTokenAmountBeforeFee,
                _totalTradingFee
            );
        if (memeTokenAmount < _minReceivedMemeTokenAmount) {
            revert MinReceivedMemeTokenAmountNotMet();
        }

        launchInfo.depositTokenAmountRaised += afterFee(
            _depositTokenAmountBeforeFee,
            _totalTradingFee
        );
        launchInfo.soldMemeTokenAmount += memeTokenAmount;

        if (!_isNative) {
            IERC20(launchInfo.depositTokenAddress).safeTransferFrom(
                msg.sender,
                address(this),
                _depositTokenAmountBeforeFee
            );
        }
        IERC20(launchInfo.memeToken).safeTransfer(msg.sender, memeTokenAmount);

        transferTradingFees(
            launchInfo,
            _depositTokenAmountBeforeFee,
            _tokenCreatorFee,
            _feeInfos,
            _wNative
        );

        return memeTokenAmount;
    }

    /**
     * @notice Sell meme token
     * @param launchInfo The launch info
     * @param _memeTokenAmount The amount of meme token to sell
     * @param _minDepositTokenAmount The minimum received deposit token amount
     * @param _totalTradingFee The total trading fee
     * @param _tokenCreatorFee The token creator fee
     * @param _feeInfos The fee infos
     * @return depositTokenAmountRecAfterFee The amount of deposit token received after fee
     */
    function sellMemeToken(
        ILetshypeLaunchpad.LaunchInfo storage launchInfo,
        uint256 _memeTokenAmount,
        uint256 _minDepositTokenAmount,
        uint256 _totalTradingFee,
        uint256 _tokenCreatorFee,
        ILaunchpadStorage.FeeInfo[] memory _feeInfos,
        IWHYPE _wNative
    ) external returns (uint256) {
        uint256 depositTokenAmountRecBeforeFee = ICurveCalculator(
            launchInfo.curveCalculator
        ).calculateSellQuote(launchInfo, _memeTokenAmount);
        uint256 depositTokenAmountRecAfterFee = afterFee(
            depositTokenAmountRecBeforeFee,
            _totalTradingFee
        );

        if (depositTokenAmountRecAfterFee < _minDepositTokenAmount) {
            revert MinDepositTokenAmountNotMet();
        }
        launchInfo.depositTokenAmountRaised -= depositTokenAmountRecBeforeFee;
        launchInfo.soldMemeTokenAmount -= _memeTokenAmount;

        // We're charging the fees based on the deposit token amount before fee
        transferTradingFees(
            launchInfo,
            depositTokenAmountRecBeforeFee,
            _tokenCreatorFee,
            _feeInfos,
            _wNative
        );
        IERC20(launchInfo.memeToken).safeTransferFrom(
            msg.sender,
            address(this),
            _memeTokenAmount
        );
        if (launchInfo.depositTokenAddress == address(_wNative)) {
            uint256 nativeAmount = unwrapWNative(
                _wNative,
                depositTokenAmountRecAfterFee
            );
            safeTransferNative(msg.sender, nativeAmount);
        } else {
            IERC20(launchInfo.depositTokenAddress).safeTransfer(
                msg.sender,
                depositTokenAmountRecAfterFee
            );
        }

        return depositTokenAmountRecAfterFee;
    }

    /**
     * @notice Finalize a launch
     * @param launchInfo The launch info
     * @param _positionManager The letshype position manager address
     * @param _poolCreationFeeInfos The pool creation fee infos
     */
    function finalizeLaunch(
        address _memeToken,
        ILetshypeLaunchpad.LaunchInfo storage launchInfo,
        address _positionManager,
        ILaunchpadStorage.FeeInfo[] memory _poolCreationFeeInfos
    ) external {
        finalizeLaunchPreChecks(launchInfo, _memeToken);

        if (_positionManager == address(0)) {
            revert RouterNotSet();
        }

        MEMEToken(launchInfo.memeToken).setMode(IMEMEToken.TransferMode.Normal);
        MEMEToken(launchInfo.memeToken).renounceOwnership();

        launchInfo.positionId = createPoolAndAddLiquidity(
            launchInfo,
            _positionManager,
            _poolCreationFeeInfos
        );
    }

    /**
     * @notice Swap extra deposit token for meme token
     * @param launchInfo The launch info
     * @param _letshypeRouter The letshype router address
     * @param _depositTokenAmount The deposit token amount
     * @param _recipient The recipient address
     */
    function _executeSwapAndDistribute(
        ILetshypeLaunchpad.LaunchInfo memory launchInfo,
        address _letshypeRouter,
        uint256 _depositTokenAmount,
        address _recipient,
        bool _isNative
    ) internal {
        if (!_isNative) {
            IERC20(launchInfo.depositTokenAddress).safeTransferFrom(
                msg.sender,
                address(this),
                _depositTokenAmount
            );
        }

        IERC20(launchInfo.depositTokenAddress).safeApprove(
            _letshypeRouter,
            _depositTokenAmount
        );

        ISwapRouter(_letshypeRouter).exactInputSingle(
            ISwapRouter.ExactInputSingleParams({
                tokenIn: launchInfo.depositTokenAddress,
                tokenOut: launchInfo.memeToken,
                fee: 10000,
                recipient: address(this),
                amountIn: _depositTokenAmount,
                amountOutMinimum: 0,
                sqrtPriceLimitX96: 0
            })
        );

        uint256 tokensReceived = IERC20(launchInfo.memeToken).balanceOf(
            address(this)
        );
        if (tokensReceived > 0) {
            IERC20(launchInfo.memeToken).safeTransfer(
                _recipient,
                tokensReceived
            );
        }

        emit ExtraDepositTokenSwappedForMemeToken(
            launchInfo.memeToken,
            _depositTokenAmount,
            tokensReceived
        );
    }

    function _calculatePoolParams(
        address tokenA,
        address tokenB,
        uint256 tokensForLiquidity,
        uint256 wethBalance
    )
        internal
        pure
        returns (address token0, address token1, uint160 sqrtPriceX96)
    {
        bool tokenAIsToken0 = tokenA < tokenB;
        token0 = tokenAIsToken0 ? tokenA : tokenB;
        token1 = tokenAIsToken0 ? tokenB : tokenA;

        if (tokenAIsToken0) {
            uint256 ratioX192 = (wethBalance << 192) / tokensForLiquidity;
            sqrtPriceX96 = uint160(sqrt(ratioX192));
        } else {
            uint256 ratioX192 = (tokensForLiquidity << 192) / wethBalance;
            sqrtPriceX96 = uint160(sqrt(ratioX192));
        }
    }

    /**
     * @notice Create a pool and add liquidity
     * @param launchInfo The launch info
     * @param _positionManager The letshype positon manager address
     * @param _feeInfos The fee infos
     */
    function createPoolAndAddLiquidity(
        ILetshypeLaunchpad.LaunchInfo memory launchInfo,
        address _positionManager,
        ILaunchpadStorage.FeeInfo[] memory _feeInfos
    ) internal returns (uint256 positionId) {
        uint256 totalFeeAmount = 0;
        for (uint256 i = 0; i < _feeInfos.length; i++) {
            uint256 feeAmount = (_feeInfos[i].feePercent *
                launchInfo.depositTokenAmountRaised) /
                LetshypeConstants.DENOMINATOR;
            if (feeAmount > 0) {
                IERC20(launchInfo.depositTokenAddress).safeTransfer(
                    _feeInfos[i].feeDestination,
                    feeAmount
                );
                totalFeeAmount += feeAmount;
            }
        }
        uint256 depositTokenAmount = launchInfo.depositTokenAmountRaised -
            totalFeeAmount;
        IERC20(launchInfo.depositTokenAddress).safeApprove(
            _positionManager,
            depositTokenAmount
        );

        uint256 memeTokenAmount = IERC20(launchInfo.memeToken).balanceOf(
            address(this)
        );
        IERC20(launchInfo.memeToken).safeApprove(
            _positionManager,
            memeTokenAmount
        );

        (
            address token0,
            address token1,
            uint160 sqrtPriceX96
        ) = _calculatePoolParams(
                launchInfo.memeToken,
                launchInfo.depositTokenAddress,
                memeTokenAmount,
                depositTokenAmount
            );

        bool tokenAIsToken0 = launchInfo.memeToken <
            launchInfo.depositTokenAddress;

        INonfungiblePositionManager(_positionManager)
            .createAndInitializePoolIfNecessary(
                token0,
                token1,
                10000,
                sqrtPriceX96
            );

        uint256 amount0Desired = tokenAIsToken0
            ? memeTokenAmount
            : depositTokenAmount;
        uint256 amount1Desired = tokenAIsToken0
            ? depositTokenAmount
            : memeTokenAmount;

        (
            uint256 tokenId,
            uint128 liquidityTokens,
            ,

        ) = INonfungiblePositionManager(_positionManager).mint(
                INonfungiblePositionManager.MintParams({
                    token0: token0,
                    token1: token1,
                    fee: 10000,
                    tickLower: -887200,
                    tickUpper: 887200,
                    amount0Desired: amount0Desired,
                    amount1Desired: amount1Desired,
                    amount0Min: 0,
                    amount1Min: 0,
                    recipient: address(this),
                    deadline: block.timestamp
                })
            );

        positionId = tokenId;
        emit LiquidityPoolCreated(
            launchInfo.memeToken,
            memeTokenAmount,
            depositTokenAmount,
            liquidityTokens
        );
    }

    function _collectFees(
        ILetshypeLaunchpad.LaunchInfo memory launchInfo,
        address _positionManager,
        uint256 _positionId,
        address _receiver,
        ILaunchpadStorage.FeeInfo[] memory _feeInfos,
        IWHYPE _wNative
    ) internal returns (uint256 amount0, uint256 amount1) {
        (
            ,
            ,
            address token0Raw,
            address token1Raw,
            ,
            ,
            ,
            ,
            ,
            ,
            ,

        ) = INonfungiblePositionManager(_positionManager).positions(
                _positionId
            );

        address token0 = token0Raw;
        address token1 = token1Raw;

        if (
            token0Raw == launchInfo.depositTokenAddress &&
            token1Raw != launchInfo.depositTokenAddress
        ) {
            token0 = token1Raw;
            token1 = token0Raw;
        }
        uint256 beforeToken0 = IERC20(token0).balanceOf(address(this));
        uint256 beforeToken1 = IERC20(token1).balanceOf(address(this));

        INonfungiblePositionManager(_positionManager).collect(
            INonfungiblePositionManager.CollectParams({
                tokenId: _positionId,
                recipient: address(this),
                amount0Max: type(uint128).max,
                amount1Max: type(uint128).max
            })
        );

        require(
            token1 == launchInfo.depositTokenAddress,
            "token1 must be WETH"
        );

        uint256 collected0 = IERC20(token0).balanceOf(address(this)) -
            beforeToken0;
        uint256 collected1 = IERC20(token1).balanceOf(address(this)) -
            beforeToken1;
        if (collected0 > 0) {
            IERC20(token0).safeTransfer(
                address(0x000000000000000000000000000000000000dEaD),
                collected0
            );
        }

        if (collected1 > 0) {
            uint256 half = collected1 / 2;
            uint256 feeTotalPercent = 0;
            uint256 totalFee = 0;

            for (uint256 i = 0; i < _feeInfos.length; i++) {
                feeTotalPercent += _feeInfos[i].feePercent;
            }

            if (launchInfo.depositTokenAddress == address(_wNative)) {
                uint256 nativeAmount = unwrapWNative(_wNative, collected1);
                if (half > 0) {
                    for (uint256 i = 0; i < _feeInfos.length; i++) {
                        uint256 feeAmount = (_feeInfos[i].feePercent * half) / feeTotalPercent;
                        if (feeAmount > 0) {
                            safeTransferNative(_feeInfos[i].feeDestination, feeAmount);
                            emit CollectFee(_feeInfos[i].feeDestination, feeAmount);
                        }
                        totalFee += feeAmount;
                    }
                }
                uint256 rest = nativeAmount - totalFee;
                if (rest > 0) {
                    safeTransferNative(_receiver, rest);
                    emit CollectFee(msg.sender, rest);
                }
            } else {
                if (half > 0) {
                    for (uint256 i = 0; i < _feeInfos.length; i++) {
                        uint256 feeAmount = (_feeInfos[i].feePercent * half) / feeTotalPercent;
                        if (feeAmount > 0) {
                            IERC20(launchInfo.depositTokenAddress).safeTransfer(
                                _feeInfos[i].feeDestination,
                                feeAmount
                            );
                            emit CollectFee(_feeInfos[i].feeDestination, feeAmount);
                        }
                        totalFee += feeAmount;
                    }
                }
                uint256 rest = collected1 - totalFee;
                if (rest > 0) {
                    IERC20(launchInfo.depositTokenAddress).safeTransfer(
                        _receiver,
                        rest
                    );
                    emit CollectFee(msg.sender, rest);
                }

                
            }
        }
        return (collected0, collected1);
    }

    /**
     * @notice Check if the deposit token is already set
     * @param _depositToken The deposit token address
     * @param _allDepositTokens The all deposit tokens
     * @return isSet True if the deposit token is already set, false otherwise
     */
    function checkDepositTokenAlreadySet(
        address _depositToken,
        address[] memory _allDepositTokens
    ) external pure returns (bool) {
        for (uint256 i = 0; i < _allDepositTokens.length; i++) {
            if (_allDepositTokens[i] == _depositToken) {
                return true;
            }
        }
        return false;
    }

    /**
     * @notice Wrap native token to wype
     * @param _nativeAmount The native token amount
     * @return whypeAmount The amount of wype token received
     */
    function wrapNative(
        IWHYPE _wNative,
        uint256 _nativeAmount
    ) external returns (uint256) {
        uint256 currentWHYPEBalance = _wNative.balanceOf(address(this));
        _wNative.deposit{value: _nativeAmount}();
        return _wNative.balanceOf(address(this)) - currentWHYPEBalance;
    }

    /**
     * @notice Unwrap whype token to native token
     * @param _wNative The whype token address
     * @param _nativeAmount The native token amount
     */
    function unwrapWNative(
        IWHYPE _wNative,
        uint256 _nativeAmount
    ) public returns (uint256) {
        uint256 currentNativeBalance = address(this).balance;
        _wNative.withdraw(_nativeAmount);
        return address(this).balance - currentNativeBalance;
    }

    /**
     * @notice Calculate the amount after fee
     * @param _amount The amount before fee
     * @param _fee The fee
     * @return afterAmount The amount after fee
     */
    function afterFee(
        uint256 _amount,
        uint256 _fee
    ) public pure returns (uint256 afterAmount) {
        uint256 feeAmount = (_amount * _fee) / LetshypeConstants.DENOMINATOR;
        afterAmount = _amount - feeAmount;
    }

    /**
     * @notice Calculate the amount before fee
     * @param _amount The amount after fee
     * @param _fee The fee
     * @return beforeAmount The amount before fee
     */
    function beforeFee(
        uint256 _amount,
        uint256 _fee
    ) public pure returns (uint256 beforeAmount) {
        beforeAmount =
            (LetshypeConstants.DENOMINATOR * _amount) /
            (LetshypeConstants.DENOMINATOR - _fee);
    }

    /**
     * @notice Safe transfer native token
     * @param to The recipient address
     * @param value The amount of native token to transfer
     */
    function safeTransferNative(address to, uint256 value) public {
        (bool success, ) = to.call{value: value, gas: 5000}(new bytes(0));
        if (!success) revert NativeTransferFailed();
    }

    function sqrt(uint256 x) internal pure returns (uint256) {
        if (x == 0) return 0;
        uint256 z = (x + 1) / 2;
        uint256 y = x;
        while (z < y) {
            y = z;
            z = (x / z + z) / 2;
        }
        return y;
    }
}
