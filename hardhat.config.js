require("@nomicfoundation/hardhat-toolbox");
require('@openzeppelin/hardhat-upgrades');
// require('@nomiclabs/hardhat-ethers');
// require("@nomiclabs/hardhat-etherscan");
require("dotenv").config();
// require("hardhat-gas-reporter");

/** @type import('hardhat/config').HardhatUserConfig */
module.exports = {
  solidity: {
    compilers: [
      {
        version: "0.8.24",
        settings: {
          optimizer: {
            enabled: true,
            runs: 200
          },
          viaIR: true,
        }
      },
      {
        version: "0.8.21",
        settings: {
          optimizer: {
            enabled: true,
            runs: 200
          },
          viaIR: true,
        }
      },
      {
        version: "0.8.20",
        settings: {
          optimizer: {
            enabled: true,
            runs: 200
          },
          viaIR: true,
        }
      },
      {
        version: "0.8.17",
        settings: {
          optimizer: {
            enabled: true,
            runs: 1000,
          },
          viaIR: true,
        },        
      },
      {
        version: "0.8.7",
        settings: {
          optimizer: {
            enabled: true,
            runs: 1000,
          },
          viaIR: true,
        },        
      },
      {
        version: "0.8.0",
        settings: {
          optimizer: {
            enabled: true,
            runs: 200
          },
          viaIR: true,
        }
      },
      {
        version: "0.6.12",
        settings: {
          optimizer: {
            enabled: true,
            runs: 200
          },
          viaIR: true,

        }
      },
    ],
  },
  networks: {
    mainnet: {
      url: process.env.MAINNET_URL || "",
      accounts: [process.env.PRIVATE_KEY]
    },
    base: {
      url: process.env.BASE_URL || "",
      accounts: [process.env.PRIVATE_KEY]
    },
    goerli: {
      url: process.env.GOERLI_URL || "",
      accounts: [process.env.PRIVATE_KEY]
    },
    sepolia: {
      url: process.env.SEPOLIA_URL || "",
      accounts: [process.env.PRIVATE_KEY],
      // chainId: 11155111,
      // verify: {
      //   etherscan: {
      //     apiUrl: "https://api.etherscan.io/v2/api?chainid=11155111",
      //     apiKey: process.env.ETHERSCAN_API_KEY || "",
      //   },
      // },
      gas: 2100000,
      gasPrice: 800000000,
    },
    hyper_test: {
      url: process.env.HYPER_TEST_URL || "",
      accounts: [process.env.PRIVATE_KEY],
    },
     hyperliquid: {
      url: "https://hyperliquid-mainnet.g.alchemy.com/v2/Fv89I5TYPMjNQFT9sDen-", // mainnet
      chainId: 999,
      accounts: process.env.PRIVATE_KEY ? [process.env.PRIVATE_KEY] : [],
    },
  },
  gasReporter: {
    enabled: true,
    currency: "USD",
    gasPrice: 1000,
  },
  etherscan: {
    apiKey: 
    {
      mainnet: process.env.ETHERSCAN_API_KEY,
      base: process.env.ETHERSCAN_API_KEY,
      goerli: process.env.ETHERSCAN_API_KEY,
      sepolia: process.env.ETHERSCAN_API_KEY,
      hyperliquid: process.env.ETHERSCAN_API_KEY
    },
    customChains: [
      {
        network: "hyperliquid",
        chainId: 999,
        // Etherscan-compatible explorer for HyperEVM:
        // Browser: https://hyperevmscan.io
        // API:     https://api.hyperevmscan.io/api
        urls: {
          apiURL: "https://api.etherscan.io/v2/api?chainid=999",
          browserURL: "https://hyperevmscan.io",
        },
      },
    ],
    // customChains: [
    //   {
    //     network: "sepolia",
    //     chainId: 11155111,
    //     urls: {
    //       apiURL: "https://api.etherscan.io/v2/api?chainid=11155111",
    //       browserURL: "https://sepolia.etherscan.io/"
    //     }
    //   }
    // ]
  },
};
