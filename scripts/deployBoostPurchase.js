const { ethers, upgrades } = require("hardhat");

async function main() {
    console.log("Deploying BoostPurchase contract...");
    const roleCheckerLibAddr = "0x145119a6d4acC4B03D89e38D19F709FA5581B9Fc"

    // Get the contract factory
    const BoostPurchase = await ethers.getContractFactory("BoostPurchase",{
        libraries: {
          "contracts/libraries/RoleCheckerLib.sol:RoleCheckerLib": roleCheckerLibAddr,
        },
      });

    // Deploy the contract
    const boostPurchase = await upgrades.deployProxy(BoostPurchase, ["0x6e717E3b6096f41B5Db75b732D4412A42E0197c3", "0x6eD7ebAF4c4dc12EB95405AD3B9E7a7AE6eB2677"],            {
        initializer: "initialize",
        kind: "transparent",
        unsafeAllowLinkedLibraries: true,
    });

    await boostPurchase.waitForDeployment();

    const boostPurchaseAddress = await boostPurchase.getAddress();
    console.log("BoostPurchase deployed to:", boostPurchaseAddress);

    // Note: The contract needs to be initialized with launchpad and config addresses
    // You'll need to call initialize() separately with the correct addresses
    
    return boostPurchaseAddress;
}

main()
    .then(() => process.exit(0))
    .catch((error) => {
        console.error(error);
        process.exit(1);
    });
