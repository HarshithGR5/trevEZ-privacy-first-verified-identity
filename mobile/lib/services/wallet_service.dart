import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:web3dart/crypto.dart';
import 'package:web3dart/web3dart.dart';

/// On-device, self-custody EVM wallet.
///
/// A real secp256k1 keypair is generated on the phone and the private key is
/// stored in the platform secure keystore — it NEVER leaves the device. The
/// backend only ever learns the public address, and mints TRST to it, so the
/// user genuinely owns their tokens (importable into MetaMask).
class WalletService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  static const _pkKey = 'wallet_pk_hex';

  static Future<EthPrivateKey> _loadOrCreate() async {
    final existing = await _storage.read(key: _pkKey);
    if (existing != null) return EthPrivateKey.fromHex(existing);
    final pk = EthPrivateKey.createRandom(Random.secure());
    await _storage.write(key: _pkKey, value: bytesToHex(pk.privateKey));
    return pk;
  }

  /// Address of the device wallet, creating it on first call (checksummed).
  static Future<String> getOrCreateAddress() async {
    final pk = await _loadOrCreate();
    return pk.address.hexEip55;
  }

  /// Address only if a device wallet already exists (null otherwise).
  /// Used to decide whether to offer "Export key" (vs a bring-your-own wallet).
  static Future<String?> peekAddress() async {
    final existing = await _storage.read(key: _pkKey);
    if (existing == null) return null;
    return EthPrivateKey.fromHex(existing).address.hexEip55;
  }

  /// 0x-prefixed private key, for importing the wallet into MetaMask.
  static Future<String> exportPrivateKeyHex() async {
    final pk = await _loadOrCreate();
    return '0x${bytesToHex(pk.privateKey)}';
  }

  static bool isValidAddress(String s) =>
      RegExp(r'^0x[0-9a-fA-F]{40}$').hasMatch(s.trim());
}
