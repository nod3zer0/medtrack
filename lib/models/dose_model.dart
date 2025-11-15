import 'package:json_annotation/json_annotation.dart';

import 'dose_status.dart';

part 'dose_model.g.dart';

@JsonSerializable()
class DoseModel {
  final String id;
  final String userId;
  final String medicationId;
  final String medicationName;
  final String dosage;
  final DateTime scheduledTime;
  final DateTime? takenAt;
  final DoseStatus status;

  DoseModel({
    required this.id,
    required this.userId,
    required this.medicationId,
    required this.medicationName,
    required this.dosage,
    required this.scheduledTime,
    this.takenAt,
    required this.status,
  });

  factory DoseModel.fromJson(Map<String, dynamic> json) => _$DoseModelFromJson(json);

  Map<String, dynamic> toJson() => _$DoseModelToJson(this);
}
