import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreDocumentService {
  FirestoreDocumentService._();
  static final FirestoreDocumentService instance = FirestoreDocumentService._();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  String? get currentUid => FirebaseAuth.instance.currentUser?.uid;

  CollectionReference<Map<String, dynamic>> _userDocsCollection(String uid) {
    return _firestore.collection('users').doc(uid).collection('documents');
  }

  Stream<List<Map<String, dynamic>>> watchUserDocuments(String uid) {
    return _userDocsCollection(uid)
        .orderBy('createdAtMs', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = Map<String, dynamic>.from(doc.data());
        data['id'] = doc.id;
        return data;
      }).toList();
    });
  }

  Future<void> saveDocument({
    required String uid,
    required String docId,
    required Map<String, dynamic> data,
  }) async {
    final payload = Map<String, dynamic>.from(data);
    payload['id'] = docId;
    payload['ownerId'] = uid;
    payload['createdAtMs'] ??= DateTime.now().millisecondsSinceEpoch;
    payload['updatedAt'] = FieldValue.serverTimestamp();
    await _userDocsCollection(uid)
        .doc(docId)
        .set(payload, SetOptions(merge: true));
  }

  Future<void> deleteDocument({
    required String uid,
    required String docId,
  }) async {
    await _userDocsCollection(uid).doc(docId).delete();
  }

  Future<void> saveUserProfile({
    required String uid,
    required String name,
    required String baroInfo,
    String? email,
  }) async {
    await _firestore.collection('users').doc(uid).set(
      {
        'name': name,
        'baroInfo': baroInfo,
        'email': email ?? '',
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  Future<Map<String, String>?> loadUserProfile(String uid) async {
    try {
      final snap = await _firestore.collection('users').doc(uid).get();
      if (!snap.exists || snap.data() == null) return null;
      final data = snap.data()!;
      return {
        'name': (data['name'] ?? '').toString().trim(),
        'baroInfo': (data['baroInfo'] ?? '').toString().trim(),
        'email': (data['email'] ?? '').toString().trim(),
      };
    } catch (_) {
      return null;
    }
  }
}
