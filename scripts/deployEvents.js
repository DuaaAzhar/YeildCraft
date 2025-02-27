// We require the Hardhat Runtime Environment explicitly here. This is optional
const hre = require("hardhat");

async function main() {

  const EventContract = await hre.ethers.getContractFactory("LaunchPoolEventContract");
  const eventContract = await EventContract.deploy()

  // await nft.deployed();

  console.log("Contract deployed to:", eventContract.address);
}

// We recommend this pattern to be able to use async/await everywhere
// and properly handle errors.
main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
