/*
 * Builds the over18 circuit into a Groth16 proving/verification key and emits
 * the Solidity Verifier. Requires the `circom` compiler on PATH (separate Rust
 * binary) plus snarkjs (installed as a dependency). See circuits/README.md.
 *
 * Run:  npm run zk:setup
 * Output (in circuits/build/):  over18.wasm, over18_final.zkey,
 *   verification_key.json, and contracts/Verifier.sol
 */
const { execSync } = require("child_process");
const fs = require("fs");
const path = require("path");

const DIR = __dirname;
const BUILD = path.join(DIR, "build");
const PTAU = path.join(BUILD, "pot12_final.ptau");

function run(cmd, cwd = DIR) {
  console.log("\n$ " + cmd);
  execSync(cmd, { stdio: "inherit", cwd });
}

function hasCircom() {
  try {
    execSync("circom --version", { stdio: "ignore" });
    return true;
  } catch {
    return false;
  }
}

fs.mkdirSync(BUILD, { recursive: true });

if (!hasCircom()) {
  console.error(
    "\n[!] `circom` compiler not found on PATH.\n" +
      "    Install it (Rust): https://docs.circom.io/getting-started/installation/\n" +
      "    Then re-run: npm run zk:setup\n" +
      "    Until then the deploy uses MockVerifier (same interface)."
  );
  process.exit(1);
}

// 1. compile circuit → r1cs + wasm (resolve circomlib via node_modules)
run(
  `circom circuits/over18.circom --r1cs --wasm --sym -o circuits/build -l node_modules`,
  path.join(DIR, "..")
);

// 2. powers of tau (small — fine for this tiny circuit)
run(`npx snarkjs powersoftau new bn128 12 ${BUILD}/pot12_0000.ptau -v`);
run(
  `npx snarkjs powersoftau contribute ${BUILD}/pot12_0000.ptau ${BUILD}/pot12_0001.ptau --name="first" -v -e="foreignagent"`
);
run(`npx snarkjs powersoftau prepare phase2 ${BUILD}/pot12_0001.ptau ${PTAU} -v`);

// 3. groth16 setup → zkey
run(`npx snarkjs groth16 setup ${BUILD}/over18.r1cs ${PTAU} ${BUILD}/over18_0000.zkey`);
run(
  `npx snarkjs zkey contribute ${BUILD}/over18_0000.zkey ${BUILD}/over18_final.zkey --name="1st" -v -e="more"`
);
run(
  `npx snarkjs zkey export verificationkey ${BUILD}/over18_final.zkey ${BUILD}/verification_key.json`
);

// 4. export Solidity verifier into contracts/
run(
  `npx snarkjs zkey export solidityverifier ${BUILD}/over18_final.zkey contracts/Verifier.sol`
);

console.log(
  "\n✅ ZK artifacts in circuits/build/. contracts/Verifier.sol generated.\n" +
    "   Copy over18.wasm + over18_final.zkey + verification_key.json to the\n" +
    "   mobile app for on-device proof generation. Deploy Verifier.sol instead\n" +
    "   of MockVerifier and set VERIFIER_ADDRESS to it."
);
