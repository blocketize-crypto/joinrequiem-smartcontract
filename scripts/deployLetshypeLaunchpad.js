// scripts/deploy.js
require("dotenv").config();
const { ethers, upgrades, run } = require("hardhat");

// Reusable verify helper (works for impls, libs, and regular contracts)
async function verifyContract(address, constructorArguments = [], contractPath = null) {
    try {
        console.log(`🔍 Verifying contract at ${address}...`);
        
        const args = {
            address,
            constructorArguments,
        };
        if (contractPath) args.contract = contractPath;

        await run("verify:verify", args);
        console.log("✅ Contract verified successfully!");
    } catch (error) {
        const msg = (error && (error.message || error.toString())) || "Unknown error";
        if (msg.includes("Already Verified")) {
            console.log("ℹ️  Contract is already verified");
        } else {
            console.log("❌ Verification failed:", msg);
        }
    }
}
async function estimateDeployGas(factory, from, ...ctorArgs) {
    const txReq = await factory.getDeployTransaction(...ctorArgs);
    // ethers v6: ensure 'from' set for estimate
    const est = await ethers.provider.estimateGas({ ...txReq, from });
    return est;
}

async function logBlockGasLimit() {
    const block = await ethers.provider.getBlock("latest");
    console.log("⛽ Block gas limit:", block.gasLimit.toString());
    return block.gasLimit;
}
async function main() {

    const KEY_LETSHYPE_ROUTER = ethers.keccak256(ethers.toUtf8Bytes("LETSHYPE_ROUTER"));

        console.log("KEY_LETSHYPE_ROUTER", KEY_LETSHYPE_ROUTER);
        return;
    const [deployer] = await ethers.getSigners();
  const deployerAddr = await deployer.getAddress();

    console.log("Deploying contracts with the account:", deployer.address);
    const balance = await ethers.provider.getBalance(deployer.address);
    console.log("Account balance:", ethers.formatEther(balance), "HYPE");

    // External addresses (configure via env or inline constants)
    const FACTORY = process.env.FACTORY || "";           // e.g. 0x...
    const LETSHYPE_ROUTER = process.env.LETSHYPE_ROUTER || ""; // e.g. 0x...
    const WNATIVE = process.env.WNATIVE || process.env.WHYPE || ""; // e.g. 0x...

    if (!WNATIVE) {
        console.log("⚠️  WNATIVE/WHYPE address not provided. Set env WNATIVE or WHYPE.");
    }

    const blockLimit = await logBlockGasLimit();

    // // --- 0) DEPLOY REQUIRED LIBRARIES FIRST -----------------------------------
      console.log("\n=== Deploying Libraries ===");
      const LaunchpadLibraryF = await ethers.getContractFactory("LaunchpadLibrary");
      const launchpadLibrary = await LaunchpadLibraryF.deploy();
      await launchpadLibrary.waitForDeployment();
      const launchpadLibraryAddr = await launchpadLibrary.getAddress();
      console.log("LaunchpadLibrary  ->", launchpadLibraryAddr);

      const RoleCheckerLibF = await ethers.getContractFactory("RoleCheckerLib");
      const roleCheckerLib = await RoleCheckerLibF.deploy();
      await roleCheckerLib.waitForDeployment();
      const roleCheckerLibAddr = await roleCheckerLib.getAddress();
      console.log("RoleCheckerLib    ->", roleCheckerLibAddr);

    try {
        // --- 1) LetshypeConfig (proxy, no libraries) ----------------------------
        console.log("\n=== Deploying LetshypeConfig (proxy) ===");
        const LetshypeConfig = await ethers.getContractFactory("LetshypeConfig");
        const letshypeConfigProxy = await upgrades.deployProxy(LetshypeConfig, [deployer.address], {
          initializer: "initialize",
          kind: "transparent",
        });
        await letshypeConfigProxy.waitForDeployment();
        const letshypeConfigAddress = await letshypeConfigProxy.getAddress();
        console.log("LetshypeConfig proxy:", letshypeConfigAddress);

        // --- 2) LaunchpadStorage (proxy, LINKED LIBRARIES) ----------------------
        console.log("\n=== Deploying LaunchpadStorage (proxy) ===");
        // IMPORTANT: use fully-qualified names as printed in the Hardhat error
        const LaunchpadStorage = await ethers.getContractFactory(
          "LaunchpadStorage",
          {
            libraries: {
              "contracts/launchpad/libraries/LaunchpadLibrary.sol:LaunchpadLibrary": launchpadLibraryAddr,
              "contracts/libraries/RoleCheckerLib.sol:RoleCheckerLib": roleCheckerLibAddr,
            },
          }
        );

        const launchpadStorageProxy = await upgrades.deployProxy(
          LaunchpadStorage,
          [letshypeConfigAddress],
          {
            initializer: "initialize",
            kind: "transparent",
            // REQUIRED when proxy impl is linked against libraries
            unsafeAllowLinkedLibraries: true,
          }
        );
        await launchpadStorageProxy.waitForDeployment();
        const launchpadStorageAddress = await launchpadStorageProxy.getAddress();
        console.log("LaunchpadStorage proxy:", launchpadStorageAddress);

        // --- 3) LetshypeLaunchpad (proxy; link libs if it uses them) ----------------
        console.log("\n=== Deploying LetshypeLaunchpad (proxy) ===");
        // If LetshypeLaunchpad DOESN'T use these libs, you can remove the `libraries` block below.
        const LetshypeLaunchpad = await ethers.getContractFactory(
            "LetshypeLaunchpad",
            {
                libraries: {
                    "contracts/launchpad/libraries/LaunchpadLibrary.sol:LaunchpadLibrary": launchpadLibraryAddr,
                    "contracts/libraries/RoleCheckerLib.sol:RoleCheckerLib": roleCheckerLibAddr,
                },
            }
        );

        const estLetshypeLaunchpadImpl = await estimateDeployGas(LetshypeLaunchpad, deployerAddr);
        console.log("Est. gas LetshypeLaunchpad (impl):", estLetshypeLaunchpadImpl.toString());
        // if (estLetshypeLaunchpadImpl >= blockLimit) {
        //     throw new Error("LetshypeLaunchpad implementation estimated deploy gas exceeds block gas limit. Trim or split.");
        // }

        const letshypeLaunchpadProxy = await upgrades.deployProxy(
            LetshypeLaunchpad,
            [letshypeConfigAddress, launchpadStorageAddress, WNATIVE || ethers.ZeroAddress],
            {
                initializer: "initialize",
                kind: "transparent",
                unsafeAllowLinkedLibraries: true,
            }
        );
        await letshypeLaunchpadProxy.waitForDeployment();
        const letshypeLaunchpadAddress = await letshypeLaunchpadProxy.getAddress();
        console.log("LetshypeLaunchpad proxy:", letshypeLaunchpadAddress);

        // --- 4) UniV2CurveCalculator (regular) ----------------------------------
        console.log("\n=== Deploying UniV2CurveCalculator (regular) ===");
        const UniV2CurveCalculator = await ethers.getContractFactory("UniV2CurveCalculator",{
                libraries: {
                    "contracts/launchpad/libraries/LaunchpadLibrary.sol:LaunchpadLibrary": launchpadLibraryAddr,
                    // "contracts/libraries/RoleCheckerLib.sol:RoleCheckerLib": roleCheckerLibAddr,
                },
            });
        const uniV2CurveCalculator = await UniV2CurveCalculator.deploy();
        await uniV2CurveCalculator.waitForDeployment();
        const uniV2CurveCalculatorAddress = await uniV2CurveCalculator.getAddress();
        console.log("UniV2CurveCalculator:", uniV2CurveCalculatorAddress);

        // --- Proxy Admins -------------------------------------------------------
        const letshypeConfigAdmin = await upgrades.erc1967.getAdminAddress(letshypeConfigAddress);
        const launchpadStorageAdmin = await upgrades.erc1967.getAdminAddress(launchpadStorageAddress);
        const letshypeLaunchpadAdmin = await upgrades.erc1967.getAdminAddress(letshypeLaunchpadAddress);

        console.log("\n=== Proxy Admins ===");
        console.log("LetshypeConfig Admin:  ", letshypeConfigAdmin);
        console.log("LaunchpadStorage Admin:", launchpadStorageAdmin);
        console.log("LetshypeLaunchpad Admin:   ", letshypeLaunchpadAdmin);

        // --- 5) Post-deploy wiring ---------------------------------------------
        console.log("\n=== Wiring configuration ===");
        const letshypeConfig = await ethers.getContractAt("LetshypeConfig", letshypeConfigAddress);
        const launchpadStorage = await ethers.getContractAt("LaunchpadStorage", launchpadStorageAddress);

        const KEY_MEME_LAUNCHPAD = ethers.keccak256(ethers.toUtf8Bytes("MEME_LAUNCHPAD"));
        const KEY_FACTORY = ethers.keccak256(ethers.toUtf8Bytes("FACTORY"));
        const KEY_LETSHYPE_ROUTER = ethers.keccak256(ethers.toUtf8Bytes("LETSHYPE_ROUTER"));

        console.log("KEY_LETSHYPE_ROUTER", KEY_LETSHYPE_ROUTER);

        console.log("Setting LetshypeConfig -> MEME_LAUNCHPAD =>", letshypeLaunchpadAddress);
        await (await letshypeConfig.setAddress(KEY_MEME_LAUNCHPAD, letshypeLaunchpadAddress)).wait();

        if (FACTORY) {
            console.log("Setting LetshypeConfig -> FACTORY =>", FACTORY);
            await (await letshypeConfig.setAddress(KEY_FACTORY, FACTORY)).wait();
        } else {
            console.log("⚠️  FACTORY env not provided. Skipping setAddress(FACTORY, ...)");
        }

        if (LETSHYPE_ROUTER) {
            console.log("Setting LetshypeConfig -> LETSHYPE_ROUTER =>", LETSHYPE_ROUTER);
            await (await letshypeConfig.setAddress(KEY_LETSHYPE_ROUTER, LETSHYPE_ROUTER)).wait();
        } else {
            console.log("⚠️  LETSHYPE_ROUTER env not provided. Skipping setAddress(LETSHYPE_ROUTER, ...)");
        }

        // Register UNI V2 curve calculator for curve type 2
        const CURVE_TYPE_UNIV2 = 2; // keep in sync with LaunchpadLibrary.CURVE_TYPE_UNIV2
        console.log(`Registering curve calculator type ${CURVE_TYPE_UNIV2} =>`, uniV2CurveCalculatorAddress);
        await (await launchpadStorage.setCurveCalculator(CURVE_TYPE_UNIV2, uniV2CurveCalculatorAddress)).wait();

        // --- Impl addresses (for verification) ---------------------------------
        const letshypeConfigImpl = await upgrades.erc1967.getImplementationAddress(letshypeConfigAddress);
        const launchpadStorageImpl = await upgrades.erc1967.getImplementationAddress(launchpadStorageAddress);
        const letshypeLaunchpadImpl = await upgrades.erc1967.getImplementationAddress(letshypeLaunchpadAddress);

        console.log("\n=== Implementation Addresses ===");
        console.log("LetshypeConfig Impl:   ", letshypeConfigImpl);
        console.log("LaunchpadStorage Impl: ", launchpadStorageImpl);
        console.log("LetshypeLaunchpad Impl:    ", letshypeLaunchpadImpl);

        // --- Optional auto-verify ----------------------------------------------
        if (process.env.AUTO_VERIFY === "true") {
            console.log("\n=== Auto-Verifying ===");
            // small waits to let indexers catch up
            const pause = (ms) => new Promise((r) => setTimeout(r, ms));

            // Verify libraries (no constructor args)
            await pause(10_000);
            await verifyContract(
                launchpadLibraryAddr,
                [],
                "contracts/launchpad/libraries/LaunchpadLibrary.sol:LaunchpadLibrary"
            );

            await pause(10_000);
            await verifyContract(
                roleCheckerLibAddr,
                [],
                "contracts/libraries/RoleCheckerLib.sol:RoleCheckerLib"
            );

            // Verify implementations (not proxies)
            await pause(15_000);
            await verifyContract(
                letshypeConfigImpl,
                [],
                "contracts/LetshypeConfig.sol:LetshypeConfig"
            );

            await pause(15_000);
            await verifyContract(
                launchpadStorageImpl,
                [],
                "contracts/launchpad/LaunchpadStorage.sol:LaunchpadStorage"
            );

            await pause(15_000);
            await verifyContract(
                letshypeLaunchpadImpl,
                [],
                "contracts/launchpad/LetshypeLaunchpad.sol:LetshypeLaunchpad"
            );

            await pause(15_000);
            await verifyContract(
                uniV2CurveCalculatorAddress,
                [],
                "contracts/launchpad/UniV2CurveCalculator.sol:UniV2CurveCalculator"
            );
        }

        // console.log("\n✅ All contracts deployed and configured successfully!");
        // console.log("\n=== Deployment Summary ===");
        // console.log("LetshypeConfig Proxy:   ", letshypeConfigAddress);
        // console.log("LaunchpadStorage Proxy: ", launchpadStorageAddress);
        // console.log("LetshypeLaunchpad Proxy:    ", letshypeLaunchpadAddress);
        // console.log("UniV2CurveCalculator:   ", uniV2CurveCalculatorAddress);

    } catch (error) {
        console.error("Deployment failed:", error);
        process.exitCode = 1;
    }
}

main().catch((error) => {
    console.error(error);
    process.exitCode = 1;
});
