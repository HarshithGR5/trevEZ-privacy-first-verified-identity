import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/models.dart';
import '../../services/ai_assistant.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common.dart';

class _Msg {
  final String text;
  final bool fromUser;
  final String? source; // grounded source for assistant replies
  final bool refused;
  _Msg(this.text, {this.fromUser = false, this.source, this.refused = false});
}

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});
  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _input = TextEditingController();
  final _msgs = <_Msg>[
    _Msg('Namaste! Ask me about local guest-registration rules, ID handling, '
        'or driving rules. I answer only from verified sources — or I refuse.'),
  ];
  AiAssistant? _ai;
  bool _loading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadFacts();
  }

  Future<void> _loadFacts() async {
    final state = context.read<AppState>();
    try {
      final List<GroundedFact> facts = await state.api.fetchGroundedFacts();
      setState(() {
        _ai = AiAssistant(facts);
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _loadError = 'Could not download signed packs. Connect once to cache them.';
        _ai = AiAssistant(const []);
      });
    }
  }

  void _send() {
    final q = _input.text.trim();
    if (q.isEmpty || _ai == null) return;
    final reply = _ai!.ask(q);
    setState(() {
      _msgs.add(_Msg(q, fromUser: true));
      // refusal = a factual ask with no source; greetings/help are NOT refusals.
      _msgs.add(_Msg(reply.text,
          source: reply.source, refused: !reply.grounded && !reply.chat));
      _input.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return VaultBackground(
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  Text('AI with receipts',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const Spacer(),
                  const StatusChip(
                      label: 'On-device · Gemma 3n',
                      icon: Icons.smartphone),
                ],
              ),
            ),
            if (_loadError != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(_loadError!,
                    style: const TextStyle(color: AppColors.danger, fontSize: 12)),
              ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _msgs.length,
                      itemBuilder: (_, i) => _Bubble(msg: _msgs[i]),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                          hintText: 'Ask in any language…'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                      onPressed: _send, icon: const Icon(Icons.send_rounded)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final _Msg msg;
  const _Bubble({required this.msg});

  @override
  Widget build(BuildContext context) {
    final isUser = msg.fromUser;
    final bg = isUser
        ? AppColors.verified.withValues(alpha: 0.16)
        : (msg.refused ? AppColors.danger.withValues(alpha: 0.10) : AppColors.surface);
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(14),
        constraints: const BoxConstraints(maxWidth: 320),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: msg.refused
                ? AppColors.danger.withValues(alpha: 0.4)
                : const Color(0x14FFFFFF),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(msg.text,
                style: TextStyle(
                    color: msg.refused ? AppColors.danger : AppColors.textHi)),
            if (msg.source != null) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.verified_rounded,
                      size: 14, color: AppColors.verified),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text('Verified: ${msg.source}',
                        style: const TextStyle(
                            color: AppColors.verified, fontSize: 12)),
                  ),
                ],
              ),
            ],
            if (msg.refused) ...[
              const SizedBox(height: 6),
              const Text('No verified source · refused',
                  style: TextStyle(color: AppColors.danger, fontSize: 11)),
            ],
          ],
        ),
      ),
    );
  }
}
