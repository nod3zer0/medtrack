// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dose_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DoseModel _$DoseModelFromJson(Map<String, dynamic> json) => DoseModel(
  id: json['id'] as String,
  userId: json['userId'] as String,
  medicationId: json['medicationId'] as String,
  medicationName: json['medicationName'] as String,
  dosage: json['dosage'] as String,
  scheduledTime: DateTime.parse(json['scheduledTime'] as String),
  takenAt: json['takenAt'] == null
      ? null
      : DateTime.parse(json['takenAt'] as String),
  status: $enumDecode(_$DoseStatusEnumMap, json['status']),
);

Map<String, dynamic> _$DoseModelToJson(DoseModel instance) => <String, dynamic>{
  'id': instance.id,
  'userId': instance.userId,
  'medicationId': instance.medicationId,
  'medicationName': instance.medicationName,
  'dosage': instance.dosage,
  'scheduledTime': instance.scheduledTime.toIso8601String(),
  'takenAt': instance.takenAt?.toIso8601String(),
  'status': _$DoseStatusEnumMap[instance.status]!,
};

const _$DoseStatusEnumMap = {
  DoseStatus.taken: 'taken',
  DoseStatus.pending: 'pending',
  DoseStatus.missed: 'missed',
};
