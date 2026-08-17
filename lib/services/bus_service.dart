import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';

class BusService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseDatabase _rtdb = FirebaseDatabase.instance;

  // =====================================================
  // BUS REGISTRATION (Firestore)
  // =====================================================

  /// Register a new bus in Firestore
  Future<void> registerBus({
    required String busId,
    required String busName,
    required String routeName,
    String? driverName,
    String? plateNumber,
  }) async {
    // Check if bus ID already exists
    final existing = await _firestore.collection('buses').doc(busId).get();
    if (existing.exists) {
      throw 'A bus with ID "$busId" already exists.';
    }

    await _firestore.collection('buses').doc(busId).set({
      'busId': busId,
      'busName': busName,
      'routeName': routeName,
      'driverName': driverName ?? '',
      'plateNumber': plateNumber ?? '',
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Update an existing bus
  Future<void> updateBus({
    required String busId,
    required Map<String, dynamic> data,
  }) async {
    await _firestore.collection('buses').doc(busId).update(data);
  }

  /// Delete a bus
  Future<void> deleteBus(String busId) async {
    await _firestore.collection('buses').doc(busId).delete();
  }

  /// Get all registered buses stream
  Stream<QuerySnapshot> getBusesStream() {
    return _firestore
        .collection('buses')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  /// Get single bus data
  Future<Map<String, dynamic>?> getBusData(String busId) async {
    final doc = await _firestore.collection('buses').doc(busId).get();
    if (doc.exists) {
      return doc.data();
    }
    return null;
  }

  /// Get bus count
  Future<int> getBusCount() async {
    final snapshot = await _firestore.collection('buses').count().get();
    return snapshot.count ?? 0;
  }

  // =====================================================
  // LIVE BUS LOCATION (Realtime Database)
  //
  // Arduino ESP8266 writes to: /busTracker/{busId}/
  //   ├── latitude: double
  //   ├── longitude: double
  //   ├── speed: double
  //   ├── satellites: int
  //   ├── online: bool
  //   └── timestamp: int
  // =====================================================

  /// Stream live location for a specific bus from RTDB
  Stream<DatabaseEvent> getBusLocationStream(String busId) {
    return _rtdb.ref('busTracker/$busId').onValue;
  }

  /// Get current location snapshot for a bus
  Future<Map<String, dynamic>?> getBusLocation(String busId) async {
    final snapshot = await _rtdb.ref('busTracker/$busId').get();
    if (snapshot.exists) {
      return Map<String, dynamic>.from(snapshot.value as Map);
    }
    return null;
  }

  /// Stream all buses' locations from RTDB
  Stream<DatabaseEvent> getAllBusLocationsStream() {
    return _rtdb.ref('busTracker').onValue;
  }

  // =====================================================
  // USER MANAGEMENT (Firestore)
  // =====================================================

  /// Get all users stream
  Stream<QuerySnapshot> getUsersStream() {
    return _firestore
        .collection('users')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  /// Get user count
  Future<int> getUserCount() async {
    final snapshot = await _firestore.collection('users').count().get();
    return snapshot.count ?? 0;
  }

  /// Update user role
  Future<void> updateUserRole(String uid, String role) async {
    await _firestore.collection('users').doc(uid).update({'role': role});
  }

  /// Delete user from Firestore
  Future<void> deleteUser(String uid) async {
    await _firestore.collection('users').doc(uid).delete();
  }
}
