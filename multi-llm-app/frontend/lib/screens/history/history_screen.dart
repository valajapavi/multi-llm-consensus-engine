import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/chat_provider.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) => context.read<ChatProvider>().loadHistory());
  }

  @override
  Widget build(BuildContext context) {
    final chat = context.watch<ChatProvider>();
    return Column(children: [
      AppBar(
        title: const Text('History'),
        automaticallyImplyLeading: false,
        bottom: TabBar(controller: _tabs, tabs: const [Tab(text: 'Recent'), Tab(text: 'Archived')]),
      ),
      Expanded(
        child: TabBarView(controller: _tabs, children: [
          _SessionList(sessions: chat.sessions.where((s) => s['is_archived'] == false).toList()),
          _ArchivedList(),
        ]),
      ),
    ]);
  }

  @override
  void dispose() { _tabs.dispose(); super.dispose(); }
}

class _SessionList extends StatelessWidget {
  final List<Map<String, dynamic>> sessions;
  const _SessionList({required this.sessions});

  @override
  Widget build(BuildContext context) {
    final chat = context.read<ChatProvider>();
    if (sessions.isEmpty) {
      return const Center(child: Text('No chat history yet', style: TextStyle(color: Colors.grey)));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: sessions.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (ctx, i) {
        final s = sessions[i];
        return ListTile(
          leading: const Icon(Icons.chat_bubble_outline),
          title: Text(s['title'] ?? 'Chat', maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(s['updated_at'] ?? '', style: const TextStyle(fontSize: 11)),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(icon: const Icon(Icons.archive_outlined, size: 18), onPressed: () => chat.archiveSession(s['id'])),
            IconButton(icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red), onPressed: () => chat.deleteSession(s['id'])),
          ]),
          onTap: () => chat.selectSession(s['id']),
        );
      },
    );
  }
}

class _ArchivedList extends StatefulWidget {
  @override
  State<_ArchivedList> createState() => _ArchivedListState();
}

class _ArchivedListState extends State<_ArchivedList> {
  List<dynamic> _archived = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() async {
    try {
      final data = await Future.delayed(Duration.zero, () async {
        // Load archived from API
        return <dynamic>[];
      });
      setState(() => _archived = data);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (_archived.isEmpty) {
      return const Center(child: Text('No archived chats', style: TextStyle(color: Colors.grey)));
    }
    return ListView.builder(
      itemCount: _archived.length,
      itemBuilder: (ctx, i) => ListTile(title: Text(_archived[i]['title'] ?? 'Chat')),
    );
  }
}
