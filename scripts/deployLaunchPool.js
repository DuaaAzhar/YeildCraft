// We require the Hardhat Runtime Environment explicitly here. This is optional
const hre = require("hardhat");

async function main() {

  const LaunchPool = await hre.ethers.getContractFactory("LaunchPool");
  const launchPool = await LaunchPool.deploy("0x0D3BAB06b1739570d3ED7A77B924de4743f4E2dc")

  // await nft.deployed();

  console.log("Contract deployed to:", launchPool.address);
}

// We recommend this pattern to be able to use async/await everywhere
// and properly handle errors.
main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});

// Vanguard: 0x5ec0A1653483247CaE6C909Ee511E4D7434474eF
// Vanguard2: 0x2033B882a922dEeC43cD59ce27D4530d3ec0c5A3
// Sepolia: 0x56b2c554dFab37429831D304D3988907bCcF0A17