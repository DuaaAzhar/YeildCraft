// We require the Hardhat Runtime Environment explicitly here. This is optional
const hre = require("hardhat");

async function main() {

  const LaunchPool = await hre.ethers.getContractFactory("StakingRewards");
  const launchPool = await LaunchPool.deploy("0x1b51F54B4C210e33908B1a9A86488795e9D6d3B8",
    "0x9e300ECf1CCD2742D6828CEE74589069e22FD236",
    "0x047368fdA7B1eE7b4eC978F6A88Da08A7833158d",
    6,
    3600,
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





// For integration on Dev
// Staking duration = 1 Month

// DLP= 0x10D701DA7b8CEE3F3E7b7938a665059642533d67
// Reward Token= 0x918C4f220C2C1aF429f1376228E2Dc54aD7CA10b
// Event Contract = 0xC1a029AB2FFd73133Def78375Afe2c49eFCCF54B
// LaunchPool contract= 0xA562cd44CDfc34c9e48B1ea85B53A20624e2F9Cf



// For QA on Vanguard
// Staking duration = 1 Hour

// DLP= 0x1b51F54B4C210e33908B1a9A86488795e9D6d3B8
// Reward Token= 0x4847426da8C2d808FC78df9C2CD4fD12f157D79B
// Event Contract = 0x047368fdA7B1eE7b4eC978F6A88Da08A7833158d
// LaunchPool contract= 0xf8F31E5E9A8a1631e0E764cdd73aAc88bbfC56Bb



// For QA on Vanguard
// Staking duration = 1 Hour
// Token Decimals = 6

// DLP= 0x1b51F54B4C210e33908B1a9A86488795e9D6d3B8
// Reward Token= 0x9e300ECf1CCD2742D6828CEE74589069e22FD236
// Event Contract = 0x047368fdA7B1eE7b4eC978F6A88Da08A7833158d
// LaunchPool contract= 0xF4D0B2DFDa536CC977969aE617C179eCcDCb358A