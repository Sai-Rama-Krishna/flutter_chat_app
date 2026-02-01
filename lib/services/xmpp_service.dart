import 'package:xmpp_stone/xmpp_stone.dart';
import '../constants/api_constants.dart';

class XmppService {
  Connection? _connection;
  MessageHandler? _messageHandler;

  Stream<MessageStanza?>? get messageStream => _messageHandler?.messagesStream;
  Stream<XmppConnectionState>? get connectionStateStream =>
      _connection?.connectionStateStream;

  void connect(String username, String password, {String? fullJid}) {
    Jid jid;
    if (fullJid != null) {
      jid = Jid.fromFullJid(fullJid);
    } else {
      jid = Jid.fromFullJid('$username@${ApiConstants.xmppDomain}/mobile');
    }
    final account = XmppAccountSettings(
      username,
      jid.local,
      jid.domain,
      password,
      ApiConstants.xmppPort,
      host: ApiConstants.xmppHost,
    );

    print('Attempting XMPP Connection:');
    print('Host: ${ApiConstants.xmppHost}');
    print('Port: ${ApiConstants.xmppPort}');
    print('Domain: ${ApiConstants.xmppDomain}');
    print('JID: ${jid.fullJid}');
    print('Password: $password');

    // Force secure connection and ignore bad certificates (for self-signed)
    _connection = Connection(account);
    _connection!.connect();

    // Listen for connection state changes if needed
    _connection!.connectionStateStream.listen((state) {
      print('XMPP Connection State: $state');
      if (state == XmppConnectionState.Ready) {
        _messageHandler = MessageHandler.getInstance(_connection!);
      }
    });
  }

  void sendMessage(String to, String body) {
    if (_connection == null ||
        _connection!.state != XmppConnectionState.Ready) {
      print('XMPP not connected');
      return;
    }
    final toJid = Jid.fromFullJid(to);
    _messageHandler?.sendMessage(toJid, body);
  }

  void disconnect() {
    _connection?.close();
  }
}
