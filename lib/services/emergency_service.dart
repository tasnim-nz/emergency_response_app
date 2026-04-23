import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'sqlite_helper.dart';
import '../models/incident.dart';

class EmergencyService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Save emergency report to Firestore
  static Future<void> saveEmergency({
    required String type,
    required String description,
    required double latitude,
    required double longitude,
    String? imageUrl,
  }) async {
    try {
      final userId = _auth.currentUser?.uid ?? 'anonymous_user';
      final userEmail = _auth.currentUser?.email ?? 'anonymous@example.com';

      await _firestore.collection('emergencies_feed').add({
        'type': type,
        'description': description,
        'userId': userId,
        'userEmail': userEmail,
        'lat': latitude,
        'lng': longitude,
        'imageUrl': imageUrl,
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'active', // active, resolved, etc.
        'createdAt': DateTime.now().toIso8601String(),
      });

      // Save to SQLite
      final incident = Incident(
        type: type,
        description: description,
        userId: userId,
        timestampMillis: DateTime.now().millisecondsSinceEpoch,
        lat: latitude,
        lng: longitude,
        imageUrl: imageUrl,
      );
      await SqliteHelper().insertIncident(incident);
      print('✅ Emergency saved to SQLite');

      print('✅ Emergency saved to Firestore');
    } catch (e) {
      print('❌ Error saving emergency: $e');
      rethrow;
    }
  }

  /// Get real-time stream of emergencies ordered by timestamp
  static Stream<QuerySnapshot> getEmergenciesFeed() {
    try {
      return _firestore
          .collection('emergencies_feed')
          .orderBy('timestamp', descending: true)
          .snapshots();
    } catch (e) {
      print('❌ Error getting emergencies feed: $e');
      rethrow;
    }
  }

  /// Get emergencies with a limit
  static Stream<QuerySnapshot> getEmergenciesFeedWithLimit(int limit) {
    try {
      return _firestore
          .collection('emergencies_feed')
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .snapshots();
    } catch (e) {
      print('❌ Error getting emergencies feed: $e');
      rethrow;
    }
  }

  /// Get emergencies by type filter
  static Stream<QuerySnapshot> getEmergenciesByType(String type) {
    try {
      return _firestore
          .collection('emergencies_feed')
          .where('type', isEqualTo: type)
          .orderBy('timestamp', descending: true)
          .snapshots();
    } catch (e) {
      print('❌ Error getting emergencies by type: $e');
      rethrow;
    }
  }

  /// Get emergencies within a certain radius (approximate filter on client side)
  static Stream<QuerySnapshot> getEmergenciesNearLocation({
    required double latitude,
    required double longitude,
    double radiusInKm = 10,
  }) {
    try {
      // Note: Firestore doesn't support geographic queries natively.
      // For production, use GeoFirestore or Cloud Functions.
      // This is a simple fetch-all approach; filter on client side if needed.
      return _firestore
          .collection('emergencies_feed')
          .orderBy('timestamp', descending: true)
          .snapshots();
    } catch (e) {
      print('❌ Error getting emergencies near location: $e');
      rethrow;
    }
  }

  /// Update emergency status
  static Future<void> updateEmergencyStatus(
    String emergencyId,
    String status,
  ) async {
    try {
      await _firestore.collection('emergencies_feed').doc(emergencyId).update({
        'status': status,
        'updatedAt': DateTime.now().toIso8601String(),
      });

      print('✅ Emergency status updated');
    } catch (e) {
      print('❌ Error updating emergency status: $e');
      rethrow;
    }
  }

  /// Delete emergency report (for testing/cleanup)
  static Future<void> deleteEmergency(String emergencyId) async {
    try {
      await _firestore.collection('emergencies_feed').doc(emergencyId).delete();

      print('✅ Emergency deleted');
    } catch (e) {
      print('❌ Error deleting emergency: $e');
      rethrow;
    }
  }
}
