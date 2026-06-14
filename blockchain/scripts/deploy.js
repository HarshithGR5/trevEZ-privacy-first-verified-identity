// Deploys the full ForeignAgent contract suite, wires roles, exports ABIs to
// the backend, and prints the .env block to paste into backend/.env.
//
//   npm run deploy:local      (in-memory hardhat network — for a dry run)
//   npm run deploy:amoy       (Polygon Amoy — needs a funded DEPLOYER_PRIVATE_KEY)
const fs = require("fs");
const path = require("path");
const hre = require("hardhat");
const { exportAbi } = require("./abi-utils");

async function main() {
  const { ethers, network } = hre;
  const [deployer] = await ethers.getSigners();
  const backend = deployer.address; // demo: deployer wallet is also the backend minter

  console.log(`Network: ${network.name}`);
  console.log(`Deployer / backend minter: ${deployer.address}`);

  // 1. TrustToken (admin = deployer)
  const TrustToken = await ethers.getContractFactory("TrustToken");
  const trust = await TrustToken.deploy(deployer.address);
  await trust.waitForDeployment();
  const trustAddr = await trust.getAddress();

  // 2. Verifier — real Groth16Verifier if the circuit was built, else MockVerifier
  const hasReal = fs.existsSync(path.join(__dirname, "..", "contracts", "Verifier.sol"));
  const verifierContract = hasReal ? "Groth16Verifier" : "MockVerifier";
  const Verifier = await ethers.getContractFactory(verifierContract);
  const verifier = await Verifier.deploy();
  await verifier.waitForDeployment();
  const verifierAddr = await verifier.getAddress();

  // 3. Rewards (admin = deployer, backend minter = backend, token = TrustToken)
  const Rewards = await ethers.getContractFactory("Rewards");
  const rewards = await Rewards.deploy(deployer.address, backend, trustAddr);
  await rewards.waitForDeployment();
  const rewardsAddr = await rewards.getAddress();

  // 4. Badges (admin = deployer, backend minter = backend)
  const Badges = await ethers.getContractFactory("Badges");
  const badges = await Badges.deploy(deployer.address, backend);
  await badges.waitForDeployment();
  const badgesAddr = await badges.getAddress();

  // 5. grant Rewards the right to mint TRST
  const MINTER_ROLE = await trust.MINTER_ROLE();
  await (await trust.grantRole(MINTER_ROLE, rewardsAddr)).wait();

  // 6. export ABIs to backend/app/abi
  exportAbi("TrustToken");
  exportAbi("Rewards");
  exportAbi("Badges");
  exportAbi(verifierContract, "Verifier");

  // 7. persist a deployment record
  const record = {
    network: network.name,
    chainId: Number((await ethers.provider.getNetwork()).chainId),
    deployer: deployer.address,
    contracts: {
      TrustToken: trustAddr,
      Rewards: rewardsAddr,
      Badges: badgesAddr,
      Verifier: verifierAddr,
      verifierType: verifierContract,
    },
  };
  const outDir = path.join(__dirname, "..", "deployments");
  fs.mkdirSync(outDir, { recursive: true });
  fs.writeFileSync(
    path.join(outDir, `${network.name}.json`),
    JSON.stringify(record, null, 2)
  );

  console.log("\n✅ Deployed:");
  console.table(record.contracts);
  console.log(
    "\n— Paste into backend/.env —\n" +
      `CHAIN_MODE=live\n` +
      `ZK_MODE=live\n` +
      `RPC_URL=${process.env.BASE_SEPOLIA_RPC_URL || "https://sepolia.base.org"}\n` +
      `CHAIN_ID=${record.chainId}\n` +
      `BACKEND_WALLET_PRIVATE_KEY=<the deployer key>\n` +
      `TRUST_TOKEN_ADDRESS=${trustAddr}\n` +
      `REWARDS_ADDRESS=${rewardsAddr}\n` +
      `BADGES_ADDRESS=${badgesAddr}\n` +
      `VERIFIER_ADDRESS=${verifierAddr}\n`
  );
  if (!hasReal) {
    console.log(
      "\nℹ️  Deployed MockVerifier (circuit not built). Run `npm run zk:setup`,\n" +
        "   then redeploy to use the real Groth16 verifier."
    );
  }
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
