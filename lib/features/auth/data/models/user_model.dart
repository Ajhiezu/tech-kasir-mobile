class UserModel {
  final String id;
  final String email;
  final String passwordHash;
  final String name;
  final DateTime createdAt;

  const UserModel({
    required this.id,
    required this.email,
    required this.passwordHash,
    required this.name,
    required this.createdAt,
  });

  factory UserModel.fromMap(Map<String, dynamic> map) => UserModel(
        id: map['id'],
        email: map['email'],
        passwordHash: map['password_hash'],
        name: map['name'],
        createdAt: DateTime.parse(map['created_at']),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'email': email,
        'password_hash': passwordHash,
        'name': name,
        'created_at': createdAt.toIso8601String(),
      };
}
