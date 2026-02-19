import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import '../../providers/chat_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/llm_response_card.dart';
import '../../widgets/message_bubble.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _ctrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final SpeechToText _speech = SpeechToText();
  bool _isListening = false;
  bool _speechAvailable = false;

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  void _initSpeech() async {
    _speechAvailable = await _speech.initialize();
    setState(() {});
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatProvider>();
    final auth = context.watch<AuthProvider>();

    if (chat.messages.isNotEmpty) _scrollToBottom();

    return Column(
      children: [
        // Top bar
        Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: Colors.grey.withOpacity(0.1))),
          ),
          child: Row(
            children: [
              const Text('MultiLLM Chat', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
              const Spacer(),
              // RAG toggle
              Row(children: [
                const Text('Use Files (RAG)', style: TextStyle(fontSize: 13, color: Colors.grey)),
                const SizedBox(width: 8),
                Switch(
                  value: chat.useRag,
                  onChanged: (_) => chat.toggleRag(),
                  activeColor: const Color(0xFF0A84FF),
                ),
              ]),
            ],
          ),
        ),

        // Messages
        Expanded(
          child: chat.messages.isEmpty
              ? _buildWelcome(auth.user?['username'] ?? 'there')
              : ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.all(20),
                  itemCount: chat.messages.length,
                  itemBuilder: (ctx, i) {
                    final msg = chat.messages[i];
                    if (msg.role == 'user') {
                      return MessageBubble(message: msg.content, isUser: true);
                    }
                    if (msg.isLoading) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Row(children: [
                          SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                          SizedBox(width: 12),
                          Text('Querying all LLMs...', style: TextStyle(color: Colors.grey)),
                        ]),
                      );
                    }
                    return LLMResponsePanel(
                      responses: msg.llmResponses ?? [],
                      judgment: msg.judgment ?? {},
                    );
                  },
                ),
        ),

        // Input area
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: Colors.grey.withOpacity(0.1))),
          ),
          child: Column(children: [
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF1A1A1A)
                    : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.withOpacity(0.2)),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
              ),
              child: Column(children: [
                TextField(
                  controller: _ctrl,
                  maxLines: null,
                  style: const TextStyle(fontSize: 15),
                  decoration: const InputDecoration(
                    hintText: 'Ask anything... All LLMs will respond',
                    hintStyle: TextStyle(color: Colors.grey),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(16),
                  ),
                  onSubmitted: (_) => _send(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: Row(children: [
                    // File upload
                    IconButton(
                      icon: const Icon(Icons.attach_file, size: 20),
                      onPressed: _pickFile,
                      tooltip: 'Upload file',
                    ),
                    IconButton(
                      icon: const Icon(Icons.image, size: 20),
                      onPressed: _pickImage,
                      tooltip: 'Upload image',
                    ),
                    // Voice
                    if (_speechAvailable)
                      IconButton(
                        icon: Icon(
                          _isListening ? Icons.mic : Icons.mic_none,
                          color: _isListening ? Colors.red : null,
                          size: 20,
                        ),
                        onPressed: _toggleListening,
                        tooltip: 'Voice input',
                      ),
                    const Spacer(),
                    // Send
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      child: IconButton(
                        icon: const Icon(Icons.send_rounded),
                        color: const Color(0xFF0A84FF),
                        onPressed: chat.isLoading ? null : _send,
                      ),
                    ),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 8),
            Text(
              'Powered by Groq · Gemini · HuggingFace · Ollama',
              style: TextStyle(fontSize: 11, color: Colors.grey.withOpacity(0.6)),
            ),
          ]),
        ),
      ],
    );
  }

  Widget _buildWelcome(String name) {
    return Center(
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(
          width: 72, height: 72,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(colors: [Color(0xFF0A84FF), Color(0xFF5E5CE6)]),
          ),
          child: const Icon(Icons.auto_awesome, color: Colors.white, size: 36),
        ),
        const SizedBox(height: 20),
        Text('Hello, $name!', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text(
          'Ask any question — I\'ll query Groq, Gemini,\nHuggingFace & Ollama, then pick the best answer.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey, fontSize: 15, height: 1.5),
        ),
        const SizedBox(height: 32),
        Wrap(spacing: 12, runSpacing: 12, children: [
          _suggestionChip('Explain quantum computing'),
          _suggestionChip('Write a Python fibonacci function'),
          _suggestionChip('What is RAG in AI?'),
          _suggestionChip('Compare GPT-4 vs Claude'),
        ]),
      ]),
    );
  }

  Widget _suggestionChip(String text) {
    return ActionChip(
      label: Text(text, style: const TextStyle(fontSize: 13)),
      onPressed: () {
        _ctrl.text = text;
        _send();
      },
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }

  void _send() {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    _ctrl.clear();
    context.read<ChatProvider>().sendMessage(text);
  }

  void _toggleListening() async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
    } else {
      await _speech.listen(
        onResult: (result) {
          _ctrl.text = result.recognizedWords;
          if (result.finalResult) {
            setState(() => _isListening = false);
          }
        },
      );
      setState(() => _isListening = true);
    }
  }

  void _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'txt'],
    );
    if (result != null && result.files.single.path != null) {
      final file = File(result.files.single.path!);
      try {
        final data = await ApiService.uploadFile(file);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Uploaded: ${data['filename']} ${data['rag_indexed'] == true ? '(RAG indexed)' : ''}')),
          );
          context.read<ChatProvider>().loadFiles();
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload failed: $e')));
      }
    }
  }

  void _pickImage() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result != null && result.files.single.path != null) {
      final file = File(result.files.single.path!);
      try {
        final data = await ApiService.uploadFile(file);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Image uploaded: ${data['filename']}')));
          context.read<ChatProvider>().loadFiles();
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload failed: $e')));
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }
}
