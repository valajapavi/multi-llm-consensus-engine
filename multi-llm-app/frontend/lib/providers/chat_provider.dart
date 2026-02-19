import 'package:flutter/material.dart';
import '../services/api_service.dart';

class ChatMessage {
  final String role;
  final String content;
  final List<dynamic>? llmResponses;
  final Map<String, dynamic>? judgment;
  final DateTime createdAt;
  bool isLoading;

  ChatMessage({
    required this.role,
    required this.content,
    this.llmResponses,
    this.judgment,
    DateTime? createdAt,
    this.isLoading = false,
  }) : createdAt = createdAt ?? DateTime.now();
}

class ChatSession {
  final int id;
  String title;
  List<ChatMessage> messages;

  ChatSession({required this.id, required this.title, List<ChatMessage>? messages})
      : messages = messages ?? [];
}

class ChatProvider extends ChangeNotifier {
  List<Map<String, dynamic>> _sessions = [];
  int? _currentSessionId;
  List<ChatMessage> _messages = [];
  bool _isLoading = false;
  bool _useRag = false;
  List<Map<String, dynamic>> _files = [];

  List<Map<String, dynamic>> get sessions => _sessions;
  int? get currentSessionId => _currentSessionId;
  List<ChatMessage> get messages => _messages;
  bool get isLoading => _isLoading;
  bool get useRag => _useRag;
  List<Map<String, dynamic>> get files => _files;

  void toggleRag() {
    _useRag = !_useRag;
    notifyListeners();
  }

  Future<void> loadHistory() async {
    try {
      _sessions = List<Map<String, dynamic>>.from(await ApiService.getHistory());
      notifyListeners();
    } catch (e) {
      debugPrint('History error: $e');
    }
  }

  Future<void> selectSession(int sessionId) async {
    _currentSessionId = sessionId;
    _messages = [];
    notifyListeners();
    try {
      final data = await ApiService.getMessages(sessionId);
      final msgs = data['messages'] as List;
      _messages = msgs.map((m) {
        return ChatMessage(
          role: m['role'],
          content: m['content'],
          llmResponses: m['llm_responses'],
          judgment: m['best_llm'] != null ? {'best_llm': m['best_llm']} : null,
          createdAt: DateTime.parse(m['created_at']),
        );
      }).toList();
      notifyListeners();
    } catch (e) {
      debugPrint('Load messages error: $e');
    }
  }

  Future<void> newChat() async {
    _currentSessionId = null;
    _messages = [];
    notifyListeners();
  }

  Future<void> sendMessage(String prompt) async {
    _messages.add(ChatMessage(role: 'user', content: prompt));
    final loadingMsg = ChatMessage(role: 'assistant', content: '', isLoading: true);
    _messages.add(loadingMsg);
    notifyListeners();

    try {
      final data = await ApiService.sendMessage(
        prompt,
        sessionId: _currentSessionId,
        useRag: _useRag,
      );

      _currentSessionId = data['session_id'];
      final idx = _messages.indexOf(loadingMsg);
      _messages[idx] = ChatMessage(
        role: 'assistant',
        content: data['judgment']?['best_llm'] ?? '',
        llmResponses: data['responses'],
        judgment: data['judgment'],
      );

      // Update session list
      await loadHistory();
    } catch (e) {
      final idx = _messages.indexOf(loadingMsg);
      _messages[idx] = ChatMessage(
        role: 'assistant',
        content: 'Error: $e',
      );
    }
    notifyListeners();
  }

  Future<void> archiveSession(int sessionId) async {
    await ApiService.archiveSession(sessionId);
    await loadHistory();
  }

  Future<void> deleteSession(int sessionId) async {
    await ApiService.deleteSession(sessionId);
    if (_currentSessionId == sessionId) {
      await newChat();
    }
    await loadHistory();
  }

  Future<void> loadFiles() async {
    try {
      _files = List<Map<String, dynamic>>.from(await ApiService.getFiles());
      notifyListeners();
    } catch (e) {
      debugPrint('Files error: $e');
    }
  }

  Future<void> deleteFile(int fileId) async {
    await ApiService.deleteFile(fileId);
    await loadFiles();
  }
}
