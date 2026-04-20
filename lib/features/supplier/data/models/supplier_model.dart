class SupplierModel {
  final String id;
  final String name;
  final String? contact;
  final String? address;
  final DateTime createdAt;

  const SupplierModel({
    required this.id,
    required this.name,
    this.contact,
    this.address,
    required this.createdAt,
  });

  factory SupplierModel.fromMap(Map<String, dynamic> map) => SupplierModel(
        id: map['id'],
        name: map['name'],
        contact: map['contact'],
        address: map['address'],
        createdAt: DateTime.parse(map['created_at']),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'contact': contact,
        'address': address,
        'created_at': createdAt.toIso8601String(),
      };

  SupplierModel copyWith({String? name, String? contact, String? address}) =>
      SupplierModel(
        id: id,
        name: name ?? this.name,
        contact: contact ?? this.contact,
        address: address ?? this.address,
        createdAt: createdAt,
      );
}
