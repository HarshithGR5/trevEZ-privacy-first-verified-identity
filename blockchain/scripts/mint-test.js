// Smoke-test a live deployment: mint a `verification` reward and read balance.
//   npm run mint-test:amoy
const fs = require("fs");
const path = require("path");
const hre = require("hardhat");

async function main() {
  const { ethers, network } = hre;
  const rec = JSON.parse(
    fs.readFileSync(
      path.join(__dirname, "..", "deployments", `${network.name}.json`),
      "utf8"
    )
  );
  const [signer] = await ethers.getSigners();
  const rewards = await ethers.getContractAt("Rewards", rec.contracts.Rewards);
  const trust = await ethers.getContractAt("TrustToken", rec.contracts.TrustToken);

  const before = await trust.balanceOf(signer.address);
  const tx = await rewards.reward(signer.address, "verification");
  await tx.wait();
  const after = await trust.balanceOf(signer.address);

  console.log(`reward() tx: ${tx.hash}`);
  console.log(
    `TRST balance: ${ethers.formatEther(before)} -> ${ethers.formatEther(after)}`
  );
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
