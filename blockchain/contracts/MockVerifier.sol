// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IGroth16Verifier} from "./IGroth16Verifier.sol";

/// @title MockVerifier
/// @notice Deployable placeholder so the full live flow works before the real
///         Groth16 circuit is set up. It enforces the SAME interface and the
///         public-signal semantics (`over18 == 1`) the real verifier will use,
///         but does not check the cryptographic proof.
///
///  REPLACE FOR PRODUCTION:
///    1. Build the circuit + keys (see circuits/README.md).
///    2. `snarkjs zkey export solidityverifier over18_final.zkey Verifier.sol`
///    3. Drop Verifier.sol into contracts/, deploy it instead of MockVerifier,
///       and point VERIFIER_ADDRESS at it. The backend code does not change.
contract MockVerifier is IGroth16Verifier {
    function verifyProof(
        uint256[2] calldata _pA,
        uint256[2][2] calldata _pB,
        uint256[2] calldata _pC,
        uint256[1] calldata _pubSignals
    ) external pure returns (bool) {
        _pA;
        _pB;
        _pC;
        // Public signal 0 is the `over18` boolean output of the circuit.
        return _pubSignals[0] == 1;
    }
}
