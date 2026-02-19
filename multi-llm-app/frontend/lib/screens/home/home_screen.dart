import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/theme_provider.dart';
import '../chat/chat_screen.dart';
import '../profile/profile_screen.dart';
import '../files/files_screen.dart';
import '../history/history_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  bool _sidebarExpanded = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ChatProvider>().loadHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeProvider>().isDark;
    final auth = context.watch<AuthProvider>();
    final chat = context.watch<ChatProvider>();

    final bg = isDark ? const Color(0xFF0D0D0D) : const Color(0xFFF7F7F8);
    final sidebarBg = isDark ? const Color(0xFF111111) : const Color(0xFFEEEEEE);

    return Scaffold(
      backgroundColor: bg,
      body: Row(
        children: [
          // Sidebar
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: _sidebarExpanded ? 260 : 60,
            color: sidebarBg,
            child: Column(
              children: [
                // Header
                Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          gradient: const LinearGradient(colors: [Color(0xFF0A84FF), Color(0xFF5E5CE6)]),
                        ),
                        child: const Icon(Icons.auto_awesome, color: Colors.white, size: 18),
                      ),
                      if (_sidebarExpanded) ...[
                        const SizedBox(width: 10),
                        const Text('MultiLLM', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.add, size: 20),
                          onPressed: () {
                            chat.newChat();
                            setState(() => _selectedIndex = 0);
                          },
                          tooltip: 'New Chat',
                        ),
                      ],
                    ],
                  ),
                ),

                const Divider(height: 1),

                // Nav items
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    children: [
                      _navItem(Icons.chat_bubble_outline, 'Chat', 0),
                      _navItem(Icons.history, 'History', 1),
                      _navItem(Icons.folder_open, 'Files', 2),

                      if (_sidebarExpanded) ...[
                        const Padding(
                          padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                          child: Text('RECENT CHATS', style: TextStyle(fontSize: 10, color: Colors.grey, letterSpacing: 1)),
                        ),
                        ...chat.sessions.take(8).map((s) => ListTile(
                          dense: true,
                          leading: const Icon(Icons.chat_bubble_outline, size: 16),
                          title: Text(
                            s['title'] ?? 'Chat',
                            style: const TextStyle(fontSize: 13),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          selected: chat.currentSessionId == s['id'],
                          onTap: () {
                            chat.selectSession(s['id']);
                            setState(() => _selectedIndex = 0);
                          },
                          trailing: PopupMenuButton(
                            icon: const Icon(Icons.more_horiz, size: 16),
                            itemBuilder: (_) => [
                              PopupMenuItem(value: 'archive', child: const Text('Archive')),
                              PopupMenuItem(value: 'delete', child: const Text('Delete', style: TextStyle(color: Colors.red))),
                            ],
                            onSelected: (val) {
                              if (val == 'archive') chat.archiveSession(s['id']);
                              if (val == 'delete') chat.deleteSession(s['id']);
                            },
                          ),
                        )),
                      ],
                    ],
                  ),
                ),

                const Divider(height: 1),

                // Bottom - Profile + Toggle
                _navItem(Icons.person_outline, 'Profile', 3),
                InkWell(
                  onTap: context.read<ThemeProvider>().toggleTheme,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(children: [
                      Icon(isDark ? Icons.light_mode : Icons.dark_mode, size: 20),
                      if (_sidebarExpanded) ...[
                        const SizedBox(width: 12),
                        Text(isDark ? 'Light Mode' : 'Dark Mode'),
                      ],
                    ]),
                  ),
                ),
                InkWell(
                  onTap: () async {
                    await context.read<AuthProvider>().logout();
                    if (mounted) Navigator.pushReplacementNamed(context, '/login');
                  },
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                    child: Row(children: [
                      const Icon(Icons.logout, size: 20, color: Colors.red),
                      if (_sidebarExpanded) ...[
                        const SizedBox(width: 12),
                        const Text('Logout', style: TextStyle(color: Colors.red)),
                      ],
                    ]),
                  ),
                ),
              ],
            ),
          ),

          // Toggle sidebar button
          GestureDetector(
            onTap: () => setState(() => _sidebarExpanded = !_sidebarExpanded),
            child: Container(
              width: 16,
              color: sidebarBg,
              child: Center(
                child: Icon(
                  _sidebarExpanded ? Icons.chevron_left : Icons.chevron_right,
                  size: 14,
                  color: Colors.grey,
                ),
              ),
            ),
          ),

          // Main content
          Expanded(
            child: [
              const ChatScreen(),
              const HistoryScreen(),
              const FilesScreen(),
              const ProfileScreen(),
            ][_selectedIndex],
          ),
        ],
      ),
    );
  }

  Widget _navItem(IconData icon, String label, int index) {
    final selected = _selectedIndex == index;
    return ListTile(
      leading: Icon(icon, size: 20, color: selected ? const Color(0xFF0A84FF) : null),
      title: _sidebarExpanded ? Text(label, style: TextStyle(color: selected ? const Color(0xFF0A84FF) : null)) : null,
      selected: selected,
      onTap: () => setState(() => _selectedIndex = index),
    );
  }
}
