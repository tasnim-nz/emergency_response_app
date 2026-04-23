import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

// ─── Brand Colors (shared with guide screen) ──────────────────────────────────
class _AppColors {
  static const rose50 = Color(0xFFFFF0F3);
  static const rose100 = Color(0xFFFFD6DE);
  static const rose400 = Color(0xFFFF6B8A);
  static const rose500 = Color(0xFFFF4D6D);
  static const rose600 = Color(0xFFE8294F);
  static const rose700 = Color(0xFFC9184A);

  static const surface = Color(0xFFFFFBFC);
  static const textPrimary = Color(0xFF1A0A0E);
  static const textSecondary = Color(0xFF7A5562);
  static const divider = Color(0xFFFFE4EA);
}
// ─────────────────────────────────────────────────────────────────────────────

class FirstAidChatbotScreen extends StatefulWidget {
  const FirstAidChatbotScreen({super.key});

  @override
  State<FirstAidChatbotScreen> createState() => _FirstAidChatbotScreenState();
}

class _FirstAidChatbotScreenState extends State<FirstAidChatbotScreen> {
  final _chatbotService = _FirstAidChatbotService();
  final List<Map<String, String>> _messages = [];
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _isOnline = true;
  bool _isBotTyping = false;
  bool _canSend = false;

  // Quick suggestion chips
  final List<String> _quickSuggestions = [
    'How to do CPR?',
    'Treat a burn',
    'Stop bleeding',
    'Signs of stroke',
  ];

  @override
  void initState() {
    super.initState();
    _checkConnectivity();
    _controller.addListener(_onInputChanged);
  }

  void _onInputChanged() {
    final nextCanSend = _controller.text.trim().isNotEmpty;
    if (nextCanSend != _canSend) setState(() => _canSend = nextCanSend);
  }

  Future<void> _checkConnectivity() async {
    final ok = await _chatbotService.hasInternet();
    if (mounted) setState(() => _isOnline = ok);
  }

