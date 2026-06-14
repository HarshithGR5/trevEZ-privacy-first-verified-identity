// Compile (if needed) then copy contract ABIs into backend/app/abi/.
// The verifier is exported as Verifier.json (whether Mock or the real one).
const fs = require("fs");
const path = require("path");
const { exportAbi, BACKEND_ABI_DIR } = require("./abi-utils");

async function main() {
  const verifierName = fs.existsSync(
    path.join(__dirname, "..", "contracts", "Verifier.sol")
  )
    ? "Groth16Verifier" // snarkjs-generated contract name
    : "MockVerifier";

  exportAbi("TrustToken");
  exportAbi("Rewards");
  exportAbi("Badges");
  try {
    exportAbi(verifierName, "Verifier");
  } catch {
    exportAbi("MockVerifier", "Verifier");
  }

  console.log(`ABIs written to ${BACKEND_ABI_DIR}`);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
