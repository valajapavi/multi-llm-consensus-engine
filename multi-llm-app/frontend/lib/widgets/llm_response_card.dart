import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

class LLMResponsePanel extends StatefulWidget {
  final List<dynamic> responses;
  final Map<String, dynamic> judgment;

  const LLMResponsePanel({super.key, required this.responses, required this.judgment});

  @override
  State<LLMResponsePanel> createState() => _LLMResponsePanelState();
}

class _LLMResponsePanelState extends State<LLMResponsePanel> {
  int _selected = 0;

  static const llmColors = {
    'Groq': Color(0xFFF97316),
    'Gemini': Color(0xFF4285F4),
    'HuggingFace': Color(0xFFFFBD00),
    'Ollama': Color(0xFF10B981),
  };

  static const llmIcons = {
    'Groq': '⚡',
    'Gemini': '♦',
    'HuggingFace': '🤗',
    'Ollama': '🦙',
  };

  Color _colorFor(String llmName) {
    for (final entry in llmColors.entries) {
      if (llmName.contains(entry.key)) return entry.value;
    }
    return const Color(0xFF8B5CF6);
  }

  String _iconFor(String llmName) {
    for (final entry in llmIcons.entries) {
      if (llmName.contains(entry.key)) return entry.value;
    }
    return '🤖';
  }

  @override
  Widget build(BuildContext context) {
    final bestLLM = widget.judgment['best_llm'] ?? '';
    final reasoning = widget.judgment['reasoning'] ?? '';
    final scores = widget.judgment['scores'] as Map<String, dynamic>? ?? {};

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Best answer badge
          if (bestLLM.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  _colorFor(bestLLM).withOpacity(0.15),
                  _colorFor(bestLLM).withOpacity(0.05),
                ]),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _colorFor(bestLLM).withOpacity(0.3)),
              ),
              child: Row(children: [
                Text(_iconFor(bestLLM), style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      const Text('⭐ Best Answer: ', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      Text(bestLLM, style: TextStyle(color: _colorFor(bestLLM), fontWeight: FontWeight.bold, fontSize: 13)),
                    ]),
                    if (reasoning.isNotEmpty)
                      Text(reasoning, style: const TextStyle(fontSize: 12, color: Colors.grey), maxLines: 2, overflow: TextOverflow.ellipsis),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 12),
          ],

          // Tab selector
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: widget.responses.asMap().entries.map((entry) {
                final i = entry.key;
                final r = entry.value as Map<String, dynamic>;
                final llmName = r['llm'] ?? 'LLM';
                final isBest = llmName == bestLLM;
                final isSelected = _selected == i;
                final color = _colorFor(llmName);

                return GestureDetector(
                  onTap: () => setState(() => _selected = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? color.withOpacity(0.15) : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: isSelected ? color : Colors.grey.withOpacity(0.3)),
                    ),
                    child: Row(children: [
                      Text(_iconFor(llmName), style: const TextStyle(fontSize: 14)),
                      const SizedBox(width: 6),
                      Text(
                        llmName.split(' ').first,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected ? color : null,
                        ),
                      ),
                      if (isBest) ...[
                        const SizedBox(width: 4),
                        const Text('⭐', style: TextStyle(fontSize: 12)),
                      ],
                    ]),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 12),

          // Response content
          if (_selected < widget.responses.length)
            Builder(builder: (_) {
              final r = widget.responses[_selected] as Map<String, dynamic>;
              return _ResponseCard(response: r, color: _colorFor(r['llm'] ?? ''), scores: scores);
            }),

          // Score comparison
          if (scores.isNotEmpty) ...[
            const SizedBox(height: 12),
            _ScoreBar(scores: scores, colorFor: _colorFor),
          ],
        ],
      ),
    );
  }
}

// Workaround for inline final in column
class _ResponseCardBuilder extends StatelessWidget {
  final Map<String, dynamic> response;
  final Color color;
  final Map<String, dynamic> scores;

  const _ResponseCardBuilder({required this.response, required this.color, required this.scores});

  @override
  Widget build(BuildContext context) {
    return _ResponseCard(response: response, color: color, scores: scores);
  }
}

class _ResponseCard extends StatelessWidget {
  final Map<String, dynamic> response;
  final Color color;
  final Map<String, dynamic> scores;

  const _ResponseCard({required this.response, required this.color, required this.scores});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final content = response['response'] ?? '';
    final isError = response['status'] == 'error';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A1A) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: isError
          ? Text(content, style: const TextStyle(color: Colors.redAccent))
          : MarkdownBody(
              data: content,
              styleSheet: MarkdownStyleSheet(
                p: const TextStyle(fontSize: 14, height: 1.6),
                code: TextStyle(
                  backgroundColor: isDark ? Colors.white10 : Colors.grey[100],
                  fontFamily: 'monospace',
                  fontSize: 13,
                ),
                codeblockDecoration: BoxDecoration(
                  color: isDark ? Colors.black26 : Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
    );
  }
}

class _ScoreBar extends StatelessWidget {
  final Map<String, dynamic> scores;
  final Color Function(String) colorFor;

  const _ScoreBar({required this.scores, required this.colorFor});

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      title: const Text('View Scores', style: TextStyle(fontSize: 13, color: Colors.grey)),
      tilePadding: EdgeInsets.zero,
      children: scores.entries.map((entry) {
        final llm = entry.key;
        final scoreData = entry.value as Map<String, dynamic>;
        final total = (scoreData['total'] ?? 0) as num;
        final color = colorFor(llm);
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            SizedBox(width: 120, child: Text(llm.split(' ').first, style: const TextStyle(fontSize: 12))),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: total / 40,
                  backgroundColor: color.withOpacity(0.1),
                  valueColor: AlwaysStoppedAnimation(color),
                  minHeight: 8,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text('$total/40', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ]),
        );
      }).toList(),
    );
  }
}
