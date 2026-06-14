pragma circom 2.1.6;

include "circomlib/circuits/comparators.circom";

/*
 * over18 — Path B proof of eligibility WITHOUT revealing date of birth.
 *
 * Private: birthYear, currentYear  (the holder knows these; never disclosed)
 * Public output: over18  (1 if currentYear - birthYear >= 18, else 0)
 *
 * The verifier learns ONLY the boolean `over18` — the single public signal —
 * not the birth year. This is the "prove one fact, surrender none" core.
 *
 * PRODUCTION HARDENING (note for the pitch's honest trade-off slide):
 *   - Make `currentYear` a PUBLIC input and bind it to the verifier's clock.
 *   - Add the issuer's EdDSA signature over the credential so the prover can't
 *     fabricate birthYear (verify the signature inside the circuit via
 *     circomlib/eddsaposeidon). That makes the proof "issuer-signed over18".
 */
template Over18() {
    signal input birthYear;
    signal input currentYear;
    signal output over18;

    signal age;
    age <== currentYear - birthYear;

    // ages fit in 8 bits (0..255)
    component ge = GreaterEqThan(8);
    ge.in[0] <== age;
    ge.in[1] <== 18;

    over18 <== ge.out;
}

component main = Over18();
