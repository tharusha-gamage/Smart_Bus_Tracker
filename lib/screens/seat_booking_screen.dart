import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../services/booking_service.dart';

class SeatBookingScreen extends StatefulWidget {
  final String busId;
  final String busName;
  final String routeName;

  const SeatBookingScreen({
    super.key,
    required this.busId,
    required this.busName,
    required this.routeName,
  });

  @override
  State<SeatBookingScreen> createState() => _SeatBookingScreenState();
}

class _SeatBookingScreenState extends State<SeatBookingScreen> {
  final BookingService _bookingService = BookingService();
  final AuthService _authService = AuthService();

  DateTime _selectedDate = DateTime.now();
  final Set<String> _selectedSeats = {};
  bool _isBooking = false;
  final double _pricePerSeat = 500.0; // LKR 500 per seat

  // 32 seats layout (8 rows x 4 seats: A & B on left, C & D on right)
  final List<String> _seatRows = ['1', '2', '3', '4', '5', '6', '7', '8'];

  String get _formattedTravelDate {
    return '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Color(0xFF667EEA),
              onPrimary: Colors.white,
              surface: Color(0xFF1A1744),
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _selectedSeats.clear();
      });
    }
  }

  Future<void> _confirmBooking() async {
    if (_selectedSeats.isEmpty) return;

    final user = _authService.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to book seats.')),
      );
      return;
    }

    final userData = await _authService.getUserData(user.uid);
    final passengerName = userData?['name'] ?? 'Passenger';

    setState(() => _isBooking = true);

    try {
      final double totalFare = _selectedSeats.length * _pricePerSeat;
      await _bookingService.createBooking(
        busId: widget.busId,
        busName: widget.busName,
        routeName: widget.routeName,
        userId: user.uid,
        passengerName: passengerName,
        seatNumbers: _selectedSeats.toList()..sort(),
        totalPrice: totalFare,
        travelDate: _formattedTravelDate,
      );

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                colors: [Color(0xFF1A1744), Color(0xFF2D2B55)],
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_circle_rounded,
                      color: Color(0xFF10B981), size: 48),
                ),
                const SizedBox(height: 18),
                Text(
                  'Booking Confirmed!',
                  style: GoogleFonts.outfit(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Seats: ${_selectedSeats.join(', ')}\nDate: $_formattedTravelDate\nTotal: LKR ${totalFare.toStringAsFixed(0)}',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: Colors.white70,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  height: 46,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                    ),
                  ),
                  child: MaterialButton(
                    onPressed: () {
                      Navigator.pop(ctx); // Close dialog
                      Navigator.pop(context); // Go back home
                    },
                    child: Text(
                      'Done',
                      style: GoogleFonts.inter(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isBooking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final double totalPrice = _selectedSeats.length * _pricePerSeat;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF0F0C29),
              Color(0xFF302B63),
              Color(0xFF24243E),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new,
                            color: Colors.white70, size: 18),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.busName,
                            style: GoogleFonts.outfit(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            widget.routeName,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: Colors.white54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Date Picker Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: GestureDetector(
                  onTap: _selectDate,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFF667EEA).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.calendar_today_rounded,
                                color: Color(0xFF667EEA), size: 18),
                            const SizedBox(width: 10),
                            Text(
                              'Travel Date: $_formattedTravelDate',
                              style: GoogleFonts.inter(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'Change',
                          style: GoogleFonts.inter(
                            color: const Color(0xFF667EEA),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Seat Legend
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildLegendItem('Available', Colors.white24, Colors.white),
                  const SizedBox(width: 20),
                  _buildLegendItem(
                      'Selected', const Color(0xFF667EEA), Colors.white),
                  const SizedBox(width: 20),
                  _buildLegendItem('Booked', Colors.redAccent.withValues(alpha: 0.4),
                      Colors.white38),
                ],
              ),
              const SizedBox(height: 16),

              // Bus Seat Layout Grid
              Expanded(
                child: StreamBuilder<List<String>>(
                  stream: _bookingService.streamBookedSeats(
                      widget.busId, _formattedTravelDate),
                  builder: (context, snapshot) {
                    final List<String> bookedSeats = snapshot.data ?? [];

                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 24),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        color: Colors.white.withValues(alpha: 0.04),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.1)),
                      ),
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            // Driver Cabin Header
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              margin: const EdgeInsets.only(bottom: 20),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.drive_eta_rounded,
                                      color: Colors.white38, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                    'DRIVER CABIN',
                                    style: GoogleFonts.inter(
                                      color: Colors.white38,
                                      fontSize: 12,
                                      letterSpacing: 2,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Rows of seats
                            ..._seatRows.map((rowNum) {
                              final seatA = '${rowNum}A';
                              final seatB = '${rowNum}B';
                              final seatC = '${rowNum}C';
                              final seatD = '${rowNum}D';

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    // Left 2 seats (A & B)
                                    Row(
                                      children: [
                                        _buildSeatButton(seatA, bookedSeats),
                                        const SizedBox(width: 8),
                                        _buildSeatButton(seatB, bookedSeats),
                                      ],
                                    ),
                                    // Center Aisle
                                    Text(
                                      rowNum,
                                      style: GoogleFonts.inter(
                                        color: Colors.white24,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    // Right 2 seats (C & D)
                                    Row(
                                      children: [
                                        _buildSeatButton(seatC, bookedSeats),
                                        const SizedBox(width: 8),
                                        _buildSeatButton(seatD, bookedSeats),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Bottom Booking Summary Bar
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F0C29).withValues(alpha: 0.95),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.1)),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${_selectedSeats.length} Seat(s) Selected',
                          style: GoogleFonts.inter(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'LKR ${totalPrice.toStringAsFixed(0)}',
                          style: GoogleFonts.outfit(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      height: 48,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: _selectedSeats.isNotEmpty
                            ? const LinearGradient(
                                colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                              )
                            : LinearGradient(
                                colors: [
                                  Colors.grey.shade800,
                                  Colors.grey.shade800
                                ],
                              ),
                        boxShadow: _selectedSeats.isNotEmpty
                            ? [
                                BoxShadow(
                                  color: const Color(0xFF667EEA)
                                      .withValues(alpha: 0.3),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ]
                            : [],
                      ),
                      child: MaterialButton(
                        onPressed: (_selectedSeats.isEmpty || _isBooking)
                            ? null
                            : _confirmBooking,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: _isBooking
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white),
                                ),
                              )
                            : Text(
                                'Book Now',
                                style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSeatButton(String seatId, List<String> bookedSeats) {
    final bool isBooked = bookedSeats.contains(seatId);
    final bool isSelected = _selectedSeats.contains(seatId);

    Color bgColor = Colors.white.withValues(alpha: 0.08);
    Color borderColor = Colors.white.withValues(alpha: 0.15);
    Color textColor = Colors.white70;

    if (isBooked) {
      bgColor = Colors.redAccent.withValues(alpha: 0.2);
      borderColor = Colors.redAccent.withValues(alpha: 0.4);
      textColor = Colors.redAccent.withValues(alpha: 0.5);
    } else if (isSelected) {
      bgColor = const Color(0xFF667EEA);
      borderColor = const Color(0xFF764BA2);
      textColor = Colors.white;
    }

    return GestureDetector(
      onTap: isBooked
          ? null
          : () {
              setState(() {
                if (isSelected) {
                  _selectedSeats.remove(seatId);
                } else {
                  _selectedSeats.add(seatId);
                }
              });
            },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: borderColor, width: isSelected ? 2 : 1),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF667EEA).withValues(alpha: 0.4),
                    blurRadius: 8,
                  ),
                ]
              : [],
        ),
        child: Center(
          child: Text(
            seatId,
            style: GoogleFonts.inter(
              color: textColor,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color, Color textColor) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.inter(
            color: textColor,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
