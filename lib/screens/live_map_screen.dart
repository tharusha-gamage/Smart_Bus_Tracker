import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/bus_service.dart';
import 'seat_booking_screen.dart';

class LiveMapScreen extends StatefulWidget {
  final String? initialBusId;

  const LiveMapScreen({super.key, this.initialBusId});

  @override
  State<LiveMapScreen> createState() => _LiveMapScreenState();
}

class _LiveMapScreenState extends State<LiveMapScreen> {
  final MapController _mapController = MapController();
  final BusService _busService = BusService();

  // Default center (Colombo, Sri Lanka, adaptable to any region)
  final LatLng _mapCenter = const LatLng(6.927079, 79.861244);
  Map<String, dynamic> _registeredBuses = {};
  String? _selectedBusId;

  @override
  void initState() {
    super.initState();
    _loadRegisteredBuses();
    _selectedBusId = widget.initialBusId;
  }

  Future<void> _loadRegisteredBuses() async {
    final snapshot = await FirebaseFirestore.instance.collection('buses').get();
    Map<String, dynamic> map = {};
    for (var doc in snapshot.docs) {
      map[doc.id] = doc.data();
    }
    if (mounted) {
      setState(() {
        _registeredBuses = map;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 1. Map View
          StreamBuilder<DatabaseEvent>(
            stream: _busService.getAllBusLocationsStream(),
            builder: (context, snapshot) {
              List<Marker> markers = [];
              Map<String, dynamic> allTelemetry = {};

              if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
                final rawData = snapshot.data!.snapshot.value;
                if (rawData is Map) {
                  rawData.forEach((key, val) {
                    if (val is Map) {
                      final busId = key.toString();
                      final telemetry = Map<String, dynamic>.from(val);
                      allTelemetry[busId] = telemetry;

                      final double lat = (telemetry['latitude'] ?? 0.0).toDouble();
                      final double lng = (telemetry['longitude'] ?? 0.0).toDouble();
                      final bool isOnline = telemetry['online'] == true;

                      if (lat != 0.0 && lng != 0.0) {
                        final point = LatLng(lat, lng);
                        final busMeta = _registeredBuses[busId] ?? {};
                        final busName = busMeta['busName'] ?? 'Bus';

                        markers.add(
                          Marker(
                            point: point,
                            width: 110,
                            height: 85,
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedBusId = busId;
                                });
                                _mapController.move(point, 15);
                              },
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Bus Name & ID Label Badge
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0F0C29)
                                          .withValues(alpha: 0.9),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: isOnline
                                            ? const Color(0xFF667EEA)
                                            : Colors.white24,
                                        width: 1,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black
                                              .withValues(alpha: 0.4),
                                          blurRadius: 6,
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          busName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.outfit(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                        Text(
                                          'ID: $busId',
                                          style: GoogleFonts.inter(
                                            fontSize: 9,
                                            color: const Color(0xFF667EEA),
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 3),

                                  // Bus Icon Circle
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 300),
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isOnline
                                          ? const Color(0xFF667EEA)
                                          : Colors.grey.shade800,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: _selectedBusId == busId ? 2.5 : 1.5,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: (isOnline
                                                  ? const Color(0xFF667EEA)
                                                  : Colors.black)
                                              .withValues(alpha: 0.5),
                                          blurRadius: 10,
                                          spreadRadius: 1,
                                        ),
                                      ],
                                    ),
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Icon(
                                          Icons.directions_bus_rounded,
                                          color: Colors.white,
                                          size: _selectedBusId == busId ? 26 : 22,
                                        ),
                                        if (isOnline)
                                          Positioned(
                                            right: 2,
                                            top: 2,
                                            child: Container(
                                              width: 8,
                                              height: 8,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: const Color(0xFF10B981),
                                                border: Border.all(
                                                    color: Colors.white, width: 1),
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
                    }
                  });
                }
              }

              return FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _mapCenter,
                  initialZoom: 13.0,
                  maxZoom: 18.0,
                  minZoom: 3.0,
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.bustracker',
                  ),
                  MarkerLayer(markers: markers),
                ],
              );
            },
          ),

          // 2. Top Header Bar
          Positioned(
            top: 50,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: const Color(0xFF0F0C29).withValues(alpha: 0.9),
                border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 20,
                  ),
                ],
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.arrow_back_ios_new,
                          color: Colors.white, size: 18),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Live Bus Map',
                          style: GoogleFonts.outfit(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Real-time GPS tracking',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: Colors.white54,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. Selected Bus Detail Sheet Popup (Bottom)
          if (_selectedBusId != null)
            Positioned(
              bottom: 24,
              left: 20,
              right: 20,
              child: _buildBusDetailPopup(_selectedBusId!),
            ),
        ],
      ),
    );
  }

  Widget _buildBusDetailPopup(String busId) {
    final busMeta = _registeredBuses[busId] ?? {};
    final busName = busMeta['busName'] ?? 'Bus $busId';
    final routeName = busMeta['routeName'] ?? 'Active Route';

    return StreamBuilder<DatabaseEvent>(
      stream: _busService.getBusLocationStream(busId),
      builder: (context, snapshot) {
        Map<String, dynamic> telemetry = {};
        if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
          final val = snapshot.data!.snapshot.value;
          if (val is Map) telemetry = Map<String, dynamic>.from(val);
        }

        final bool isOnline = telemetry['online'] == true;
        final double speed = (telemetry['speed'] ?? 0.0).toDouble();
        final double lat = (telemetry['latitude'] ?? 0.0).toDouble();
        final double lng = (telemetry['longitude'] ?? 0.0).toDouble();
        final int sats = (telemetry['satellites'] ?? 0).toInt();

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1A1744), Color(0xFF2D2B55)],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.4),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF667EEA).withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.directions_bus_rounded,
                              color: Color(0xFF667EEA), size: 24),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                busName,
                                style: GoogleFonts.outfit(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                'Route: $routeName',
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
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white54),
                    onPressed: () => setState(() => _selectedBusId = null),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildMetric('Status', isOnline ? 'ONLINE' : 'OFFLINE',
                      isOnline ? const Color(0xFF10B981) : Colors.orange),
                  _buildMetric('Speed', '${speed.toStringAsFixed(1)} km/h',
                      const Color(0xFF667EEA)),
                  _buildMetric('Satellites', '$sats', Colors.purpleAccent),
                ],
              ),
              if (lat != 0.0 && lng != 0.0) ...[
                const SizedBox(height: 12),
                Text(
                  'GPS: ${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}',
                  style: GoogleFonts.inter(fontSize: 11, color: Colors.white38),
                ),
              ],
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF667EEA), Color(0xFF764BA2)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF667EEA).withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: MaterialButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => SeatBookingScreen(
                          busId: busId,
                          busName: busName,
                          routeName: routeName,
                        ),
                      ),
                    );
                  },
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.event_seat_rounded,
                          color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Book Seats for this Bus',
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMetric(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.inter(fontSize: 11, color: Colors.white38),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.outfit(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
