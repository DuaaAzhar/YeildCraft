require("@nomiclabs/hardhat-waffle");
require('dotenv').config();
require("@nomiclabs/hardhat-ethers");

/** @type import('hardhat/config').HardhatUserConfig */
module.exports = {
  solidity: {
    version: "0.8.20",
    settings: {
      viaIR: true,
      optimizer: {
       enabled: true,
       runs: 200,
       details: {
        yulDetails: {
           optimizerSteps: "u",
        },
       },
      },
     },
    },
  // solidity: "0.8.19",
   networks: {
      hardhat: {},
      testnet: {
         allowUnlimitedContractSize: true,
        url: "https:rpc.bimtvi.com",
        accounts: [`0x${process.env.PRIVATE_KEY}`],
        gas: 2100000,
         gasPrice: 8000000000
      },
      vanguard: {
        url: "https://rpc-vanguard.vanarchain.com",
        chainId: 78600,
        accounts: [`0x${process.env.PRIVATE_KEY}`],
        gas: 5000000
      },
   },
   etherscan: {
    // Your API key for Etherscan
    // Obtain one at https://etherscan.io/
    // apiKey: "5VXHGSP9HHQK7J42CPAHAYIUU5V8WUJ8JU"
    apiKey: "SKS5MAIVTJVT1RZ7K18U4ZAEHPG1T4Z3E8"

  },
  polygonscan:{
    apiKey: "SKS5MAIVTJVT1RZ7K18U4ZAEHPG1T4Z3E8"
  },
  sourcify: {
    // Disabled by default
    // Doesn't need an API key
    enabled: true
  }
};
