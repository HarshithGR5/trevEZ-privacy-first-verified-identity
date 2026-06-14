import '../api/models.dart';

/// Result of an on-device assistant query.
///  - grounded == true  → answered from a signed source (show ✓ source)
///  - chat == true       → casual/conversational reply (NOT a refusal)
///  - both false         → a refusal (no verified source for a factual ask)
class AssistantReply {
  final String text;
  final String? source;
  final bool grounded;
  final bool chat;
  const AssistantReply(this.text,
      {this.source, this.grounded = false, this.chat = false});
}

/// On-device "AI with receipts".
///
/// Conversational for greetings/small-talk/help, but for any FACTUAL local-rule
/// question it does real on-device retrieval over Ed25519-SIGNED facts and
/// **refuses** rather than hallucinate. The natural-language phrasing is the
/// seam where Gemma 3n (MediaPipe LLM Inference / LiteRT) plugs in.
class AiAssistant {
  final List<GroundedFact> facts;
  AiAssistant(this.facts);

  static const _greetings = [
    'hi', 'hii', 'hey', 'hello', 'helo', 'yo', 'namaste', 'namaskar', 'hola',
    'good morning', 'good afternoon', 'good evening', 'sup', 'hii there',
    'hi there', 'hey there',
  ];
  static const _thanks = ['thanks', 'thank you', 'thx', 'ty', 'shukriya', 'dhanyavaad'];
  static const _bye = ['bye', 'goodbye', 'see you', 'cya', 'tata'];
  static const _help = [
    'help', 'what can you do', 'what can you', 'who are you', 'what do you do',
    'how do you work', 'options', 'what should i ask',
  ];

  static final _stop = {
    'a', 'an', 'the', 'is', 'are', 'can', 'do', 'i', 'my', 'to', 'of', 'in',
    'on', 'at', 'it', 'for', 'me', 'and', 'or', 'with', 'this', 'that', 'will',
    'should', 'would', 'am', 'be',
  };

  Set<String> _tokens(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
      .split(RegExp(r'\s+'))
      .where((w) => w.length > 2 && !_stop.contains(w))
      .toSet();

  bool _matchesAny(String q, List<String> phrases) {
    final clean = q.replaceAll(RegExp(r'[^a-z ]'), '').trim();
    return phrases.any((p) => clean == p || clean.startsWith('$p ') ||
        clean.endsWith(' $p') || clean.contains(' $p '));
  }

  String get _helpText =>
      "I can answer questions about local rules for travellers, from verified "
      "sources:\n\n"
      "• Hotel/guest registration & whether they can keep your ID or passport\n"
      "• Driving rules (e.g. turning on a red light)\n"
      "• What you must / must not hand over at check-in\n\n"
      "Try: \"Can a hotel keep a photocopy of my passport?\" — I'll cite the "
      "source, or tell you if I can't verify it.";

  AssistantReply ask(String question) {
    final q = question.trim();
    if (q.isEmpty) {
      return const AssistantReply(
        "Hi! 👋 Ask me about local rules — or just say hello.",
        chat: true,
      );
    }
    final lower = q.toLowerCase();

    // 1. conversational intents → reply normally (never a refusal)
    if (_matchesAny(lower, _greetings)) {
      return const AssistantReply(
        "Hey! 👋 I'm your trevEZ travel assistant. Ask me about local rules — "
        "like whether a hotel can keep your passport, or if you can turn right "
        "on red. I only answer from verified, signed sources.",
        chat: true,
      );
    }
    if (_matchesAny(lower, _thanks)) {
      return const AssistantReply("You're welcome — safe travels! 🌍", chat: true);
    }
    if (_matchesAny(lower, _bye)) {
      return const AssistantReply("Safe travels! 👋", chat: true);
    }
    if (_matchesAny(lower, _help)) {
      return AssistantReply(_helpText, chat: true);
    }

    // 2. factual query → RAG over signed facts
    final qt = _tokens(q);
    GroundedFact? best;
    double bestScore = 0;
    for (final f in facts) {
      final ft = _tokens('${f.question} ${f.answer}');
      if (ft.isEmpty) continue;
      final overlap = qt.intersection(ft).length;
      final score = qt.isEmpty ? 0 : overlap / qt.length;
      if (score > bestScore) {
        bestScore = score.toDouble();
        best = f;
      }
    }

    if (best != null && bestScore >= 0.34) {
      return AssistantReply(best.answer, source: best.source, grounded: true);
    }

    // 3. no verified source → refuse (only for factual asks)
    return const AssistantReply(
      "I don't have a verified source for that, so I won't guess. Try asking "
      "about hotel ID/passport rules or local driving rules.",
    );
  }
}
