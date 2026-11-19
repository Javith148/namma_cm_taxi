import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart' as ll;
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/location_service.dart';
import '../../models/ride_request_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/driver_duty_provider.dart';
import '../../providers/earnings_provider.dart';
import '../../providers/trip_provider.dart';
import 'widgets/active_ride_sheet.dart';
import 'widgets/duty_status_bar.dart';
import 'widgets/incoming_ride_dialog.dart';
import 'widgets/otp_verification_dialog.dart';
import 'widgets/ride_completed_dialog.dart';
import 'widgets/ride_in_progress_sheet.dart';

class DutyRadarScreen extends StatefulWidget {
  const DutyRadarScreen({super.key});

  @override
  State<DutyRadarScreen> createState() => _DutyRadarScreenState();
}

class _DutyRadarScreenState extends State<DutyRadarScreen> {
  final MapController _mapController = MapController();
  late ll.LatLng _driverPosition;

  @override
  void initState() {
    super.initState();
    _driverPosition = const ll.LatLng(11.0168, 76.9558); // Coimbatore default
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _fetchRealLocation();
      if (!mounted) return;
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final dutyProvider = Provider.of<DriverDutyProvider>(context, listen: false);
      final tripProvider = Provider.of<TripProvider>(context, listen: false);
      final earningsProv = Provider.of<EarningsProvider>(context, listen: false);

      // Load persisted earnings from local storage & sync live from database
      earningsProv.loadPersistedEarnings();
      earningsProv.fetchLiveEarnings(phone: authProvider.driverPhone);

      // Start polling backend for matching rides within 5km whenever online
      tripProvider.startIncomingPolling(
        isOnlineCheck: () => dutyProvider.isOnline,
        phoneGetter: () => authProvider.driverPhone,
        driverPosGetter: () => _driverPosition,
      );

      // If driver was already online, ensure 5s GPS stream starts immediately
      if (dutyProvider.isOnline && authProvider.isApproved) {
        earningsProv.startDutyTimer();
        dutyProvider.toggleOnline(
          online: true,
          authProvider: authProvider,
          tripProvider: tripProvider,
        );
      }
    });
  }

  void _fitRideBounds(ll.LatLng p1, ll.LatLng p2) {
    try {
      final bounds = LatLngBounds.fromPoints([p1, p2]);
      _mapController.fitCamera(
        CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.fromLTRB(50, 120, 50, 340)),
      );
    } catch (_) {}
  }

  Future<void> _fetchRealLocation() async {
    final dutyProvider = Provider.of<DriverDutyProvider>(context, listen: false);
    dutyProvider.setLoadingLocation(true);

    final address = await LocationService.requestAndGetRealLocation(context);
    if (!mounted) return;

    if (LocationService.lastLatitude != null && LocationService.lastLongitude != null) {
      final pos = ll.LatLng(LocationService.lastLatitude!, LocationService.lastLongitude!);
      setState(() => _driverPosition = pos);
      _mapController.move(pos, 15.5);
      final auth = Provider.of<AuthProvider>(context, listen: false);
      dutyProvider.setLocation(
        lat: pos.latitude,
        lng: pos.longitude,
        address: address ?? 'Gandhipuram, Coimbatore',
        city: auth.driver?.district ?? LocationService.lastCity,
        area: auth.driver?.area ?? 'Gandhipuram',
      );
    }
    dutyProvider.setLoadingLocation(false);
  }

  void _zoomIn() {
    final currentZoom = _mapController.camera.zoom;
    if (currentZoom < 19) {
      _mapController.move(_driverPosition, currentZoom + 1);
    }
  }

  void _zoomOut() {
    final currentZoom = _mapController.camera.zoom;
    if (currentZoom > 4) {
      _mapController.move(_driverPosition, currentZoom - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final dutyProvider = Provider.of<DriverDutyProvider>(context);
    final tripProvider = Provider.of<TripProvider>(context);
    final earningsProvider = Provider.of<EarningsProvider>(context);

    final currentRide = tripProvider.currentRide;
    final rideStatus = tripProvider.rideStatus;
    if (dutyProvider.currentLat != 0 && dutyProvider.currentLng != 0) {
      _driverPosition = ll.LatLng(dutyProvider.currentLat, dutyProvider.currentLng);
    }

    if (tripProvider.wasRideCancelledByPassenger) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (tripProvider.wasRideCancelledByPassenger) {
          tripProvider.dismissCancelledByPassengerAlert();
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                children: const [
                  Icon(Icons.cancel_outlined, color: Colors.red, size: 28),
                  SizedBox(width: 10),
                  Text('Ride Cancelled', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
              content: const Text(
                'பயணி இந்த சவாரியை ரத்து செய்துவிட்டார்.\n\nThe passenger has cancelled this ride request.',
                style: TextStyle(fontSize: 14, color: Colors.black87),
              ),
              actions: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFC72C),
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('சரி / OK', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          );
        }
      });
    }

    // Markers for Map
    final List<Marker> markers = [];

    // 1. Driver Location Marker
    markers.add(
      Marker(
        point: _driverPosition,
        width: 60,
        height: 60,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (dutyProvider.isOnline)
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primaryYellow.withOpacity(0.25),
                ),
              ),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dutyProvider.isOnline ? AppColors.primaryYellow : AppColors.offlineGrey,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: const [
                  BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 3)),
                ],
              ),
              child: const Icon(Icons.navigation_rounded, color: Colors.black, size: 22),
            ),
          ],
        ),
      ),
    );

    // 2. Pickup & Drop Markers if ride is active
    if (currentRide != null) {
      final pickupLatLng = ll.LatLng(currentRide.pickupLat, currentRide.pickupLng);
      final dropLatLng = ll.LatLng(currentRide.dropLat, currentRide.dropLng);

      // Once OTP is entered and trip starts (inProgress), remove green pickup pin
      if (rideStatus != RideStatus.inProgress) {
        markers.add(
          Marker(
            point: pickupLatLng,
            width: 46,
            height: 46,
            child: const Icon(Icons.location_on_rounded, color: AppColors.success, size: 40),
          ),
        );
      }

      markers.add(
        Marker(
          point: dropLatLng,
          width: 46,
          height: 46,
          child: const Icon(Icons.location_on_rounded, color: AppColors.secondaryRed, size: 40),
        ),
      );
    }

    // Polyline connecting points:
    // - Accepted / Arrived: Route from Driver -> User Pickup Location (Blue)
    // - InProgress: Route from Driver -> Drop Location (Red)
    final List<Polyline> polylines = [];
    if (currentRide != null &&
        (rideStatus == RideStatus.accepted ||
            rideStatus == RideStatus.arrived ||
            rideStatus == RideStatus.inProgress)) {
      final List<ll.LatLng> pts = tripProvider.routePoints.isNotEmpty
          ? tripProvider.routePoints
          : (rideStatus == RideStatus.inProgress
              ? [
                  _driverPosition,
                  ll.LatLng(currentRide.dropLat, currentRide.dropLng),
                ]
              : [
                  _driverPosition,
                  ll.LatLng(currentRide.pickupLat, currentRide.pickupLng),
                ]);
      polylines.add(
        Polyline(
          points: pts,
          strokeWidth: 5.5,
          color: rideStatus == RideStatus.inProgress
              ? AppColors.secondaryRed
              : const Color(0xFF2563EB),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // 1. Google Raster Map via flutter_map (Reliable, no API key failures)
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _driverPosition,
              initialZoom: 15.0,
              minZoom: 4.0,
              maxZoom: 19.5,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://mt1.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                userAgentPackageName: 'com.nammacmtaxi.namma_driver',
                maxZoom: 20,
              ),
              if (polylines.isNotEmpty) PolylineLayer(polylines: polylines),
              MarkerLayer(markers: markers),
            ],
          ),

          // 2. Top Duty Bar
          SafeArea(
            child: Column(
              children: [
                DutyStatusBar(
                  isOnline: dutyProvider.isOnline,
                  driverName: authProvider.displayName.split(' ').first,
                  city: dutyProvider.currentCity,
                  profilePhoto: authProvider.currentDriver?.profilePhotoUrl,
                  onToggleDuty: (val) async {
                    if (val) {
                      tripProvider.resetCurrentRide();
                    }
                    final ok = await dutyProvider.toggleOnline(
                      online: val,
                      authProvider: authProvider,
                      tripProvider: tripProvider,
                    );
                    if (ok && val) {
                      earningsProvider.startDutyTimer();
                    } else if (!val) {
                      earningsProvider.stopDutyTimer();
                    }
                    if (!ok && dutyProvider.dutyBlockMessage.isNotEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(dutyProvider.dutyBlockMessage),
                          backgroundColor: AppColors.error,
                        ),
                      );
                    }
                  },
                ),

                // Quick Today's Stats Ribbon
                if (dutyProvider.isOnline && rideStatus == RideStatus.none)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.white.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatItem('Today', '₹${earningsProvider.todayTotal.toStringAsFixed(0)}'),
                        _buildDivider(),
                        _buildStatItem('Trips', '${earningsProvider.todayTrips}'),
                        _buildDivider(),
                        _buildStatItem('Duty', '${earningsProvider.todayOnlineHours}h'),
                        _buildDivider(),
                        _buildStatItem('Accept', '98%'),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // 3. Map Controls (Zoom & Recenter)
          Positioned(
            right: 16,
            bottom: _getBottomOffset(rideStatus),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Material(
                  color: AppColors.white,
                  shape: const CircleBorder(),
                  elevation: 3,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _zoomIn,
                    child: const Padding(
                      padding: EdgeInsets.all(10),
                      child: Icon(Icons.add_rounded, size: 22, color: AppColors.textPrimary),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Material(
                  color: AppColors.white,
                  shape: const CircleBorder(),
                  elevation: 3,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _zoomOut,
                    child: const Padding(
                      padding: EdgeInsets.all(10),
                      child: Icon(Icons.remove_rounded, size: 22, color: AppColors.textPrimary),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FloatingActionButton(
                  heroTag: 'driver_locate_me_fab',
                  backgroundColor: AppColors.white,
                  foregroundColor: AppColors.secondaryRed,
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  onPressed: _fetchRealLocation,
                  child: const Icon(Icons.my_location_rounded, size: 24),
                ),
              ],
            ),
          ),

          // 4. Offline Reminder Overlay
          if (!dutyProvider.isOnline && rideStatus == RideStatus.none)
            Positioned(
              left: 20,
              right: 20,
              bottom: 24,
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(color: Colors.black12, blurRadius: 16, offset: Offset(0, 4)),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'You are currently Offline',
                      style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Switch to Online duty above to begin receiving passenger ride requests.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryYellow,
                          foregroundColor: Colors.black,
                        ),
                        onPressed: () async {
                          tripProvider.resetCurrentRide();
                          final ok = await dutyProvider.toggleOnline(
                            online: true,
                            authProvider: authProvider,
                            tripProvider: tripProvider,
                          );
                          if (ok) {
                            earningsProvider.startDutyTimer();
                          }
                          if (!ok && dutyProvider.dutyBlockMessage.isNotEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(dutyProvider.dutyBlockMessage),
                                backgroundColor: AppColors.error,
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.power_settings_new_rounded, size: 18),
                        label: const Text('Go Online Now'),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 5. Dynamic Ride Workflow Bottom Sheets
          if (rideStatus == RideStatus.incoming && currentRide != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: IncomingRideDialog(
                ride: currentRide,
                countdown: tripProvider.incomingCountdown,
                onAccept: () async {
                  final ok = await tripProvider.acceptRide(
                    phone: authProvider.driverPhone,
                    driverPos: _driverPosition,
                  );
                  if (ok && mounted) {
                    _fitRideBounds(
                      _driverPosition,
                      ll.LatLng(currentRide.pickupLat, currentRide.pickupLng),
                    );
                  }
                },
                onDecline: () {
                  tripProvider.declineRide(phone: authProvider.driverPhone);
                },
              ),
            ),

          if (rideStatus == RideStatus.accepted && currentRide != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: ActiveRideSheet(
                ride: currentRide,
                onArrived: () {
                  tripProvider.markArrived(phone: authProvider.driverPhone);
                },
                onCancel: () {
                  tripProvider.declineRide(phone: authProvider.driverPhone);
                },
              ),
            ),

          if (rideStatus == RideStatus.arrived && currentRide != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: OtpVerificationDialog(
                ride: currentRide,
                errorMessage: tripProvider.otpError,
                isVerifying: tripProvider.isVerifyingOtp,
                onVerify: (otp) async {
                  final ok = await tripProvider.verifyOtpAndStartRide(
                    otp,
                    phone: authProvider.driverPhone,
                  );
                  if (ok && mounted) {
                    _fitRideBounds(
                      ll.LatLng(currentRide.pickupLat, currentRide.pickupLng),
                      ll.LatLng(currentRide.dropLat, currentRide.dropLng),
                    );
                  }
                },
              ),
            ),

          if (rideStatus == RideStatus.inProgress && currentRide != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: RideInProgressSheet(
                ride: currentRide,
                onCompleteRideWithMethod: (method) async {
                  await tripProvider.completeRide(phone: authProvider.driverPhone, paymentMethod: method);
                  await earningsProvider.fetchLiveEarnings(
                    phone: authProvider.driverPhone,
                    driverId: authProvider.currentDriver?.id,
                  );
                },
                onCompleteRide: () async {
                  await tripProvider.completeRide(phone: authProvider.driverPhone);
                  await earningsProvider.fetchLiveEarnings(
                    phone: authProvider.driverPhone,
                    driverId: authProvider.currentDriver?.id,
                  );
                },
              ),
            ),

          if (rideStatus == RideStatus.completed && currentRide != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: RideCompletedDialog(
                ride: currentRide,
                onDismiss: () {
                  tripProvider.dismissCompletedRide();
                },
              ),
            ),
        ],
      ),
    );
  }

  double _getBottomOffset(RideStatus status) {
    switch (status) {
      case RideStatus.incoming:
        return 390;
      case RideStatus.accepted:
        return 310;
      case RideStatus.arrived:
        return 360;
      case RideStatus.inProgress:
        return 310;
      case RideStatus.completed:
        return 430;
      case RideStatus.none:
      case RideStatus.cancelled:
        return 100;
    }
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.inter(fontSize: 10, color: AppColors.textSecondary),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(width: 1, height: 22, color: AppColors.border);
  }
}
