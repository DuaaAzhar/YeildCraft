// We require the Hardhat Runtime Environment explicitly here. This is optional
const hre = require("hardhat");

async function main() {

  const LaunchPool = await hre.ethers.getContractFactory("LaunchpoolStaking");
  const launchPool = await LaunchPool.deploy("0x1615177534c28A840840f2d6E80DB3bF6FC7F266",
    "0xD0760F55134D668b8e9E81b2963CB382d23e2Ce8",
    1000000,
    86400,
    "0x5FD89a44194A1164349C728C3B932d0Eb6Aa77c1"
  )


  console.log("Contract deployed to:", launchPool.address);
}

// We recommend this pattern to be able to use async/await everywhere
// and properly handle errors.
main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});



// DLP= 0x1615177534c28A840840f2d6E80DB3bF6FC7F266
// Reward Token= 0xD0760F55134D668b8e9E81b2963CB382d23e2Ce8
// Event Contract = 0x5FD89a44194A1164349C728C3B932d0Eb6Aa77c1
// LaunchPool contract= 0x26F0d685D953Ff22b141952246E020867932A31b