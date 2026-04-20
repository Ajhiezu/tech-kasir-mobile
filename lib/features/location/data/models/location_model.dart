class LocationModel {
  final String id;
  final String name;
  final String? description;
  final DateTime createdAt;

  const LocationModel({
    required this.id,
    required this.name,
    this.description,
    required this.createdAt,
  });

  factory LocationModel.fromMap(Map<String, dynamic> map) => LocationModel(
        id: map['id'],
        name: map['name'],
        description: map['description'],
        createdAt: DateTime.parse(map['created_at']),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'description': description,
        'created_at': createdAt.toIso8601String(),
      };

  LocationModel copyWith({String? name, String? description}) => LocationModel(
        id: id,
        name: name ?? this.name,
        description: description ?? this.description,
        createdAt: createdAt,
      );
}
