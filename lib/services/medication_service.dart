import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/medication_model.dart';

class MedicationService {
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String get _userId => _auth.currentUser!.uid;

  CollectionReference<MedicationModel> get _medicationsRef {
    return _firestore
        .collection('medications')
        .doc(_userId)
        .collection('items')
        .withConverter<MedicationModel>(
          fromFirestore: (snapshot, _) => MedicationModel.fromJson(snapshot.data()!),
          toFirestore: (medication, _) => medication.toJson(),
        );
  }

  Future<void> addMedication(MedicationModel medication) async {
    await _medicationsRef.doc(medication.id).set(medication);
  }

  Future<List<MedicationModel>> getMedications() async {
    final snapshot = await _medicationsRef.get();
    return snapshot.docs.map((doc) => doc.data()).toList();
  }

  Stream<List<MedicationModel>> getMedicationsStream() {
    return _medicationsRef.snapshots().map(
          (snapshot) => snapshot.docs.map((doc) => doc.data()).toList(),
        );
  }

  Future<void> updateMedication(MedicationModel medication) async {
    await _medicationsRef.doc(medication.id).update(medication.toJson());
  }

  Future<void> deleteMedication(String id) async {
    await _medicationsRef.doc(id).delete();
  }
}
