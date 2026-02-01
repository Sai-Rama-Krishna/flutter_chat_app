import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../models/user.dart';
import '../../constants/app_colors.dart';
import 'chat_detail_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<User> _searchResults = [];
  String _searchMessage = ''; // Store backend message
  bool _isSearching = false;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _connectToXmpp();
    });
  }

  void _connectToXmpp() {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final chatProvider = Provider.of<ChatProvider>(context, listen: false);
    final user = authProvider.user;

    if (user != null && !chatProvider.isConnected) {
      if (user.xmppPassword != null) {
        chatProvider.connect(user, user.xmppPassword!);
      } else {
        print('XMPP Password missing for user: ${user.username}');
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
        _searchMessage = '';
        _isSearching = false;
      });
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 500), () async {
      if (query.length < 3) return;

      setState(() => _isSearching = true);
      final result = await Provider.of<AuthProvider>(
        context,
        listen: false,
      ).searchUsers(query);
      setState(() {
        _searchResults = result['users'];
        _searchMessage = result['message'];
        _isSearching = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false, // Remove back button
        title: Consumer<AuthProvider>(
          builder: (context, auth, _) {
            final user = auth.user;
            return Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.accentSecondary,
                  child: Text(
                    user?.name?[0].toUpperCase() ?? '?',
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.name ?? 'Chat',
                      style: const TextStyle(fontSize: 16),
                    ),
                    Consumer<ChatProvider>(
                      // Nested Consumer for XMPP status
                      builder: (context, chat, _) {
                        Color statusColor = Colors.grey;
                        if (chat.connectionStatus == 'Online') {
                          statusColor = Colors.greenAccent;
                        } else if (chat.connectionStatus == 'Disconnected') {
                          statusColor = Colors.redAccent;
                        } else {
                          statusColor = Colors.orangeAccent;
                        }

                        return Text(
                          chat.connectionStatus,
                          style: TextStyle(fontSize: 12, color: statusColor),
                        );
                      },
                    ),
                  ],
                ),
              ],
            );
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Provider.of<AuthProvider>(context, listen: false).logout();
              Navigator.pushReplacementNamed(context, '/');
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search users...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _onSearchChanged('');
                        },
                      )
                    : null,
              ),
              onChanged: _onSearchChanged,
            ),
          ),
          Expanded(
            child: _searchController.text.isNotEmpty
                ? _buildSearchResults()
                : Consumer<ChatProvider>(
                    builder: (context, chatProvider, child) {
                      final chats = chatProvider.activeChats;

                      if (chats.isEmpty) {
                        return const Center(
                          child: Text('No active chats. Search to start one!'),
                        );
                      }

                      return ListView.builder(
                        itemCount: chats.length,
                        itemBuilder: (context, index) {
                          final chatUser = chats[index];
                          return ListTile(
                            leading: CircleAvatar(
                              child: Text(chatUser[0].toUpperCase()),
                            ),
                            title: Text(chatUser),
                            onTap: () => _startChat(chatUser),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults() {
    if (_isSearching) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_searchResults.isEmpty) {
      return Center(
        child: Text(
          _searchMessage.isNotEmpty ? _searchMessage : 'No users found',
          style: const TextStyle(fontSize: 16),
        ),
      );
    }

    return ListView.builder(
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final user = _searchResults[index];
        return ListTile(
          leading: CircleAvatar(
            child: Text(user.username?[0].toUpperCase() ?? 'U'),
          ),
          title: Text(user.username ?? user.name ?? 'Unknown'),
          subtitle: Text(user.email),
          trailing: IconButton(
            icon: const Icon(Icons.message),
            onPressed: () => _startChat(user.username ?? ''),
          ),
        );
      },
    );
  }

  void _startChat(String username) {
    if (username.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatDetailScreen(username: username),
      ),
    );
  }
}
