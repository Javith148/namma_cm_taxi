import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/location_service.dart';
import '../../models/location_item.dart';
import '../../models/promo_banner.dart';
import '../../providers/auth_provider.dart';
import '../../providers/ride_provider.dart';
import 'map_picker_screen.dart';
import 'ride_tracking_screen.dart';
import 'widgets/driver_match_dialog.dart';
import 'widgets/location_search_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndPromptLocation();
    });
  }

  Future<void> _checkAndPromptLocation() async {
    if (!LocationService.hasPromptedThisSession) {
      await Future.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;

      final allowed = await LocationService.showPermissionSheet(context);
      if (!mounted) return;

      final rideProvider = Provider.of<RideProvider>(context, listen: false);

      if (allowed) {
        await _detectAndApplyLocation(rideProvider);
      } else {
        rideProvider.setLocationPermission(false);
      }
    }
  }

  Future<void> _detectAndApplyLocation(RideProvider rideProvider) async {
    rideProvider.setDetectingLocation(true);

    final address = await LocationService.requestAndGetRealLocation(context);
    if (!mounted) return;

    if (address != null && address.isNotEmpty) {
      rideProvider.setLocationPermission(true);
      final lat = LocationService.lastLatitude;
      final lng = LocationService.lastLongitude;
      final city = LocationService.lastCity;
      if (lat != null && lng != null) {
        rideProvider.setCurrentCoordinates(lat, lng, city: city);
        rideProvider.setPickup(address, lat: lat, lng: lng);
      } else {
        if (city.isNotEmpty) rideProvider.setCurrentCity(city);
        rideProvider.setPickup(address);
      }
    }
    rideProvider.setDetectingLocation(false);
  }

  @override
  Widget build(BuildContext context) {
    final rideProvider = Provider.of<RideProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar / Header
            _buildHeader(context, rideProvider),

            // Scrollable Content
            Expanded(
              child: Stack(
                children: [
                  SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 92),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Search & Route Card
                    _buildRouteCard(context, rideProvider),

                    const SizedBox(height: 20),

                    // Available Vehicles Header
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Choose Your Ride',
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.yellowLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.bolt_rounded,
                                  size: 16,
                                  color: AppColors.yellowDark,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  'Fast Pickup',
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.yellowDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Vehicle Selection List
                    _buildVehicleList(rideProvider),

                    const SizedBox(height: 24),

  _buildPromoBanners(context),
const SizedBox(height: 24),
                    // Saved & Recent Places
                    _buildSavedPlaces(context, rideProvider),
                  ],
                ),
              ),
                  // Floating Transparent Bottom Booking Button
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 12,
                    child: _buildBottomBookingBar(context, rideProvider),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, RideProvider rideProvider) {
    String userName = 'Karthik';
    try {
      final auth = Provider.of<AuthProvider>(context);
      if (auth.currentUser?.name.isNotEmpty == true) {
        userName = auth.currentUser!.name.split(' ').first;
      }
    } catch (_) {}

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(bottom: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // User Greeting (User icon and address removed as requested)
          Expanded(
            child: Text(
              'Vanakkam, $userName 👋',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Notification Icon: Round shape, white background, black border
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(color: Colors.black, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              icon: const Icon(
                Icons.notifications_none_rounded,
                color: Colors.black,
                size: 22,
              ),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('No new notifications right now.'),
                    backgroundColor: Colors.black87,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRouteCard(BuildContext context, RideProvider rideProvider) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          // Pickup Location
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                // Green indicator dot - tap opens search
                GestureDetector(
                  onTap: () => _showLocationSearchSheet(
                    context,
                    rideProvider,
                    isPickup: true,
                  ),
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.success,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                // Text Area: Clicking opens Search Bar for Pickup
                Expanded(
                  child: InkWell(
                    onTap: () => _showLocationSearchSheet(
                      context,
                      rideProvider,
                      isPickup: true,
                    ),
                    borderRadius: BorderRadius.circular(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pickup Location',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          rideProvider.pickupLocation,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                // Location Icon: ONLY clicking this icon fetches Current Location!
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: rideProvider.isDetectingLocation
                        ? null
                        : () => _detectAndApplyLocation(rideProvider),
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: rideProvider.isDetectingLocation
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.primaryRed,
                                ),
                              ),
                            )
                          : const Tooltip(
                              message: 'Use Current Location',
                              child: Icon(
                                Icons.my_location_rounded,
                                size: 20,
                                color: AppColors.primaryRed,
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Divider with dotted indicator
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                const SizedBox(width: 5),
                Container(
                  width: 2,
                  height: 24,
                  color: AppColors.border,
                ),
                const SizedBox(width: 22),
                const Expanded(
                  child: Divider(color: AppColors.divider, height: 1),
                ),
              ],
            ),
          ),

          // Drop Location (Tapping anywhere on this row opens the destination search drawer)
          InkWell(
            onTap: () => _showLocationSearchSheet(context, rideProvider),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primaryRed,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Drop Location',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          rideProvider.dropLocation.isEmpty
                              ? 'Where do you want to go?'
                              : rideProvider.dropLocation,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: rideProvider.dropLocation.isEmpty
                                ? AppColors.textMuted
                                : AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.yellowLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.search_rounded,
                      color: AppColors.secondaryRedDark,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),
          // Dynamic Trip Distance & Fare Calculation Strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.navigation_rounded,
                      size: 15,
                      color: Color(0xFF2563EB),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Trip Distance: ${rideProvider.tripDistanceKm.toStringAsFixed(1)} km',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8E1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFFFC72C)),
                  ),
                  child: Text(
                    rideProvider.selectedVehicle.id == 'car_rental'
                        ? '${rideProvider.selectedVehicle.name} (${rideProvider.rentalDays}d) • ₹${rideProvider.selectedVehicleFare.toInt()}'
                        : '${rideProvider.selectedVehicle.name} • ₹${rideProvider.selectedVehicleFare.toInt()}',
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFFE65100),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }




  Widget _buildVehicleList(RideProvider rideProvider) {
    // 3 items per row, exactly 2 rows = 6 vehicle options (Auto, Bike, Mini Cab, Prime Sedan, Prime SUV, Rental)
    final vehicles = rideProvider.vehicles;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: vehicles.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 12,
          crossAxisSpacing: 10,
          childAspectRatio: 0.95,
        ),
        itemBuilder: (context, index) {
          final vehicle = vehicles[index];
          final isSelected = rideProvider.selectedVehicle.id == vehicle.id;
          final isRental = vehicle.id == 'car_rental';
          final fare = rideProvider.calculateFareForVehicle(vehicle.id).toInt();

          return GestureDetector(
            onTap: () {
              rideProvider.selectVehicle(vehicle);
              if (isRental) {
                _showCarRentalSheet(context, rideProvider);
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.yellowLight : AppColors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected ? AppColors.yellowDark : AppColors.border,
                  width: isSelected ? 1.8 : 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isSelected
                        ? AppColors.yellowDark.withOpacity(0.16)
                        : Colors.black.withOpacity(0.025),
                    blurRadius: isSelected ? 6 : 3,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Vehicle Icon
                  isSelected
                      ? Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.primaryYellow,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.yellowDark.withOpacity(0.25),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                          child: Icon(
                            vehicle.icon,
                            size: 20,
                            color: Colors.black,
                          ),
                        )
                      : SizedBox(
                          width: 36,
                          height: 36,
                          child: Center(
                            child: Icon(
                              vehicle.icon,
                              size: 23,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                  const SizedBox(height: 4),

                  // Vehicle Name (e.g. Auto, Bike, Mini Cab...)
                  Text(
                    vehicle.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),

                  // Calculated Dynamic Fare Amount based on distance / rental days
                  Text(
                    isRental ? '₹$fare/d' : '₹$fare',
                    style: GoogleFonts.poppins(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: isSelected ? const Color(0xFFD32F2F) : const Color(0xFF1B5E20),
                    ),
                  ),

                  // Capacity
                  Text(
                    vehicle.capacity,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 9,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

 
  Widget _buildPromoBanners(BuildContext context) {
    final promos = PromoBanner.dummyPromos;

    return SizedBox(
      height: 175,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: promos.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, index) {
          final promo = promos[index];
          return Container(
            width: 320,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [promo.primaryColor, AppColors.yellowDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: promo.primaryColor.withOpacity(0.35),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.secondaryRed,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          promo.discountText,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        promo.title,
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        promo.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.10),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Icon(
                    promo.icon,
                    size: 38,
                    color: AppColors.secondaryRed,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSavedPlaces(BuildContext context, RideProvider rideProvider) {
    final locations = LocationItem.getPopularHubsForCity(
      rideProvider.currentCity,
      userLat: rideProvider.currentLat,
      userLng: rideProvider.currentLng,
    ).take(5).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Popular Hubs in ${rideProvider.currentCity}',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Material(
            color: AppColors.white,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.border),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: locations.length,
              separatorBuilder: (_, __) => const Divider(
                color: AppColors.divider,
                height: 1,
              ),
              itemBuilder: (context, index) {
                final loc = locations[index];
                return ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryRedLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      loc.icon,
                      color: AppColors.primaryRed,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    loc.title,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    loc.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  trailing: Text(
                    loc.distance,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryYellow,
                    ),
                  ),
                  onTap: () {
                    rideProvider.setDrop(loc.subtitle);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Destination set: ${loc.title}'),
                        backgroundColor: AppColors.primaryRed,
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBookingBar(
    BuildContext context,
    RideProvider rideProvider,
  ) {
    final vehicle = rideProvider.selectedVehicle;
    final fare = rideProvider.selectedVehicleFare.toInt();
    final isRental = vehicle.id == 'car_rental';

    return Center(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        height: 58,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFE53935), Color(0xFFC62828)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(29),
          border: Border.all(
            color: Colors.white.withOpacity(0.5),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFE53935).withOpacity(0.40),
              blurRadius: 18,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(29),
            splashColor: Colors.white.withOpacity(0.2),
            highlightColor: Colors.white.withOpacity(0.1),
            onTap: () {
              if (isRental) {
                _showCarRentalSheet(context, rideProvider);
                return;
              }
              rideProvider.startBooking();
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const RideTrackingScreen(),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    isRental
                        ? 'Book Rental • ₹$fare (${rideProvider.rentalDays} ${rideProvider.rentalDays == 1 ? 'Day' : 'Days'})'
                        : 'Book ${vehicle.name} • ₹$fare',
                    style: GoogleFonts.poppins(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.arrow_forward_rounded,
                      color: Color(0xFFE53935),
                      size: 18,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showCarRentalSheet(BuildContext context, RideProvider rideProvider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final days = rideProvider.rentalDays;
            final totalAmount = (days * 1000).toInt();

            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 30,
                    offset: Offset(0, -8),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(22, 14, 22, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Handle bar
                      Center(
                        child: Container(
                          width: 42,
                          height: 4.5,
                          margin: const EdgeInsets.only(bottom: 18),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE2E8F0),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),

                      // Header Row
                      Row(
                        children: [
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFF4D4D), Color(0xFFDC2626)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFDC2626).withOpacity(0.28),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.car_rental_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Car Rental Booking',
                                  style: GoogleFonts.poppins(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFEE2E2),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        '₹1,000 / Day',
                                        style: GoogleFonts.inter(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: const Color(0xFFDC2626),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '• Dedicated Chauffeur',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Material(
                            color: const Color(0xFFF1F5F9),
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => Navigator.pop(sheetContext),
                              child: const Padding(
                                padding: EdgeInsets.all(8),
                                child: Icon(Icons.close_rounded, size: 20, color: Color(0xFF64748B)),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 22),

                      // Duration Selector Card (NO BORDERS)
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.02),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Rental Duration',
                                      style: GoogleFonts.inter(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Select number of days',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                // Modern Tactile Stepper (NO BORDER)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(32),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.06),
                                        blurRadius: 12,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // Decrement Button
                                      Material(
                                        color: days > 1 ? const Color(0xFFFEE2E2) : const Color(0xFFF1F5F9),
                                        shape: const CircleBorder(),
                                        child: InkWell(
                                          customBorder: const CircleBorder(),
                                          onTap: days > 1
                                              ? () {
                                                  setSheetState(() {
                                                    rideProvider.setRentalDays(days - 1);
                                                  });
                                                }
                                              : null,
                                          child: SizedBox(
                                            width: 38,
                                            height: 38,
                                            child: Icon(
                                              Icons.remove_rounded,
                                              size: 20,
                                              color: days > 1 ? const Color(0xFFDC2626) : const Color(0xFF94A3B8),
                                            ),
                                          ),
                                        ),
                                      ),
                                      // Day Count Display
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 14),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              '$days',
                                              style: GoogleFonts.poppins(
                                                fontSize: 20,
                                                fontWeight: FontWeight.w900,
                                                color: AppColors.textPrimary,
                                                height: 1.1,
                                              ),
                                            ),
                                            Text(
                                              days == 1 ? 'DAY' : 'DAYS',
                                              style: GoogleFonts.inter(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textMuted,
                                                letterSpacing: 0.8,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      // Increment Button
                                      Material(
                                        color: const Color(0xFFDC2626),
                                        shape: const CircleBorder(),
                                        child: InkWell(
                                          customBorder: const CircleBorder(),
                                          onTap: () {
                                            setSheetState(() {
                                              rideProvider.setRentalDays(days + 1);
                                            });
                                          },
                                          child: const SizedBox(
                                            width: 38,
                                            height: 38,
                                            child: Icon(
                                              Icons.add_rounded,
                                              size: 20,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.access_time_filled_rounded,
                                    size: 15,
                                    color: Color(0xFF2563EB),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Flexible 24-hour cycle • Driver arrives at your pickup',
                                      style: GoogleFonts.inter(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF334155),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Fare Summary Card (NO BORDERS)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFFF1F2), Color(0xFFFFE4E6)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFFDA4AF).withOpacity(0.18),
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Total Rental Fare',
                                  style: GoogleFonts.inter(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF9F1239),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '₹1,000 × $days ${days == 1 ? 'day' : 'days'} • All inclusive',
                                  style: GoogleFonts.inter(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFFBE123C),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              '₹$totalAmount',
                              style: GoogleFonts.poppins(
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFF9F1239),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Inclusions / Feature Badges (NO BORDERS)
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                children: [
                                  const Icon(Icons.person_pin_rounded, size: 20, color: Color(0xFF059669)),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Chauffeur',
                                    style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                children: [
                                  const Icon(Icons.all_inclusive_rounded, size: 20, color: Color(0xFF2563EB)),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Unlimited Kms',
                                    style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                children: [
                                  const Icon(Icons.shield_rounded, size: 20, color: Color(0xFFD97706)),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Free Cancel',
                                    style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Action Button (NO BORDERS)
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pop(sheetContext);
                            rideProvider.startBooking();
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const RideTrackingScreen(),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFDC2626),
                            foregroundColor: Colors.white,
                            elevation: 4,
                            shadowColor: const Color(0xFFDC2626).withOpacity(0.4),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Book Rental ($days ${days == 1 ? 'Day' : 'Days'}) • ₹$totalAmount',
                                style: GoogleFonts.poppins(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.3,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                width: 28,
                                height: 28,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.arrow_forward_rounded,
                                  color: Color(0xFFDC2626),
                                  size: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showLocationSearchSheet(
    BuildContext context,
    RideProvider rideProvider, {
    bool isPickup = false,
  }) async {
    final result = await showModalBottomSheet<LocationSearchResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => LocationSearchSheet(
        isPickup: isPickup,
        currentCity: rideProvider.currentCity,
        userLat: rideProvider.currentLat ?? LocationService.lastLatitude,
        userLng: rideProvider.currentLng ?? LocationService.lastLongitude,
        pickupLat: rideProvider.pickupLat,
        pickupLng: rideProvider.pickupLng,
        pickupAddress: rideProvider.pickupLocation,
      ),
    );

    if (!mounted || result == null) return;

    if (result.address == '__PIN_ON_MAP__') {
      Navigator.push(
        this.context,
        MaterialPageRoute(
          builder: (_) => MapPickerScreen(
            isPickup: isPickup,
            initialAddress: isPickup
                ? rideProvider.pickupLocation
                : (rideProvider.dropLocation.isNotEmpty
                    ? rideProvider.dropLocation
                    : null),
          ),
        ),
      );
    } else if (result.address == '__CURRENT_GPS__') {
      _detectAndApplyLocation(rideProvider);
    } else if (result.address.isNotEmpty) {
      if (isPickup) {
        rideProvider.setPickup(
          result.address,
          lat: result.latitude,
          lng: result.longitude,
        );
      } else {
        rideProvider.setDrop(
          result.address,
          lat: result.latitude,
          lng: result.longitude,
        );
      }

      ScaffoldMessenger.of(this.context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isPickup
                      ? 'Pickup Location: ${result.address}'
                      : 'Drop Destination: ${result.address}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor:
              isPickup ? AppColors.success : AppColors.secondaryRed,
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  void _showPaymentSheet(BuildContext context, RideProvider rideProvider) {
    final methods = [
      {'name': 'UPI (GPay / PhonePe)', 'icon': Icons.qr_code_scanner_rounded},
      {'name': 'Namma Wallet (₹450 Bal)', 'icon': Icons.account_balance_wallet_rounded},
      {'name': 'Cash on Delivery', 'icon': Icons.payments_rounded},
      {'name': 'Credit / Debit Card', 'icon': Icons.credit_card_rounded},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Material(
          color: AppColors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          clipBehavior: Clip.antiAlias,
          child: Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select Payment Option',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              const SizedBox(height: 16),
              ...methods.map(
                (m) => ListTile(
                  leading: Icon(
                    m['icon'] as IconData,
                    color: AppColors.primaryRed,
                  ),
                  title: Text(
                    m['name'] as String,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: rideProvider.paymentMethod == m['name']
                      ? const Icon(
                          Icons.check_circle_rounded,
                          color: AppColors.primaryYellow,
                        )
                      : null,
                  onTap: () {
                    rideProvider.setPaymentMethod(m['name'] as String);
                    Navigator.pop(context);
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      );
    },
  );
}
}
