import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

class LocationItem {
  final String id;
  final String title;
  final String subtitle;
  final String distance;
  final IconData icon;
  final double? latitude;
  final double? longitude;

  const LocationItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.distance,
    required this.icon,
    this.latitude,
    this.longitude,
  });

  LocationItem copyWith({
    String? id,
    String? title,
    String? subtitle,
    String? distance,
    IconData? icon,
    double? latitude,
    double? longitude,
  }) {
    return LocationItem(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      distance: distance ?? this.distance,
      icon: icon ?? this.icon,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  /// Default fallback landmarks (No Home or Work!)
  static List<LocationItem> get dummyLocations =>
      getPopularHubsForCity('Chennai');

  /// Popular city landmarks database across Tamil Nadu
  static const Map<String, List<LocationItem>> cityLandmarks = {
    'chennai': [
      LocationItem(
        id: 'chn_central',
        title: 'Puratchi Thalaivar Dr. M.G.R Central',
        subtitle: 'Kannappar Thidal, Periyamet, Chennai',
        distance: '',
        icon: Icons.train_rounded,
        latitude: 13.0827,
        longitude: 80.2707,
      ),
      LocationItem(
        id: 'chn_airport',
        title: 'Chennai International Airport (MAA)',
        subtitle: 'GST Road, Meenambakkam, Chennai',
        distance: '',
        icon: Icons.flight_takeoff_rounded,
        latitude: 12.9941,
        longitude: 80.1709,
      ),
      LocationItem(
        id: 'chn_cmbt',
        title: 'Koyambedu CMBT Bus Terminus',
        subtitle: 'Koyambedu, Chennai',
        distance: '',
        icon: Icons.directions_bus_rounded,
        latitude: 13.0694,
        longitude: 80.1948,
      ),
      LocationItem(
        id: 'chn_tnagar',
        title: 'T. Nagar Panagal Park',
        subtitle: 'Prakasam Road, T. Nagar, Chennai',
        distance: '',
        icon: Icons.storefront_rounded,
        latitude: 13.0405,
        longitude: 80.2337,
      ),
      LocationItem(
        id: 'chn_marina',
        title: 'Marina Beach Light House',
        subtitle: 'Kamarajar Salai, Triplicane, Chennai',
        distance: '',
        icon: Icons.beach_access_rounded,
        latitude: 13.0400,
        longitude: 80.2800,
      ),
      LocationItem(
        id: 'chn_ea_mall',
        title: 'Express Avenue Mall',
        subtitle: 'Whites Road, Royapettah, Chennai',
        distance: '',
        icon: Icons.shopping_bag_rounded,
        latitude: 13.0587,
        longitude: 80.2641,
      ),
      LocationItem(
        id: 'chn_phoenix',
        title: 'Phoenix Marketcity Mall',
        subtitle: 'Velachery Main Road, Chennai',
        distance: '',
        icon: Icons.shopping_bag_rounded,
        latitude: 12.9915,
        longitude: 80.2170,
      ),
      LocationItem(
        id: 'chn_vadapalani',
        title: 'Vadapalani Murugan Temple & Metro',
        subtitle: '100 Feet Road, Vadapalani, Chennai',
        distance: '',
        icon: Icons.temple_hindu_rounded,
        latitude: 13.0524,
        longitude: 80.2120,
      ),
      LocationItem(
        id: 'chn_guindy',
        title: 'Guindy Metro & Industrial Estate',
        subtitle: 'Anna Salai, Guindy, Chennai',
        distance: '',
        icon: Icons.directions_subway_rounded,
        latitude: 13.0067,
        longitude: 80.2206,
      ),
      LocationItem(
        id: 'chn_annanagar',
        title: 'Anna Nagar Tower Park',
        subtitle: '3rd Avenue, Anna Nagar West, Chennai',
        distance: '',
        icon: Icons.park_rounded,
        latitude: 13.0850,
        longitude: 80.2100,
      ),
      LocationItem(
        id: 'chn_tambaram',
        title: 'Tambaram Railway Station',
        subtitle: 'GST Road, Tambaram, Chennai',
        distance: '',
        icon: Icons.train_rounded,
        latitude: 12.9249,
        longitude: 80.1275,
      ),
    ],

    'madurai': [
      LocationItem(
        id: 'mdu_meenakshi',
        title: 'Meenakshi Amman Temple',
        subtitle: 'Madurai Main, Madurai',
        distance: '',
        icon: Icons.temple_hindu_rounded,
        latitude: 9.9195,
        longitude: 78.1193,
      ),
      LocationItem(
        id: 'mdu_junction',
        title: 'Madurai Junction Railway Station',
        subtitle: 'Railway Feeder Road, Madurai',
        distance: '',
        icon: Icons.train_rounded,
        latitude: 9.9252,
        longitude: 78.1119,
      ),
      LocationItem(
        id: 'mdu_mattuthavani',
        title: 'Mattuthavani Integrated Bus Stand (MGR)',
        subtitle: 'K.K. Nagar, Madurai',
        distance: '',
        icon: Icons.directions_bus_rounded,
        latitude: 9.9458,
        longitude: 78.1578,
      ),
      LocationItem(
        id: 'mdu_periyar',
        title: 'Periyar Central Bus Stand',
        subtitle: 'T.P.K Road, Madurai',
        distance: '',
        icon: Icons.directions_bus_rounded,
        latitude: 9.9160,
        longitude: 78.1150,
      ),
      LocationItem(
        id: 'mdu_airport',
        title: 'Madurai International Airport (IXM)',
        subtitle: 'Airport Road, Avaniyapuram, Madurai',
        distance: '',
        icon: Icons.flight_takeoff_rounded,
        latitude: 9.8345,
        longitude: 78.0934,
      ),
      LocationItem(
        id: 'mdu_teppakulam',
        title: 'Mariamman Teppakulam',
        subtitle: 'Vandiyur, Madurai',
        distance: '',
        icon: Icons.water_rounded,
        latitude: 9.9142,
        longitude: 78.1482,
      ),
      LocationItem(
        id: 'mdu_goripalayam',
        title: 'Goripalayam Junction',
        subtitle: 'Alagar Kovil Road, Goripalayam, Madurai',
        distance: '',
        icon: Icons.hub_rounded,
        latitude: 9.9320,
        longitude: 78.1320,
      ),
      LocationItem(
        id: 'mdu_vishal_mall',
        title: 'Vishal de Mal',
        subtitle: 'Gokhale Road, Chinna Chokkikulam, Madurai',
        distance: '',
        icon: Icons.shopping_bag_rounded,
        latitude: 9.9385,
        longitude: 78.1385,
      ),
      LocationItem(
        id: 'mdu_annanagar',
        title: 'Anna Nagar 80 Feet Road',
        subtitle: 'Anna Nagar, Madurai',
        distance: '',
        icon: Icons.storefront_rounded,
        latitude: 9.9180,
        longitude: 78.1450,
      ),
      LocationItem(
        id: 'mdu_mahal',
        title: 'Thirumalai Nayakkar Palace',
        subtitle: 'Panthadi 1st Street, Madurai',
        distance: '',
        icon: Icons.account_balance_rounded,
        latitude: 9.9150,
        longitude: 78.1240,
      ),
    ],

    'coimbatore': [
      LocationItem(
        id: 'cbe_junction',
        title: 'Coimbatore Junction Railway Station',
        subtitle: 'Gopalapuram, Coimbatore',
        distance: '',
        icon: Icons.train_rounded,
        latitude: 11.0016,
        longitude: 76.9665,
      ),
      LocationItem(
        id: 'cbe_airport',
        title: 'Coimbatore International Airport (CJB)',
        subtitle: 'Civil Aerodrome Post, Peelamedu, Coimbatore',
        distance: '',
        icon: Icons.flight_takeoff_rounded,
        latitude: 11.0300,
        longitude: 77.0434,
      ),
      LocationItem(
        id: 'cbe_gandhipuram',
        title: 'Gandhipuram Central Bus Stand',
        subtitle: 'Cross Cut Road, Gandhipuram, Coimbatore',
        distance: '',
        icon: Icons.directions_bus_rounded,
        latitude: 11.0168,
        longitude: 76.9676,
      ),
      LocationItem(
        id: 'cbe_brookefields',
        title: 'Brookefields Mall',
        subtitle: 'Brookebond Road, Coimbatore',
        distance: '',
        icon: Icons.shopping_bag_rounded,
        latitude: 11.0085,
        longitude: 76.9620,
      ),
      LocationItem(
        id: 'cbe_prozone',
        title: 'Prozone Mall',
        subtitle: 'SF 201, Sathy Road, Saravanampatti, Coimbatore',
        distance: '',
        icon: Icons.shopping_bag_rounded,
        latitude: 11.0540,
        longitude: 76.9940,
      ),
      LocationItem(
        id: 'cbe_rspuram',
        title: 'R.S. Puram D.B. Road',
        subtitle: 'Diwan Bahadur Road, RS Puram, Coimbatore',
        distance: '',
        icon: Icons.storefront_rounded,
        latitude: 11.0110,
        longitude: 76.9480,
      ),
      LocationItem(
        id: 'cbe_ukkadam',
        title: 'Ukkadam Bus Terminus',
        subtitle: 'Palakkad Main Road, Ukkadam, Coimbatore',
        distance: '',
        icon: Icons.directions_bus_rounded,
        latitude: 10.9890,
        longitude: 76.9605,
      ),
      LocationItem(
        id: 'cbe_singanallur',
        title: 'Singanallur Bus Stand',
        subtitle: 'Trichy Road, Singanallur, Coimbatore',
        distance: '',
        icon: Icons.directions_bus_rounded,
        latitude: 10.9990,
        longitude: 77.0250,
      ),
      LocationItem(
        id: 'cbe_marudhamalai',
        title: 'Marudhamalai Murugan Temple',
        subtitle: 'Marudhamalai Road, Coimbatore',
        distance: '',
        icon: Icons.temple_hindu_rounded,
        latitude: 11.0450,
        longitude: 76.8520,
      ),
    ],

    'trichy': [
      LocationItem(
        id: 'try_junction',
        title: 'Tiruchirappalli Junction Railway Station',
        subtitle: 'Bharathiyar Salai, Sangillyandapuram, Trichy',
        distance: '',
        icon: Icons.train_rounded,
        latitude: 10.7933,
        longitude: 78.6856,
      ),
      LocationItem(
        id: 'try_central_bus',
        title: 'Central Bus Stand',
        subtitle: 'Cantonment, Tiruchirappalli',
        distance: '',
        icon: Icons.directions_bus_rounded,
        latitude: 10.7990,
        longitude: 78.6870,
      ),
      LocationItem(
        id: 'try_airport',
        title: 'Trichy International Airport (TRZ)',
        subtitle: 'Old Tanjore Road, Trichy',
        distance: '',
        icon: Icons.flight_takeoff_rounded,
        latitude: 10.7654,
        longitude: 78.7097,
      ),
      LocationItem(
        id: 'try_srirangam',
        title: 'Srirangam Sri Ranganathaswamy Temple',
        subtitle: 'Srirangam, Tiruchirappalli',
        distance: '',
        icon: Icons.temple_hindu_rounded,
        latitude: 10.8625,
        longitude: 78.6900,
      ),
      LocationItem(
        id: 'try_rockfort',
        title: 'Rockfort Ucchi Pillayar Temple',
        subtitle: 'NSB Road, Teppakulam, Trichy',
        distance: '',
        icon: Icons.temple_hindu_rounded,
        latitude: 10.8280,
        longitude: 78.6970,
      ),
      LocationItem(
        id: 'try_chatram',
        title: 'Chatram Bus Stand',
        subtitle: 'College Road, Teppakulam, Trichy',
        distance: '',
        icon: Icons.directions_bus_rounded,
        latitude: 10.8290,
        longitude: 78.6920,
      ),
      LocationItem(
        id: 'try_thillainagar',
        title: 'Thillai Nagar Main Road',
        subtitle: 'Thillai Nagar, Tiruchirappalli',
        distance: '',
        icon: Icons.storefront_rounded,
        latitude: 10.8200,
        longitude: 78.6850,
      ),
    ],

    'salem': [
      LocationItem(
        id: 'slm_junction',
        title: 'Salem Junction Railway Station',
        subtitle: 'Suramangalam, Salem',
        distance: '',
        icon: Icons.train_rounded,
        latitude: 11.6700,
        longitude: 78.1180,
      ),
      LocationItem(
        id: 'slm_new_bus',
        title: 'Salem New Bus Stand (Central Terminus)',
        subtitle: 'Meyyanur, Salem',
        distance: '',
        icon: Icons.directions_bus_rounded,
        latitude: 11.6660,
        longitude: 78.1400,
      ),
      LocationItem(
        id: 'slm_old_bus',
        title: 'Salem Old Bus Stand (Town Terminus)',
        subtitle: 'Fort, Salem',
        distance: '',
        icon: Icons.directions_bus_rounded,
        latitude: 11.6540,
        longitude: 78.1600,
      ),
      LocationItem(
        id: 'slm_fiveroads',
        title: 'Five Roads Junction',
        subtitle: 'Omalur Main Road, Salem',
        distance: '',
        icon: Icons.hub_rounded,
        latitude: 11.6730,
        longitude: 78.1350,
      ),
      LocationItem(
        id: 'slm_fairlands',
        title: 'Fairlands Main Road',
        subtitle: 'Fairlands, Salem',
        distance: '',
        icon: Icons.storefront_rounded,
        latitude: 11.6770,
        longitude: 78.1420,
      ),
    ],

    'tirunelveli': [
      LocationItem(
        id: 'ten_junction',
        title: 'Tirunelveli Junction Railway Station',
        subtitle: 'Railway Station Road, Tirunelveli',
        distance: '',
        icon: Icons.train_rounded,
        latitude: 8.7300,
        longitude: 77.7120,
      ),
      LocationItem(
        id: 'ten_new_bus',
        title: 'New Bus Stand (Veeramanickapuram)',
        subtitle: 'Palayamkottai Road, Tirunelveli',
        distance: '',
        icon: Icons.directions_bus_rounded,
        latitude: 8.7050,
        longitude: 77.7420,
      ),
      LocationItem(
        id: 'ten_nellaiappar',
        title: 'Nellaiappar Temple',
        subtitle: 'Tirunelveli Town, Tirunelveli',
        distance: '',
        icon: Icons.temple_hindu_rounded,
        latitude: 8.7280,
        longitude: 77.6890,
      ),
      LocationItem(
        id: 'ten_palayamkottai',
        title: 'Palayamkottai Central Market',
        subtitle: 'Palayamkottai, Tirunelveli',
        distance: '',
        icon: Icons.storefront_rounded,
        latitude: 8.7180,
        longitude: 77.7320,
      ),
    ],

    'vellore': [
      LocationItem(
        id: 'vel_katpadi',
        title: 'Katpadi Junction Railway Station',
        subtitle: 'Katpadi, Vellore',
        distance: '',
        icon: Icons.train_rounded,
        latitude: 12.9730,
        longitude: 79.1380,
      ),
      LocationItem(
        id: 'vel_cmc',
        title: 'CMC Hospital Main Campus',
        subtitle: 'Ida Scudder Road, Vellore',
        distance: '',
        icon: Icons.local_hospital_rounded,
        latitude: 12.9250,
        longitude: 79.1350,
      ),
      LocationItem(
        id: 'vel_fort',
        title: 'Vellore Fort & Jalakanteswarar Temple',
        subtitle: 'Balaji Nagar, Vellore',
        distance: '',
        icon: Icons.account_balance_rounded,
        latitude: 12.9200,
        longitude: 79.1320,
      ),
      LocationItem(
        id: 'vel_new_bus',
        title: 'New Bus Stand, Vellore',
        subtitle: 'Selliamman Nagar, Vellore',
        distance: '',
        icon: Icons.directions_bus_rounded,
        latitude: 12.9340,
        longitude: 79.1410,
      ),
    ],

    'tiruppur': [
      LocationItem(
        id: 'tup_junction',
        title: 'Tiruppur Railway Station',
        subtitle: 'Kumaran Road, Tiruppur',
        distance: '',
        icon: Icons.train_rounded,
        latitude: 11.1110,
        longitude: 77.3470,
      ),
      LocationItem(
        id: 'tup_new_bus',
        title: 'Tiruppur New Bus Stand',
        subtitle: 'Pushpa Theater Road, Tiruppur',
        distance: '',
        icon: Icons.directions_bus_rounded,
        latitude: 11.1250,
        longitude: 77.3550,
      ),
      LocationItem(
        id: 'tup_old_bus',
        title: 'Tiruppur Old Bus Stand',
        subtitle: 'Kamraj Road, Tiruppur',
        distance: '',
        icon: Icons.directions_bus_rounded,
        latitude: 11.1080,
        longitude: 77.3410,
      ),
    ],

    'erode': [
      LocationItem(
        id: 'erd_junction',
        title: 'Erode Junction Railway Station',
        subtitle: 'Mettur Road, Erode',
        distance: '',
        icon: Icons.train_rounded,
        latitude: 11.3340,
        longitude: 77.7280,
      ),
      LocationItem(
        id: 'erd_bus',
        title: 'Erode Central Bus Stand',
        subtitle: 'Meenatchi Sundaranar Road, Erode',
        distance: '',
        icon: Icons.directions_bus_rounded,
        latitude: 11.3460,
        longitude: 77.7190,
      ),
    ],
  };

  /// Normalizes city name to match keys in `cityLandmarks`
  static String normalizeCityKey(String? city) {
    if (city == null || city.trim().isEmpty) return 'chennai';
    final lower = city.toLowerCase().trim();
    if (lower.contains('madurai')) return 'madurai';
    if (lower.contains('coimbatore') || lower.contains('kovai')) return 'coimbatore';
    if (lower.contains('trichy') || lower.contains('tiruchirappalli') || lower.contains('tiruchirapalli')) return 'trichy';
    if (lower.contains('salem')) return 'salem';
    if (lower.contains('tirunelveli') || lower.contains('nellai')) return 'tirunelveli';
    if (lower.contains('vellore')) return 'vellore';
    if (lower.contains('tiruppur') || lower.contains('tirupur')) return 'tiruppur';
    if (lower.contains('erode')) return 'erode';
    return 'chennai';
  }

  /// Popular places in user's detected city (NO Home or Work!)
  static List<LocationItem> getPopularHubsForCity(
    String? city, {
    double? userLat,
    double? userLng,
  }) {
    final key = normalizeCityKey(city);
    final baseList = cityLandmarks[key] ?? cityLandmarks['chennai']!;

    if (userLat == null || userLng == null) {
      return baseList;
    }

    // Calculate real distance from user position and sort by closest
    final List<LocationItem> withDistances = baseList.map((item) {
      if (item.latitude != null && item.longitude != null) {
        final dMeters = Geolocator.distanceBetween(
          userLat,
          userLng,
          item.latitude!,
          item.longitude!,
        );
        String distStr;
        if (dMeters < 1000) {
          distStr = '${dMeters.toStringAsFixed(0)} m';
        } else {
          distStr = '${(dMeters / 1000).toStringAsFixed(1)} km';
        }
        return item.copyWith(distance: distStr);
      }
      return item;
    }).toList();

    // Sort by proximity if coordinates exist
    withDistances.sort((a, b) {
      if (a.latitude == null || b.latitude == null) return 0;
      final distA = Geolocator.distanceBetween(
        userLat,
        userLng,
        a.latitude!,
        a.longitude!,
      );
      final distB = Geolocator.distanceBetween(
        userLat,
        userLng,
        b.latitude!,
        b.longitude!,
      );
      return distA.compareTo(distB);
    });

    return withDistances;
  }

  /// Popular drop destinations strictly within a 10 km radius of the pickup location
  static List<LocationItem> getLocationsWithin10Km({
    required double centerLat,
    required double centerLng,
    String? city,
  }) {
    // Collect all candidate landmarks in the region
    final key = normalizeCityKey(city);
    final List<LocationItem> candidates = [];

    // Add current city landmarks
    if (cityLandmarks.containsKey(key)) {
      candidates.addAll(cityLandmarks[key]!);
    }

    // Add other landmarks as backup if needed
    cityLandmarks.forEach((k, list) {
      if (k != key) {
        for (final item in list) {
          if (!candidates.any((c) => c.title == item.title)) {
            candidates.add(item);
          }
        }
      }
    });

    // Compute distances
    final List<MapEntry<LocationItem, double>> distanceList = [];
    for (final item in candidates) {
      if (item.latitude != null && item.longitude != null) {
        final dMeters = Geolocator.distanceBetween(
          centerLat,
          centerLng,
          item.latitude!,
          item.longitude!,
        );
        distanceList.add(MapEntry(item, dMeters));
      }
    }

    // Sort ascending by distance
    distanceList.sort((a, b) => a.value.compareTo(b.value));

    // STRICT 10 KM FILTER: dMeters <= 10,000 meters (10 km)
    final strictlyWithin10Km = distanceList
        .where((entry) => entry.value <= 10000.0)
        .map((entry) {
          final dMeters = entry.value;
          final distStr = dMeters < 1000
              ? '${dMeters.toStringAsFixed(0)} m'
              : '${(dMeters / 1000).toStringAsFixed(1)} km';
          return entry.key.copyWith(distance: distStr);
        })
        .toList();

    if (strictlyWithin10Km.isNotEmpty) {
      return strictlyWithin10Km;
    }

    // Fallback: If no landmark is strictly within 10 km (e.g. edge of town),
    // return the closest 6 landmarks so the user always has suggestions
    return distanceList.take(6).map((entry) {
      final dMeters = entry.value;
      final distStr = '${(dMeters / 1000).toStringAsFixed(1)} km';
      return entry.key.copyWith(distance: distStr);
    }).toList();
  }
}
