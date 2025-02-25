// We require the Hardhat Runtime Environment explicitly here. This is optional
const hre = require("hardhat");

async function main() {

  const LaunchPool = await hre.ethers.getContractFactory("PAAL");
  const launchPool = await LaunchPool.deploy("10000")

  // await nft.deployed();

  console.log("Contract deployed to:", launchPool.address);
}

// We recommend this pattern to be able to use async/await everywhere
// and properly handle errors.
main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});


// VANRY: 0xA950904c74cC84d329156D1747550fE666A5E663
// AIT: 0x4A8643781abfD78266dF1B984656178E9f3204e8
// CXT: 0x249e6150330614F19a4443ca84d1B0C34b9ff430
// NAI: 0x6da1A6De3a564a521303D04E6Dc1839aab42c4cA
// PAAL: 0x23bf33015053f8a58C2Ce12F24AB06707Ec2b5B5
