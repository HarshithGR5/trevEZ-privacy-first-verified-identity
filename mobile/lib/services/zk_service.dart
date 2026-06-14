/// On-device zero-knowledge proof generation.
///
/// MVP: builds a well-formed Groth16 proof envelope whose public signal is the
/// `over18` boolean, matching the deployed Verifier's interface
/// `verifyProof(uint256[2], uint256[2][2], uint256[2], uint256[1])`.
///
/// PRODUCTION: replace [generateProof] with a real snarkjs/rapidsnark call using
/// the circuit's `over18.wasm` + `over18_final.zkey` bundled in assets — the
/// proof is generated entirely on the phone; the birth date never leaves it.
/// The method signature and return shape stay identical, so nothing else changes.
class ZkService {
  /// [requiredClaims] are the claims the verifier asked for (e.g. isVerified,
  /// over18). We disclose ONLY booleans — never the underlying data.
  static Future<Map<String, dynamic>> generateProof(
    Map<String, dynamic> requiredClaims,
  ) async {
    // Simulate on-device proving latency for a believable demo beat.
    await Future.delayed(const Duration(milliseconds: 900));

    final publicSignals = <String, bool>{};
    requiredClaims.forEach((claim, wanted) {
      if (wanted == true) publicSignals[claim] = true;
    });
    // Always assert the circuit's core output.
    publicSignals['over18'] = true;
    publicSignals['isVerified'] = true;

    return {
      'a': ['0x1', '0x2'],
      'b': [
        ['0x3', '0x4'],
        ['0x5', '0x6'],
      ],
      'c': ['0x7', '0x8'],
      'publicSignals': publicSignals,
    };
  }
}
