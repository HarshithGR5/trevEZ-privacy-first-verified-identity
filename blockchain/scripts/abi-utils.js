const fs = require("fs");
const path = require("path");

// where the FastAPI backend loads ABIs from (app/abi/<Name>.json = ABI array)
const BACKEND_ABI_DIR = path.join(__dirname, "..", "..", "backend", "app", "abi");

function readArtifactAbi(contractName) {
  const p = path.join(
    __dirname,
    "..",
    "artifacts",
    "contracts",
    `${contractName}.sol`,
    `${contractName}.json`
  );
  return JSON.parse(fs.readFileSync(p, "utf8")).abi;
}

/** Write an ABI array to backend/app/abi/<outName>.json */
function exportAbi(contractName, outName = contractName) {
  fs.mkdirSync(BACKEND_ABI_DIR, { recursive: true });
  const abi = readArtifactAbi(contractName);
  const out = path.join(BACKEND_ABI_DIR, `${outName}.json`);
  fs.writeFileSync(out, JSON.stringify(abi, null, 2));
  return out;
}

module.exports = { exportAbi, readArtifactAbi, BACKEND_ABI_DIR };
