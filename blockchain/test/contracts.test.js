const { expect } = require("chai");
const { ethers } = require("hardhat");
const { time } = require("@nomicfoundation/hardhat-network-helpers");

describe("ForeignAgent contracts", function () {
  let deployer, backend, user, vendor;
  let trust, rewards, badges, verifier;

  beforeEach(async function () {
    [deployer, backend, user, vendor] = await ethers.getSigners();

    trust = await (await ethers.getContractFactory("TrustToken")).deploy(
      deployer.address
    );
    verifier = await (await ethers.getContractFactory("MockVerifier")).deploy();
    rewards = await (await ethers.getContractFactory("Rewards")).deploy(
      deployer.address,
      backend.address,
      await trust.getAddress()
    );
    badges = await (await ethers.getContractFactory("Badges")).deploy(
      deployer.address,
      backend.address
    );
    await trust.grantRole(await trust.MINTER_ROLE(), await rewards.getAddress());
  });

  it("mints the configured TRST reward for a verification", async function () {
    await rewards.connect(backend).reward(user.address, "verification");
    expect(await trust.balanceOf(user.address)).to.equal(ethers.parseEther("10"));
  });

  it("blocks non-backend callers from rewarding", async function () {
    await expect(
      rewards.connect(user).reward(user.address, "verification")
    ).to.be.reverted;
  });

  it("rejects unknown actions", async function () {
    await expect(
      rewards.connect(backend).reward(user.address, "nope")
    ).to.be.revertedWith("unknown action");
  });

  it("enforces the per-action cooldown", async function () {
    await rewards.connect(backend).reward(user.address, "verification");
    await expect(
      rewards.connect(backend).reward(user.address, "verification")
    ).to.be.revertedWith("action on cooldown");
    await time.increase(31);
    await rewards.connect(backend).reward(user.address, "verification");
    expect(await trust.balanceOf(user.address)).to.equal(ethers.parseEther("20"));
  });

  it("emits Rewarded with an incrementing nonce", async function () {
    await expect(rewards.connect(backend).reward(user.address, "verification"))
      .to.emit(rewards, "Rewarded")
      .withArgs(user.address, "verification", ethers.parseEther("10"), 1);
  });

  it("mints soulbound badges and blocks transfer", async function () {
    await badges.connect(backend).mint(user.address, "Privacy Pioneer");
    expect(await badges.ownerOf(1)).to.equal(user.address);
    expect(await badges.badgeType(1)).to.equal("Privacy Pioneer");
    await expect(
      badges.connect(user).transferFrom(user.address, vendor.address, 1)
    ).to.be.revertedWith("soulbound: non-transferable");
  });

  it("verifies a proof whose over18 public signal is 1", async function () {
    const ok = await verifier.verifyProof(
      [1, 2],
      [[3, 4], [5, 6]],
      [7, 8],
      [1]
    );
    expect(ok).to.equal(true);
    const bad = await verifier.verifyProof([1, 2], [[3, 4], [5, 6]], [7, 8], [0]);
    expect(bad).to.equal(false);
  });
});
