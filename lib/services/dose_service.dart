import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/dose_model.dart';

class DoseService {
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String get _userId => _auth.currentUser!.uid;

  CollectionReference<DoseModel> get _dosesRef {
    return _firestore
        .collection('doses')
        .doc(_userId)
        .collection('items')
        .withConverter<DoseModel>(
          fromFirestore: (snapshot, _) => DoseModel.fromJson(snapshot.data()!),
          toFirestore: (dose, _) => dose.toJson(),
        );
  }

  Future<List<DoseModel>> getTodayDoses() async {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final snapshot = await _dosesRef
        .where('scheduledTime', isGreaterThanOrEqualTo: startOfDay.toIso8601String())
        .where('scheduledTime', isLessThan: endOfDay.toIso8601String())
        .get();

    return snapshot.docs.map((doc) => doc.data()).toList();
  }

  Future<void> markDoseAsTaken(String doseId) async {
    await _dosesRef.doc(doseId).update({
      'takenAt': DateTime.now().toIso8601String(),
      'status': 'taken',
    });
  }

  Future<List<DoseModel>> getDoseHistory({int days = 7}) async {
    final now = DateTime.now();
    final startDate = now.subtract(Duration(days: days));

    final snapshot = await _dosesRef
        .where('scheduledTime', isGreaterThanOrEqualTo: startDate.toIso8601String())
        .orderBy('scheduledTime', descending: true)
        .get();

    return snapshot.docs.map((doc) => doc.data()).toList();
  }

  Future<void> addDose(DoseModel dose) async {
    await _dosesRef.doc(dose.id).set(dose);
  }
}
