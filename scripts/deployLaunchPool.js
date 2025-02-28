// We require the Hardhat Runtime Environment explicitly here. This is optional
const hre = require("hardhat");

async function main() {

  const LaunchPool = await hre.ethers.getContractFactory("StakingRewards");
  const launchPool = await LaunchPool.deploy("0x819435E99B0a89ffaf29d4B21345d58B6f7dcCAA",
    "0x6369724370E5d1285449200C72A8F1e8660cDCe8",
    "0x2F55E4f25ec8a0aB1c304023d936FCe147B5Ca7C",
    18,
    86400,
    1000000
  )


  console.log("Contract deployed to:", launchPool.address);
}

// We recommend this pattern to be able to use async/await everywhere
// and properly handle errors.
main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});



// DLP= 0x819435E99B0a89ffaf29d4B21345d58B6f7dcCAA
// Reward Token= 0x6369724370E5d1285449200C72A8F1e8660cDCe8
// Event Contract = 0x2F55E4f25ec8a0aB1c304023d936FCe147B5Ca7C
// LaunchPool contract= 0x7ebAd12D4bab1b461429c6A58550AdA8F6c139Fe