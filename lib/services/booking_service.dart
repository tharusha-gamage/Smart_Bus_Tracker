import 'package:cloud_firestore/cloud_firestore.dart';

class BookingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection reference
  CollectionReference get _bookings => _firestore.collection('bookings');

  /// Create a new seat booking
  Future<String> createBooking({
    required String busId,
    required String busName,
    required String routeName,
    required String userId,
    required String passengerName,
    required List<String> seatNumbers,
    required double totalPrice,
    required String travelDate, // Format: YYYY-MM-DD
  }) async {
    // Verify seats aren't already booked for this bus and date
    final bookedSeats = await getBookedSeats(busId, travelDate);
    final overlaps =
        seatNumbers.where((seat) => bookedSeats.contains(seat)).toList();

    if (overlaps.isNotEmpty) {
      throw 'Seat(s) ${overlaps.join(', ')} already booked for this date!';
    }

    final docRef = await _bookings.add({
      'busId': busId,
      'busName': busName,
      'routeName': routeName,
      'userId': userId,
      'passengerName': passengerName,
      'seatNumbers': seatNumbers,
      'totalPrice': totalPrice,
      'travelDate': travelDate,
      'createdAt': FieldValue.serverTimestamp(),
      'createdAtMillis': DateTime.now().millisecondsSinceEpoch,
      'status': 'confirmed',
    });

    return docRef.id;
  }

  /// Stream booked seat numbers for a specific bus and date
  Stream<List<String>> streamBookedSeats(String busId, String travelDate) {
    return _bookings
        .where('busId', isEqualTo: busId)
        .snapshots()
        .map((snapshot) {
      List<String> booked = [];
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final String docTravelDate = data['travelDate'] ?? '';
        final String status = data['status'] ?? '';

        if (docTravelDate == travelDate && status == 'confirmed') {
          final seats = List<String>.from(data['seatNumbers'] ?? []);
          booked.addAll(seats);
        }
      }
      return booked;
    });
  }

  /// Get list of already booked seats for a bus on a travel date
  Future<List<String>> getBookedSeats(String busId, String travelDate) async {
    final snapshot = await _bookings.where('busId', isEqualTo: busId).get();

    List<String> booked = [];
    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final String docTravelDate = data['travelDate'] ?? '';
      final String status = data['status'] ?? '';

      if (docTravelDate == travelDate && status == 'confirmed') {
        final seats = List<String>.from(data['seatNumbers'] ?? []);
        booked.addAll(seats);
      }
    }
    return booked;
  }

  /// Stream user's personal bookings without composite index constraint
  Stream<QuerySnapshot> streamUserBookings(String userId) {
    return _bookings.where('userId', isEqualTo: userId).snapshots();
  }

  /// Stream all bookings (for Admin view)
  Stream<QuerySnapshot> streamAllBookings() {
    return _bookings.snapshots();
  }

  /// Cancel a booking
  Future<void> cancelBooking(String bookingId) async {
    await _bookings.doc(bookingId).update({'status': 'cancelled'});
  }
}
