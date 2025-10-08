const { ethers } = require("hardhat");

async function main() {
    // Replace with actual contract addresses
    const boostPurchaseAddress = "0x..."; // BoostPurchase contract address
    const memeTokenAddress = "0x..."; // MEME token address

    console.log("Testing BoostPurchase functionality...");

    // Get the contract instance
    const boostPurchase = await ethers.getContractAt("BoostPurchase", boostPurchaseAddress);

    // Test getting boost information
    console.log("\n=== Boost Information ===");
    const boostAmounts = [10, 30, 50, 100, 500];
    
    for (const amount of boostAmounts) {
        const [hypeAmount, duration] = await boostPurchase.getBoostInfo(amount);
        console.log(`${amount}-boost:`);
        console.log(`  Required HYPE: ${ethers.formatEther(hypeAmount)}`);
        console.log(`  Duration: ${duration} seconds (${duration / 3600} hours)`);
    }

    // Test purchasing boost (example with 10-boost)
    console.log("\n=== Testing Boost Purchase ===");
    const [signer] = await ethers.getSigners();
    
    try {
        // Get the required HYPE amount for 10-boost
        const [requiredHype] = await boostPurchase.getBoostInfo(10);
        
        console.log(`Purchasing 10-boost for ${ethers.formatEther(requiredHype)} HYPE...`);
        
        // Purchase boost (this would require actual HYPE balance)
        const tx = await boostPurchase.purchaseBoost(memeTokenAddress, 10, {
            value: requiredHype
        });
        
        const receipt = await tx.wait();
        console.log("Boost purchase transaction:", receipt.hash);
        
        // Look for BoostPurchase event
        const event = receipt.logs.find(log => {
            try {
                const parsed = boostPurchase.interface.parseLog(log);
                return parsed.name === "BoostPurchase";
            } catch (e) {
                return false;
            }
        });
        
        if (event) {
            const parsed = boostPurchase.interface.parseLog(event);
            console.log("BoostPurchase event:");
            console.log(`  Meme Token: ${parsed.args.memeTokenAddress}`);
            console.log(`  Boost Amount: ${parsed.args.boostAmount}`);
            console.log(`  HYPE Amount: ${ethers.formatEther(parsed.args.hypeAmount)}`);
            console.log(`  Purchaser: ${parsed.args.boostPurchaser}`);
            console.log(`  Expire Time: ${new Date(Number(parsed.args.expireTime) * 1000)}`);
        }
        
    } catch (error) {
        console.log("Error during boost purchase (this is expected if token doesn't exist):", error.message);
    }

    console.log("\n=== Testing Invalid Boost Amount ===");
    try {
        await boostPurchase.purchaseBoost(memeTokenAddress, 25, {
            value: ethers.parseEther("1")
        });
        console.log("ERROR: Should have reverted for invalid boost amount!");
    } catch (error) {
        console.log("✓ Correctly reverted for invalid boost amount:", error.message);
    }
}

main()
    .then(() => process.exit(0))
    .catch((error) => {
        console.error(error);
        process.exit(1);
    });
