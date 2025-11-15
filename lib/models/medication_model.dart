import 'package:json_annotation/json_annotation.dart';

part 'medication_model.g.dart';

@JsonSerializable()
class MedicationModel {
  final String id;
  final String userId;
  final String name;
  final String dosage;
  final List<String> times;
  final String? notes;
  final DateTime createdAt;

  MedicationModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.dosage,
    required this.times,
    this.notes,
    required this.createdAt,
  });

  factory MedicationModel.fromJson(Map<String, dynamic> json) => _$MedicationModelFromJson(json);

  Map<String, dynamic> toJson() => _$MedicationModelToJson(this);
}
