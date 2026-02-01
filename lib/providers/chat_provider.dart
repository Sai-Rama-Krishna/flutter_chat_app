import 'package:flutter/material.dart';
import 'package:xmpp_stone/xmpp_stone.dart' as xmpp;
import '../services/xmpp_service.dart';
import '../models/chat_message.dart';
import '../models/user.dart';
import '../constants/api_constants.dart';

class ChatProvider with ChangeNotifier {
  final XmppService _xmppService = XmppService();
  final List<ChatMessage> _messages = [];
  final Set<String> _activeChats = {};

  List<ChatMessage> get messages => _messages;
  List<String> get activeChats => _activeChats.toList();

  User? _currentUser;

  bool _isConnected = false;
  String _connectionStatus = 'Disconnected';

  bool get isConnected => _isConnected;
  String get connectionStatus => _connectionStatus;

  void connect(User user, String password) {
    _currentUser = user;
    // Fallback: if username is null, try part of email
    String username = user.username ?? user.email.split('@')[0];

    _xmppService.connect(username, password, fullJid: user.xmppJid);

    // Listen to connection state
    _xmppService.connectionStateStream?.listen((state) {
      if (state == xmpp.XmppConnectionState.Ready) {
        _isConnected = true;
        _connectionStatus = 'Online';
      } else if (state == xmpp.XmppConnectionState.Closed ||
          state == xmpp.XmppConnectionState.ForcefullyClosed) {
        _isConnected = false;
        _connectionStatus = 'Disconnected';
      } else if (state == xmpp.XmppConnectionState.SocketOpened) {
        _connectionStatus = 'Connecting...';
      } else {
        _connectionStatus = state.toString().split('.').last;
      }
      notifyListeners();
    });

    _listenForMessages();
  }

  void _listenForMessages() {
    _xmppService.messageStream?.listen((xmpp.MessageStanza? message) {
      if (message != null && message.body != null) {
        // Extract username from JID (user@domain/resource)
        final fromJid = message.fromJid;
        if (fromJid == null) return;

        final fromUsername = fromJid.local;

        if (!_activeChats.contains(fromUsername)) {
          _activeChats.add(fromUsername);
        }

        _messages.add(
          ChatMessage(
            id: message.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
            from: fromUsername,
            to: _currentUser?.username ?? 'me', // approximate
            body: message.body!,
            timestamp: DateTime.now(),
            isMe: false,
          ),
        );
        notifyListeners();
      }
    });
  }

  void sendMessage(String toUsername, String body) {
    if (_currentUser == null) return;

    final toJid = '$toUsername@${ApiConstants.xmppDomain}';
    _xmppService.sendMessage(toJid, body);

    if (!_activeChats.contains(toUsername)) {
      _activeChats.add(toUsername);
    }

    _messages.add(
      ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        from: _currentUser?.username ?? 'me',
        to: toUsername,
        body: body,
        timestamp: DateTime.now(),
        isMe: true,
      ),
    );
    notifyListeners();
  }

  // Helper to get messages for a specific chat
  List<ChatMessage> getMessagesFor(String otherUsername) {
    return _messages
        .where(
          (msg) =>
              (msg.isMe && msg.to == otherUsername) ||
              (!msg.isMe && msg.from == otherUsername),
        )
        .toList();
  }
}
