const { ethers, upgrades } = require("hardhat");

// TO DO: Place the address of your proxy here!
const proxyAddress = "0x6e717E3b6096f41B5Db75b732D4412A42E0197c3";

async function main() {
//   const presale = await ethers.getContractFactory("LetshypeLaunchpad");
const launchpadLibraryAddr="0x3172E7295F831Bba71C0fB55E12Dd25277356C55";
const roleCheckerLibAddr="0x145119a6d4acC4B03D89e38D19F709FA5581B9Fc";
  const LetshypeLaunchpad = await ethers.getContractFactory(
            "LetshypeLaunchpad",
            {
                libraries: {
                    "contracts/launchpad/libraries/LaunchpadLibrary.sol:LaunchpadLibrary": launchpadLibraryAddr,
                    "contracts/libraries/RoleCheckerLib.sol:RoleCheckerLib": roleCheckerLibAddr,
                },
            }
        );
//   const upgraded = await upgrades.upgradeProxy(proxyAddress, presale,{ initializer: 'initialize',timeout: 600000, pollingInterval: 50000});
  const letshypeLaunchpadProxy = await upgrades.upgradeProxy(
            proxyAddress,
            LetshypeLaunchpad,
            {
                initializer: "initialize",
                kind: "transparent",
                unsafeAllowLinkedLibraries: true,
            }
        );
        await letshypeLaunchpadProxy.waitForDeployment();
        const letshypeLaunchpadAddress = await letshypeLaunchpadProxy.getAddress();
        console.log("LetshypeLaunchpad proxy:", letshypeLaunchpadAddress);
//   console.log("ScorchETHVault contract is upgraded!", letshypeLaunchpadProxy.address);
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
