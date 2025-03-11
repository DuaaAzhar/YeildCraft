const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("StakingRewards Contract", function () {
  let admin,
    user1,
    user2,
    rewardToken,
    stakingToken,
    stakingRewards,
    eventContract;
  const stakingDuration = 604800; // 7 days
  const rewardPool = ethers.BigNumber.from("1000"); // 1000 tokens
  const rewardTokenDecimals = 18;
  const rewardPoolAmount = ethers.utils.parseEther(rewardPool.toString());


  beforeEach(async function () {
    [admin, user1, user2] = await ethers.getSigners();

    const Token = await ethers.getContractFactory("DLP");
    stakingToken = await Token.deploy("Staking Token", "DLP");

    const RewardToken = await ethers.getContractFactory("RewardToken");
    rewardToken = await RewardToken.deploy("RewardToken", "RT", 18);

    const EventContract = await ethers.getContractFactory("EventContract");
    eventContract = await EventContract.deploy();

    const StakingRewards = await ethers.getContractFactory("StakingRewards");
    stakingRewards = await StakingRewards.deploy(
      stakingToken.address,
      rewardToken.address,
      eventContract.address,
      rewardTokenDecimals,
      stakingDuration,
      rewardPool
    );

    await eventContract.whitelistCallerContract(stakingRewards.address);
    await stakingToken.addToWhitelist(stakingRewards.address);
  });

  /** Helper Functions **/
  const setupStake = async (startTimeOffset = 100) => {
    const startTime =
      (await ethers.provider.getBlock("latest")).timestamp + startTimeOffset;
    await stakingRewards.startStaking(startTime);
    await fastForwardTime(startTimeOffset + 10); // Move into staking period
  };

  const stakeTokens = async (user, amount) => {
    await stakingToken.mint(user.address, amount);
    await stakingToken.connect(user).approve(stakingRewards.address, amount);
    await stakingRewards.connect(user).stake(amount);
  };

  const fundRewards = async (amount) => {
    await rewardToken.mint(admin.address, amount);
    await rewardToken.connect(admin).approve(stakingRewards.address, amount);
    await stakingRewards.connect(admin).fundRewards(amount);
  };

  const fastForwardTime = async (seconds) => {
    await ethers.provider.send("evm_increaseTime", [seconds]);
    await ethers.provider.send("evm_mine");
  };

  /** Tests **/
  describe("startStaking", function () {
    it("Should start staking with a valid future timestamp", async function () {
      const startTime =
        (await ethers.provider.getBlock("latest")).timestamp + 100;
      await stakingRewards.startStaking(startTime);
      expect(await stakingRewards.stakingStartTime()).to.equal(startTime);
    });

    it("Should fail if start time is in the past", async function () {
      const pastTime =
        (await ethers.provider.getBlock("latest")).timestamp - 100;
      await expect(stakingRewards.startStaking(pastTime)).to.be.revertedWith(
        "Start time must be in future"
      );
    });

    it("Should not allow update start time after stake started", async function () {
      await setupStake();
      await expect(setupStake()).to.be.revertedWith("Staking already started");
    });

    it("Should set correct stakeEndTime", async function () {
      await setupStake();
      const expectedEndTime = (await stakingRewards.stakingStartTime()).add(
        stakingDuration
      );
      expect(await stakingRewards.stakingEndTime()).to.equal(expectedEndTime);
    });
  });

  describe("stake", function () {
    beforeEach(setupStake);

    it("Should allow users to stake tokens", async function () {
      const stakeAmount = ethers.utils.parseEther("10");
      await stakeTokens(user1, stakeAmount);
      const [userStake] = await stakingRewards.getUserRewardDetails(
        user1.address
      );
      expect(userStake).to.equal(stakeAmount);
    });

    it("Should allow multiple users staking", async function () {
      const stakeAmount = ethers.utils.parseEther("20");
      await stakeTokens(user1, stakeAmount.div(2));
      await stakeTokens(user1, stakeAmount.div(2));

      const [userStake] = await stakingRewards.getUserRewardDetails(
        user1.address
      );
      expect(userStake).to.equal(stakeAmount);
    });

    it("Should not allow staking after staking period ends", async function () {
      await fastForwardTime(stakingDuration + 1);
      await expect(
        stakingRewards.connect(user1).stake(ethers.utils.parseEther("10"))
      ).to.be.revertedWith("Staking period has ended");
    });
  });

  describe("fundRewards", function () {
    it("Should correctly fund rewards", async function () {
      await fundRewards(rewardPoolAmount);
      expect(await stakingRewards.totalRewardFunds()).to.equal(
        rewardPoolAmount
      );
    });

    it("Should correctly update totalRewardFunds after multiple fundings", async function () {
      const rewardAmount = rewardPoolAmount.div(2);
      await fundRewards(rewardAmount);
      expect(await stakingRewards.totalRewardFunds()).to.equal(rewardAmount);

      await fundRewards(rewardAmount);
      expect(await stakingRewards.totalRewardFunds()).to.equal(
        rewardAmount.mul(2)
      );
    });

    it("Non-admin should not be able to fund rewards", async function () {
      await expect(
        stakingRewards.connect(user1).fundRewards(rewardPoolAmount)
      ).to.be.revertedWith("Only admin can perform this action");
    });

    it("Should fail when funding with zero amount", async function () {
      await expect(
        stakingRewards.connect(admin).fundRewards(0)
      ).to.be.revertedWith("Invalid Amount");
    });

    it("Should fail when funding beyond reward pool", async function () {
      const rewardAmount = rewardPoolAmount.mul(2);
      await expect(fundRewards(rewardAmount)).to.be.revertedWith(
        "Cannot fund beyond rewardPool"
      );
    });
  });

  describe("airdropRewards", function () {
    beforeEach(async function () {
      await setupStake();
      await stakeTokens(user1, ethers.utils.parseEther("10"));
      await fastForwardTime(stakingDuration + 5);
      await fundRewards(rewardPoolAmount);
    });

    it("Should distribute rewards correctly after staking period", async function () {
      const [, userReward] = await stakingRewards.getUserRewardDetails(
        user1.address
      );

      await stakingRewards.connect(admin).airdropRewards(5);
      expect(await stakingRewards.totalRewardFunds()).to.equal(
        rewardPoolAmount.sub(userReward)
      );
    });
  });

  describe("withdrawExcessRewards", function () {
    it("Should allow admin to withdraw excess rewards", async function () {
      await fundRewards(rewardPool);
      await stakingRewards.connect(admin).withdrawExcessRewards(admin.address);
      expect(await rewardToken.balanceOf(admin.address)).to.equal(rewardPool);
    });
  });

  describe("burnStakedTokens", function () {
    beforeEach(async function () {
      await setupStake();
      await stakeTokens(user1, ethers.utils.parseEther("10"));
      await fastForwardTime(stakingDuration + 5);
      await fundRewards(rewardPoolAmount);
      await stakingRewards.airdropRewards(10);
    });
    it("Should allow admin to burn staked tokens after staking ends", async function () {
      await stakingRewards.connect(admin).burnStakedTokens();
      expect(await stakingToken.balanceOf(stakingRewards.address)).to.equal(0);
    });
  });

  describe("updateEventContract", function () {
    let newEventContract;

    beforeEach(async function () {
      const EventContract = await ethers.getContractFactory("EventContract");
      newEventContract = await EventContract.deploy();
    });

    it("Should allow admin to update the event contract", async function () {
      await stakingRewards
        .connect(admin)
        .updateEventContract(newEventContract.address);
      expect(await stakingRewards.eventContract()).to.equal(
        newEventContract.address
      );
    });

    it("Should fail if the new event contract address is the same as the current one", async function () {
      await expect(
        stakingRewards.connect(admin).updateEventContract(eventContract.address)
      ).to.be.revertedWith("Already set");
    });

    it("Should revert if a non-admin tries to update the event contract", async function () {
      await expect(
        stakingRewards
          .connect(user1)
          .updateEventContract(newEventContract.address)
      ).to.be.revertedWith("Only admin can perform this action");
    });

    it("Should emit EventContractUpdated event upon successful update", async function () {
      await expect(
        stakingRewards
          .connect(admin)
          .updateEventContract(newEventContract.address)
      )
        .to.emit(stakingRewards, "EventContractUpdated")
        .withArgs(eventContract.address, newEventContract.address);
    });
  });
});
