const { ethers } = require("hardhat");

async function main() {
    // Get the deployed contracts
    const launchpadAddress = "0x..."; // Replace with actual launchpad address
    const letshypeConfigAddress = "0x..."; // Replace with actual config address
    const boostPurchaseAddress = "0x..."; // Replace with actual boost purchase address

    console.log("Initializing BoostPurchase contract...");

    // Get the contract instance
    const boostPurchase = await ethers.getContractAt("BoostPurchase", boostPurchaseAddress);

    // Initialize the contract
    const tx = await boostPurchase.initialize(launchpadAddress, letshypeConfigAddress);
    await tx.wait();

    console.log("BoostPurchase initialized successfully!");
    console.log("Launchpad address:", launchpadAddress);
    console.log("LetshypeConfig address:", letshypeConfigAddress);

    // Verify the pricing
    console.log("\nVerifying boost pricing:");
    const boostAmounts = [10, 30, 50, 100, 500];
    
    for (const amount of boostAmounts) {
        const [hypeAmount, duration] = await boostPurchase.getBoostInfo(amount);
        console.log(`${amount}-boost: ${ethers.formatEther(hypeAmount)} HYPE, ${duration} seconds`);
    }
}

main()
    .then(() => process.exit(0))
    .catch((error) => {
        console.error(error);
        process.exit(1);
    });