  Future<void> sendMessage(String message) async {
    final text = message.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add({
        'role': 'user',
        'text': text,
        'timestamp': DateTime.now().toIso8601String(),
      });
    });
    _scrollToBottom();

    final online = await _chatbotService.hasInternet();
    if (mounted) setState(() => _isOnline = online);

    if (!online && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.wifi_off_rounded, color: Colors.white, size: 16),
              SizedBox(width: 8),
              Text('Offline — using built-in guidance'),
            ],
          ),
          backgroundColor: _AppColors.rose600,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          duration: const Duration(seconds: 3),
        ),
      );
    }

    if (mounted) {
      setState(() => _isBotTyping = true);
      _scrollToBottom();
    }

    try {
      final reply = await _chatbotService.getChatbotResponse(text);
      if (!mounted) return;
      setState(() {
        _messages.add({
          'role': 'bot',
          'text': reply,
          'timestamp': DateTime.now().toIso8601String(),
        });
      });
      _scrollToBottom();
    } finally {
      if (mounted) setState(() => _isBotTyping = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_onInputChanged);
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _AppColors.rose50,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: Column(
          children: [
            // Messages list
            Expanded(
              child: _messages.isEmpty
                  ? _buildEmptyState()
                  : ListView(
                      controller: _scrollController,
                      padding: const EdgeInsets.only(top: 12, bottom: 12),
                      children: [
                        for (final msg in _messages) _buildMessage(msg),
                        if (_isBotTyping) _buildTypingIndicator(),
                      ],
                    ),
            ),
            // Quick suggestions (only when no messages)
            if (_messages.isEmpty) _buildQuickSuggestions(),
            // Input bar
            _buildInputBar(),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: _AppColors.divider),
      ),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_rounded,
            color: _AppColors.rose700, size: 18),
        onPressed: () => Navigator.maybePop(context),
      ),
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_AppColors.rose400, _AppColors.rose600],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.smart_toy_rounded,
                color: Colors.white, size: 20),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'First Aid Assistant',
                style: TextStyle(
                  color: _AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  letterSpacing: -0.2,
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    margin: const EdgeInsets.only(right: 4),
                    decoration: BoxDecoration(
                      color: _isOnline ? const Color(0xFF4CAF50) : Colors.grey,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Text(
                    _isOnline ? 'Online' : 'Offline mode',
                    style: TextStyle(
                      fontSize: 11,
                      color: _isOnline ? const Color(0xFF388E3C) : Colors.grey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_AppColors.rose100, Color(0xFFFFD6DE)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(Icons.health_and_safety_rounded,
                  color: _AppColors.rose500, size: 40),
            ),
            const SizedBox(height: 20),
            const Text(
              'How can I help you?',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: _AppColors.textPrimary,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ask me anything about first aid,\nemergency procedures, or symptoms.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: _AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickSuggestions() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _quickSuggestions.map((s) {
          return GestureDetector(
            onTap: () => sendMessage(s),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _AppColors.divider, width: 1.5),
              ),
              child: Text(
                s,
                style: const TextStyle(
                  fontSize: 13,
                  color: _AppColors.rose600,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMessage(Map<String, String> msg) {
    final isUser = msg['role'] == 'user';
    final text = msg['text'] ?? '';
    final ts = DateTime.tryParse(msg['timestamp'] ?? '');
    final time = ts != null ? DateFormat.jm().format(ts) : '';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 14),
      child: Row(
        mainAxisAlignment:
            isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_AppColors.rose400, _AppColors.rose600],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.smart_toy_rounded,
                  color: Colors.white, size: 16),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 11, horizontal: 14),
                  decoration: BoxDecoration(
                    color: isUser ? _AppColors.rose500 : Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isUser ? 16 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 16),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isUser
                            ? _AppColors.rose500.withValues(alpha: 0.25)
                            : Colors.black.withValues(alpha: 0.06),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                    border:
                        isUser ? null : Border.all(color: _AppColors.divider),
                  ),
                  child: Text(
                    text,
                    style: TextStyle(
                      color: isUser ? Colors.white : _AppColors.textPrimary,
                      fontSize: 14.5,
                      height: 1.45,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  time,
                  style: const TextStyle(
                      fontSize: 11, color: _AppColors.textSecondary),
                ),
              ],
            ),
          ),
          if (isUser) const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_AppColors.rose400, _AppColors.rose600],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.smart_toy_rounded,
                color: Colors.white, size: 16),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(4),
                bottomRight: Radius.circular(16),
              ),
              border: Border.all(color: _AppColors.divider),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 14,
                  width: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(_AppColors.rose400),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Thinking...',
                  style:
                      TextStyle(color: _AppColors.textSecondary, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _AppColors.divider)),
        boxShadow: [
          BoxShadow(
            color: _AppColors.rose400.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: _AppColors.rose50,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: _AppColors.divider, width: 1.5),
              ),
              child: TextField(
                controller: _controller,
                textInputAction: TextInputAction.send,
                style: const TextStyle(
                    fontSize: 14.5, color: _AppColors.textPrimary),
                decoration: const InputDecoration(
                  hintText: 'Ask about first aid...',
                  hintStyle:
                      TextStyle(color: _AppColors.textSecondary, fontSize: 14),
                  border: InputBorder.none,
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                ),
                onSubmitted: (_) {
                  if (!_canSend || _isBotTyping) return;
                  final text = _controller.text;
                  _controller.clear();
                  sendMessage(text);
                },
              ),
            ),
          ),
          const SizedBox(width: 10),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: (_canSend && !_isBotTyping)
                  ? const LinearGradient(
                      colors: [_AppColors.rose400, _AppColors.rose600],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : const LinearGradient(
                      colors: [Color(0xFFE0E0E0), Color(0xFFBDBDBD)],
                    ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: (_canSend && !_isBotTyping)
                  ? [
                      BoxShadow(
                        color: _AppColors.rose500.withValues(alpha: 0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      )
                    ]
                  : [],
            ),
            child: IconButton(
              icon:
                  const Icon(Icons.send_rounded, color: Colors.white, size: 20),
              onPressed: (_canSend && !_isBotTyping)
                  ? () {
                      final text = _controller.text;
                      _controller.clear();
                      sendMessage(text);
                    }
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Chatbot Service ───────────────────────────────────────────────────────────

class _FirstAidChatbotService {
  static const String _kSafetySuffix =
      '\n\n⚠️ This is basic first aid advice. Seek professional medical help if needed.';

  Future<bool> hasInternet() async {
    try {
      final conn = await Connectivity().checkConnectivity();
      if (conn == ConnectivityResult.none) return false;
      final result = await InternetAddress.lookup('example.com');
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  String getOfflineResponse(String message) {
    final txt = message.toLowerCase();

    if (txt.contains('burn')) {
      return 'For a burn: cool the area under running cool (not icy) water for 10 minutes. Do NOT apply ice or butter. Seek medical help for large or deep burns.';
    }
    if (txt.contains('bleed') ||
        txt.contains('bleeding') ||
        txt.contains('blood')) {
      return 'For bleeding: press firmly with a clean cloth or dressing. Keep pressure until bleeding slows. If possible, raise the injured area above heart level. Seek medical help if bleeding is heavy or won\'t stop.';
    }
    if (txt.contains('faint') ||
        txt.contains('fainted') ||
        txt.contains('dizzy')) {
      return 'For fainting: lay the person flat and raise their legs to improve blood flow to the head. Make sure they get fresh air and loosen tight clothing. If they do not wake or have other worrying symptoms, call emergency services.';
    }
    if (txt.contains('fracture') ||
        txt.contains('broken') ||
        txt.contains('fractured')) {
      return 'For a suspected fracture: do not move the injured limb. Immobilize the area with splints or padding to keep it steady, and get medical care as soon as possible. Do not try to realign bones.';
    }
    if (txt.contains('cpr') || txt.contains('cardiac')) {
      return 'For CPR: call 999 first. Push hard and fast on the center of the chest — 100–120 compressions per minute, about 2 inches deep. Allow full chest recoil between compressions. Continue until help arrives.';
    }
    if (txt.contains('stroke')) {
      return 'Signs of stroke — FAST: Face drooping, Arm weakness, Speech difficulty, Time to call 999. Keep the person calm, do not give food or water, and note when symptoms started.';
    }
    if (txt.contains('chok')) {
      return 'For choking: encourage coughing if they can still speak. If they cannot breathe, call 999 and give up to 5 back blows, then up to 5 abdominal thrusts. Repeat until the object is expelled or help arrives.';
    }

    return 'If unsure, seek medical help: contact your local emergency number or a healthcare professional. Keep the person comfortable, monitor breathing, and do not give anything by mouth if they are unconscious.';
  }

  Future<String> getAIResponse(String message) async {
    final openAiApiKey = dotenv.env['OPENAI_API_KEY'];
    if (openAiApiKey == null || openAiApiKey.trim().isEmpty) {
      throw Exception('OPENAI_API_KEY is missing. Add it to .env.');
    }

    final uri = Uri.parse('https://api.openai.com/v1/chat/completions');
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer ${openAiApiKey.trim()}',
    };

    final body = jsonEncode({
      'model': 'gpt-4o-mini',
      'messages': [
        {
          'role': 'system',
          'content':
              'You are a first aid assistant. Give short, safe, step-by-step instructions. Always suggest emergency help if serious.'
        },
        {'role': 'user', 'content': message}
      ],
      'max_tokens': 300,
      'temperature': 0.2,
    });

    http.Response resp;
    try {
      resp = await http
          .post(uri, headers: headers, body: body)
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      rethrow;
    }

    if (resp.statusCode != 200) {
      throw Exception('OpenAI error: HTTP ${resp.statusCode}');
    }

    Map<String, dynamic> data;
    try {
      data = jsonDecode(resp.body) as Map<String, dynamic>;
    } catch (e) {
      throw Exception('Invalid JSON from OpenAI');
    }

    final choices = data['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw Exception('No choices in OpenAI response');
    }

    final first = choices.first as Map<String, dynamic>;
    final messageObj = first['message'] as Map<String, dynamic>?;
    final content =
        messageObj?['content'] as String? ?? first['text'] as String?;
    if (content == null) throw Exception('No assistant content');

    return content.trim();
  }

  Future<String> getChatbotResponse(String message) async {
    final online = await hasInternet();
    if (!online) return _withSafetySuffix(getOfflineResponse(message));

    try {
      final ai = await getAIResponse(message);
      return _withSafetySuffix(ai);
    } catch (_) {
      return _withSafetySuffix(getOfflineResponse(message));
    }
  }

  String _withSafetySuffix(String text) {
    final trimmed = text.trim();
    return trimmed.endsWith(_kSafetySuffix.trim())
        ? trimmed
        : '$trimmed$_kSafetySuffix';
  }
}
