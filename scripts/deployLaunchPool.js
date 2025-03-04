// We require the Hardhat Runtime Environment explicitly here. This is optional
const hre = require("hardhat");

async function main() {

  const LaunchPool = await hre.ethers.getContractFactory("StakingRewards");
  const launchPool = await LaunchPool.deploy("0x10D701DA7b8CEE3F3E7b7938a665059642533d67",
    "0x918C4f220C2C1aF429f1376228E2Dc54aD7CA10b",
    "0xC1a029AB2FFd73133Def78375Afe2c49eFCCF54B",
    18,
    7776000,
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




// for QA on vanguard 

// Staking duration = 1 day

// DLP= 0x3e255571f2Cb15Bf848A8cE5a962926bFb624352
// Reward Token= 0x39119156DadF2a23Cd344D7A553a4194c1a303D0
// Event Contract = 0xe98EF84E396Ba394B1e26e98346c5F2FeE2bd30a
// LaunchPool contract= 0xEC22c90f31113a856961097495CFab4FdC656c72


// Staking duration = 30 minutes

// DLP= 0x3e255571f2Cb15Bf848A8cE5a962926bFb624352
// Reward Token= 0x39119156DadF2a23Cd344D7A553a4194c1a303D0
// Event Contract = 0xe98EF84E396Ba394B1e26e98346c5F2FeE2bd30a
// LaunchPool contract= 0x35B8855004B5071a0cD847c3FbF25706AB44B780


// For integration on vanguard
// Staking duration = 3 Months

// DLP= 0x1b51F54B4C210e33908B1a9A86488795e9D6d3B8
// Reward Token= 0x4847426da8C2d808FC78df9C2CD4fD12f157D79B
// Event Contract = 0x047368fdA7B1eE7b4eC978F6A88Da08A7833158d
// LaunchPool contract= 0x84aACE73C8d544cd6D6f88095867087F08317221



// For integration on Dev
// Staking duration = 3 Months

// DLP= 0x10D701DA7b8CEE3F3E7b7938a665059642533d67
// Reward Token= 0x918C4f220C2C1aF429f1376228E2Dc54aD7CA10b
// Event Contract = 0xC1a029AB2FFd73133Def78375Afe2c49eFCCF54B
// LaunchPool contract= 0x5b8023FD2dF0bC1A0633630d2adc62883Df9D5C0  

