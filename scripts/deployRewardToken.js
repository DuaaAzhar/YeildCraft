// We require the Hardhat Runtime Environment explicitly here. This is optional
const hre = require("hardhat");

async function main() {

  const RewardToken = await hre.ethers.getContractFactory("RewardToken");
  const rewardToken = await RewardToken.deploy("RewardToken", "RT", 18)

  // await nft.deployed();

  console.log("Contract deployed to:", rewardToken.address);
}

// We recommend this pattern to be able to use async/await everywhere
// and properly handle errors.
main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});



