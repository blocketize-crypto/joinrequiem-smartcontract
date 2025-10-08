// SPDX-License-Identifier: GPL-3.0-or-later
pragma solidity 0.8.21;

import { ILetshypeLaunchpad } from "./interfaces/ILetshypeLaunchpad.sol";
import { ICurveCalculator } from "./interfaces/ICurveCalculator.sol";
import { MEMEToken } from "./MEMEToken.sol";
import { Math } from "@openzeppelin/contracts/utils/math/Math.sol";
import { IERC20Metadata } from "@openzeppelin/contracts/token/ERC20/extensions/IERC20Metadata.sol";
import { LaunchpadLibrary } from "./libraries/LaunchpadLibrary.sol";

/**
 * @title UniV2CurveCalculator
 * @notice Calculates the quote amount for buy/sell
 * @dev Implements the UniV2 bonding curve (x + Ix) * (y + Iy) = K
 */
contract UniV2CurveCalculator is ICurveCalculator {
    uint256 public constant BONDING_CURVE_SCALE = 10 ** 18;

    // K / (x + Ix) - Iy, where K is the constant, Ix is the Initial Virtual Liquidity Coefficient for Meme Tokens Iy is
    // Initial Virtual Offset for Deposit Tokens
    function evaluateCurve(uint256 x, uint256 K, uint256 Ix, uint256 Iy) public pure returns (uint256) {
        return K / (x + Ix) - Iy;
    }

    // K / (y + Iy) - Ix = 0, where K is the constant, Ix is the Initial Virtual Liquidity Coefficient for Meme Tokens
    // Iy is Initial Virtual Offset for Deposit Tokens
    function solveCurveEquation(uint256 y, uint256 K, uint256 Ix, uint256 Iy) public pure returns (uint256) {
        return K / (y + Iy) - Ix;
    }

    /**
     * @notice Calculate the amount of deposit token to receive upon selling a given amount of meme token
     * @param launchInfo The launch info
     * @param _memeTokenAmount The amount of meme token to sell
     * @return depositTokenAmountRecBeforeFee The amount of deposit token to receive upon selling the meme token before
     * fee
     */
    function calculateSellQuote(
        ILetshypeLaunchpad.LaunchInfo memory launchInfo,
        uint256 _memeTokenAmount
    )
        external
        view
        returns (uint256 depositTokenAmountRecBeforeFee)
    {
        if (_memeTokenAmount > launchInfo.soldMemeTokenAmount) {
            revert AmountTooHigh();
        }

        uint256 depositTokenDecimals = IERC20Metadata(launchInfo.depositTokenAddress).decimals();

        uint256 totalMemeTokenSoldAfter = launchInfo.soldMemeTokenAmount - _memeTokenAmount;

        depositTokenAmountRecBeforeFee = evaluateCurve(
            MEMEToken(launchInfo.memeToken).totalSupply() - totalMemeTokenSoldAfter,
            launchInfo.depositTokenInfo.coefficient,
            launchInfo.depositTokenInfo.initialX,
            launchInfo.depositTokenInfo.initialY
        ) * 10 ** depositTokenDecimals / BONDING_CURVE_SCALE;

        depositTokenAmountRecBeforeFee = launchInfo.depositTokenAmountRaised - depositTokenAmountRecBeforeFee;
    }

    /**
     * @notice Calculate the amount of meme token that can be bought for a given amount of deposit token
     * @param launchInfo The launch info
     * @param _depositTokenAmountBeforeFee The amount of deposit token before fee
     * @param _totalTradingFee The total trading fee
     * @return memeTokenAmountRec The amount of meme token that can be bought
     */
    function calculateBuyMEMETokenQuote(
        ILetshypeLaunchpad.LaunchInfo memory launchInfo,
        uint256 _depositTokenAmountBeforeFee,
        uint256 _totalTradingFee
    )
        external
        view
        returns (uint256 memeTokenAmountRec)
    {
        uint256 totalDepositTokenRaised = LaunchpadLibrary.afterFee(_depositTokenAmountBeforeFee, _totalTradingFee)
            + launchInfo.depositTokenAmountRaised;
        if (totalDepositTokenRaised > launchInfo.depositTokenInfo.depositTokenAmountTarget) {
            revert AmountTooHigh();
        }

        uint256 depositTokenDecimals = IERC20Metadata(launchInfo.depositTokenAddress).decimals();

        uint256 totalMemeTokenReserve = solveCurveEquation(
            totalDepositTokenRaised * BONDING_CURVE_SCALE / 10 ** depositTokenDecimals,
            launchInfo.depositTokenInfo.coefficient,
            launchInfo.depositTokenInfo.initialX,
            launchInfo.depositTokenInfo.initialY
        );

        uint256 totalMemeTokenRequired = Math.min(
            MEMEToken(launchInfo.memeToken).totalSupply() - totalMemeTokenReserve,
            launchInfo.depositTokenInfo.bondingCurveMemeTokenSupply
        );
        memeTokenAmountRec = totalMemeTokenRequired - launchInfo.soldMemeTokenAmount;
    }

    /**
     * @notice Calculate the amount of deposit token required to buy a given amount of meme token
     * @param launchInfo The launch info
     * @param _memeTokenAmount The amount of meme token to buy
     * @param _totalTradingFee The total trading fee
     * @return depositTokenAmountRec The amount of deposit token required to buy the meme token
     */
    function calculateBuyDepositTokenQuote(
        ILetshypeLaunchpad.LaunchInfo memory launchInfo,
        uint256 _memeTokenAmount,
        uint256 _totalTradingFee
    )
        external
        view
        returns (uint256 depositTokenAmountRec)
    {
        uint256 totalMemeTokenRequired = launchInfo.soldMemeTokenAmount + _memeTokenAmount;
        if (totalMemeTokenRequired > launchInfo.depositTokenInfo.bondingCurveMemeTokenSupply) {
            revert AmountTooHigh();
        }

        uint256 depositTokenDecimals = IERC20Metadata(launchInfo.depositTokenAddress).decimals();

        uint256 depositTokenAmountRecBeforeFee = evaluateCurve(
            MEMEToken(launchInfo.memeToken).totalSupply() - totalMemeTokenRequired,
            launchInfo.depositTokenInfo.coefficient,
            launchInfo.depositTokenInfo.initialX,
            launchInfo.depositTokenInfo.initialY
        ) * 10 ** depositTokenDecimals / BONDING_CURVE_SCALE;

        depositTokenAmountRec = depositTokenAmountRecBeforeFee - launchInfo.depositTokenAmountRaised;
        depositTokenAmountRec = LaunchpadLibrary.beforeFee(depositTokenAmountRec, _totalTradingFee);
    }
}
