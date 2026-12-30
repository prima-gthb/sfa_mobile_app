class OwnerScope {
  const OwnerScope({required this.server, required this.user});

  final String server;
  final String user;

  bool get isValid => server.trim().isNotEmpty && user.trim().isNotEmpty;

  @override
  bool operator ==(Object other) =>
      other is OwnerScope && other.server == server && other.user == user;

  @override
  int get hashCode => Object.hash(server, user);

  @override
  String toString() => 'OwnerScope($server, $user)';
}
