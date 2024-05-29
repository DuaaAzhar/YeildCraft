// We require the Hardhat Runtime Environment explicitly here. This is optional
const hre = require("hardhat");

async function main() {

  const LaunchPool = await hre.ethers.getContractFactory("LaunchPool");
  const launchPool = await LaunchPool.deploy("0xaCA8b69A511c5a51440881CcAE1b836bd0537F22")

  // await nft.deployed();

  console.log("Contract deployed to:", launchPool.address);
}

// We recommend this pattern to be able to use async/await everywhere
// and properly handle errors.
main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
