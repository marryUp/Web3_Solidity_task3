require("@nomicfoundation/hardhat-toolbox");
require("hardhat-deploy");
require("@openzeppelin/hardhat-upgrades")
require("@chainlink/env-enc").config()


const SEPOLIA_URL = process.env.SEPOLIA_URL
const PRIVATE_KEY = process.env.PRIVATE_KEY
// const PRIVSTE_KEY_1 = process.env.PRIVSTE_KEY_1
const ETHERSCAN_API_KEY = process.env.ETHERSCAN_API_KEY

/** @type import('hardhat/config').HardhatUserConfig */
module.exports = {
  solidity: "0.8.24",
  namedAccounts:{
    deployer:0,
    user1:1,
    user2:2,
  },
  networks:{
    localhost:{
      url: "http://127.0.0.1:8545",
      chainId: 31337,
      // accounts: Hardhat 会自动提供测试账户
      gas: "auto",
      gasPrice: "auto",
      gasMultiplier: 1,
      timeout: 20000,
    },
    hardhat: {
      chainId: 31337,
      // 可以配置初始状态，用于测试
      accounts: {
        mnemonic: "test test test test test test test test test test test junk",
        count: 20,
      },
      mining: {
        auto: true,
        interval: 0
      },
    },
    sepolia: {
      url: SEPOLIA_URL,
      chainId: 11155111,
    accounts: [PRIVATE_KEY]
    },
  },
   etherscan:{
    apiKey: {
      sepolia: ETHERSCAN_API_KEY //"ZMVJYJ6NSI3TEZF1V6NCF2B45DAYR6GFJI"
    }
  }
};
