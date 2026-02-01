class User {
  final String id;
  final String email;
  final String? name; // Optional name
  final String? username; // Added username

  final String? xmppPassword;
  final String? xmppJid;

  User({
    required this.id,
    required this.email,
    this.name,
    this.username,
    this.xmppPassword,
    this.xmppJid,
  });

  factory User.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      throw const FormatException('User data is null');
    }
    return User(
      id: json['_id'] ?? json['id'] ?? '',
      email: json['email'] ?? '',
      name: json['name'],
      username: json['username'],
      xmppPassword: json['xmpp_password'] ?? json['password'],
      xmppJid: json['xmpp_jid'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'username': username,
      'xmpp_password': xmppPassword,
      'xmpp_jid': xmppJid,
    };
  }
}
