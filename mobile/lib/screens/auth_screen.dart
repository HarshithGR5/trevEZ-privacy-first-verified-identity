import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../services/wallet_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'traveler/traveler_home.dart';
import 'vendor/vendor_home.dart';

class AuthScreen extends StatefulWidget {
  final String role; // traveler | vendor
  const AuthScreen({super.key, required this.role});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isRegister = true;
  bool _busy = false;
  String? _error;

  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _city = TextEditingController();
  final _byo = TextEditingController();
  bool _showByo = false;

  bool get _isVendor => widget.role == 'vendor';
  Color get _accent => _isVendor ? AppColors.vendor : AppColors.verified;

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final state = context.read<AppState>();
    try {
      String? walletAddress;
      if (_isRegister) {
        final byo = _byo.text.trim();
        if (byo.isNotEmpty) {
          if (!WalletService.isValidAddress(byo)) {
            setState(() => _error = 'Enter a valid 0x… address, or leave it blank.');
            return;
          }
          walletAddress = byo; // bring-your-own (e.g. MetaMask) address
        } else {
          // generate a real self-custody wallet on-device (key stays on phone)
          walletAddress = await WalletService.getOrCreateAddress();
        }
      }
      final session = _isRegister
          ? await state.api.register(
              email: _email.text.trim(),
              password: _password.text,
              role: widget.role,
              displayName: _name.text.trim().isEmpty ? null : _name.text.trim(),
              city: _city.text.trim().isEmpty ? null : _city.text.trim(),
              walletAddress: walletAddress,
            )
          : await state.api.login(_email.text.trim(), _password.text);
      await state.setSession(session);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
            builder: (_) => _isVendor ? const VendorHome() : const TravelerHome()),
      );
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = 'Can\'t reach backend. Check the URL in settings.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isVendor ? 'Vendor access' : 'Traveler access'),
      ),
      body: VaultBackground(
        glow: _accent,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Icon(_isVendor ? Icons.storefront_rounded : Icons.flight_takeoff_rounded,
                  size: 48, color: _accent),
              const SizedBox(height: 16),
              Text(_isRegister ? 'Create your account' : 'Welcome back',
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 24),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(hintText: 'Email'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _password,
                obscureText: true,
                decoration: const InputDecoration(hintText: 'Password (min 6)'),
              ),
              if (_isRegister) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _name,
                  decoration: InputDecoration(
                      hintText: _isVendor ? 'Business name' : 'Display name'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _city,
                  decoration: const InputDecoration(hintText: 'City (optional)'),
                ),
                const SizedBox(height: 8),
                if (!_showByo)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => setState(() => _showByo = true),
                      icon: const Icon(Icons.account_balance_wallet_outlined, size: 18),
                      label: const Text('Use my own wallet (advanced)'),
                    ),
                  )
                else ...[
                  TextField(
                    controller: _byo,
                    decoration: const InputDecoration(
                        hintText: '0x… Base Sepolia address (e.g. MetaMask)'),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text(
                      'Leave blank to auto-create a secure on-device wallet. '
                      'Paste an address to receive TRST in your own MetaMask.',
                      style: TextStyle(color: AppColors.textLo, fontSize: 12),
                    ),
                  ),
                ],
              ],
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(_error!, style: const TextStyle(color: AppColors.danger)),
              ],
              const SizedBox(height: 24),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: _accent),
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : Text(_isRegister ? 'Create account' : 'Log in'),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() => _isRegister = !_isRegister),
                child: Text(_isRegister
                    ? 'I already have an account'
                    : 'Create a new account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
