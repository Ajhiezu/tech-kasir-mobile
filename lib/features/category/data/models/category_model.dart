import 'package:flutter/material.dart';

class CategoryModel {
  final String id;
  final String name;
  final int colorValue;
  final DateTime createdAt;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.createdAt,
  });

  Color get color => Color(colorValue);

  factory CategoryModel.fromMap(Map<String, dynamic> map) => CategoryModel(
        id: map['id'],
        name: map['name'],
        colorValue: map['color_value'] as int,
        createdAt: DateTime.parse(map['created_at']),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'color_value': colorValue,
        'created_at': createdAt.toIso8601String(),
      };

  CategoryModel copyWith({String? name, int? colorValue}) => CategoryModel(
        id: id,
        name: name ?? this.name,
        colorValue: colorValue ?? this.colorValue,
        createdAt: createdAt,
      );
}
