import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final CollectionReference horses =
      FirebaseFirestore.instance.collection('horses');

  Future<void> addHorse({
    required String name,
    required String type,
    required int age,
    required String color,
    required String mark,
    required String ownerUid,
  }) async {
    await horses.add({
      'name': name,
      'type': type,
      'age': age,
      'color': color,
      'mark': mark,
      'ownerUid': ownerUid,
      'createdAt': Timestamp.now(),
    });
  }
}