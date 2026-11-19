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
        title: 'Chennai Central Railway Station',
        subtitle: 'Puratchi Thalaivar Dr. M.G.R Central, Periyamet, Chennai',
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

  /// GPS Center coordinates for major Tamil Nadu cities for ultra-accurate proximity matching
  static const Map<String, ({double lat, double lng, String name})> cityCenters = {
    'coimbatore': (lat: 11.0168, lng: 76.9558, name: 'Coimbatore'),
    'chennai': (lat: 13.0827, lng: 80.2707, name: 'Chennai'),
    'madurai': (lat: 9.9252, lng: 78.1198, name: 'Madurai'),
    'trichy': (lat: 10.7905, lng: 78.7047, name: 'Trichy'),
    'salem': (lat: 11.6643, lng: 78.1460, name: 'Salem'),
    'tirunelveli': (lat: 8.7139, lng: 77.7567, name: 'Tirunelveli'),
    'tiruppur': (lat: 11.1085, lng: 77.3411, name: 'Tiruppur'),
    'erode': (lat: 11.3410, lng: 77.7172, name: 'Erode'),
    'vellore': (lat: 12.9165, lng: 79.1325, name: 'Vellore'),
  };

  /// Determines closest Tamil Nadu city key directly from real GPS coordinates
  static String getCityKeyFromCoordinates(
    double lat,
    double lng, {
    String fallbackKey = 'coimbatore',
  }) {
    String closestCity = fallbackKey;
    double minDistance = double.infinity;

    cityCenters.forEach((key, center) {
      final dist = Geolocator.distanceBetween(lat, lng, center.lat, center.lng);
      if (dist < minDistance) {
        minDistance = dist;
        closestCity = key;
      }
    });

    // If within 120km radius of any Tamil Nadu hub city, snap to that city
    if (minDistance <= 120000.0) {
      return closestCity;
    }
    return fallbackKey;
  }

  /// Determines display city name directly from real GPS coordinates
  static String getCityNameFromCoordinates(
    double lat,
    double lng, {
    String fallbackCity = 'Coimbatore',
  }) {
    final key = getCityKeyFromCoordinates(
      lat,
      lng,
      fallbackKey: normalizeCityKey(fallbackCity),
    );
    return cityCenters[key]?.name ?? fallbackCity;
  }

  /// Normalizes city name to match keys in `cityLandmarks`
  static String normalizeCityKey(String? city) {
    if (city == null || city.trim().isEmpty) return 'coimbatore';
    final lower = city.toLowerCase().trim();
    if (lower.contains('coimbatore') ||
        lower.contains('kovai') ||
        lower.contains('cbe') ||
        lower.contains('peelamedu') ||
        lower.contains('gandhipuram') ||
        lower.contains('rs puram') ||
        lower.contains('r.s. puram') ||
        lower.contains('saravanampatti') ||
        lower.contains('singanallur') ||
        lower.contains('saibaba colony') ||
        lower.contains('ukkadam') ||
        lower.contains('vadavalli') ||
        lower.contains('thudiyalur') ||
        lower.contains('kuniyamuthur') ||
        lower.contains('kovaipudur') ||
        lower.contains('ganapathy') ||
        lower.contains('ondipudur') ||
        lower.contains('podanur') ||
        lower.contains('eachanari') ||
        lower.contains('sundarapuram') ||
        lower.contains('perur') ||
        lower.contains('hope college') ||
        lower.contains('sitra') ||
        lower.contains('brookefields') ||
        lower.contains('prozone') ||
        lower.contains('marudhamalai') ||
        lower.contains('avinashi road') ||
        lower.contains('mettupalayam') ||
        lower.contains('pollachi') ||
        lower.contains('sulur')) {
      return 'coimbatore';
    }
    if (lower.contains('madurai')) return 'madurai';
    if (lower.contains('trichy') ||
        lower.contains('tiruchirappalli') ||
        lower.contains('tiruchirapalli')) {
      return 'trichy';
    }
    if (lower.contains('salem')) return 'salem';
    if (lower.contains('tirunelveli') || lower.contains('nellai')) {
      return 'tirunelveli';
    }
    if (lower.contains('vellore')) return 'vellore';
    if (lower.contains('tiruppur') || lower.contains('tirupur')) {
      return 'tiruppur';
    }
    if (lower.contains('erode')) return 'erode';
    if (lower.contains('chennai') || lower.contains('madras')) return 'chennai';
    return 'coimbatore';
  }

  /// Popular places in user's detected city (NO Home or Work!)
  static List<LocationItem> getPopularHubsForCity(
    String? city, {
    double? userLat,
    double? userLng,
  }) {
    String key = normalizeCityKey(city);

    // If real GPS coordinates are available, prioritize closest Tamil Nadu city!
    if (userLat != null && userLng != null) {
      key = getCityKeyFromCoordinates(userLat, userLng, fallbackKey: key);
    }

    final baseList = cityLandmarks[key] ??
        cityLandmarks['coimbatore'] ??
        cityLandmarks['chennai']!;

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

  /// Master list of Railway Junctions & Main Railway Stations with verified real GPS coordinates
  static const List<LocationItem> allTamilNaduJunctions = [
    LocationItem(
      id: 'cbe_junction',
      title: 'Coimbatore Junction Railway Station',
      subtitle: 'State Bank Road, Gopalapuram, Coimbatore - 641018',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 10.9982,
      longitude: 76.9634,
    ),
    LocationItem(
      id: 'cbe_north',
      title: 'Coimbatore North Railway Station',
      subtitle: 'Mettupalayam Road, Coimbatore North - 641043',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 11.0232,
      longitude: 76.9536,
    ),
    LocationItem(
      id: 'cbe_podanur',
      title: 'Podanur Junction Railway Station',
      subtitle: 'Railway Station Road, Podanur, Coimbatore - 641023',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 10.9632,
      longitude: 76.9934,
    ),
    LocationItem(
      id: 'tpr_railway',
      title: 'Tiruppur Railway Station',
      subtitle: 'Railway Station Road, Kumaran Road, Tiruppur - 641601',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 11.1118,
      longitude: 77.3468,
    ),
    LocationItem(
      id: 'erd_junction',
      title: 'Erode Junction Railway Station',
      subtitle: 'Mettur Road, Surampatti, Erode - 638002',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 11.3340,
      longitude: 77.7280,
    ),
    LocationItem(
      id: 'slm_junction',
      title: 'Salem Junction Railway Station',
      subtitle: 'Suramangalam Main Road, Salem - 636005',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 11.6700,
      longitude: 78.1180,
    ),
    LocationItem(
      id: 'chn_central',
      title: 'Chennai Central Railway Station (MGR Central)',
      subtitle: 'Kannappar Thidal, Periyamet, Chennai - 600003',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 13.0827,
      longitude: 80.2707,
    ),
    LocationItem(
      id: 'chn_egmore',
      title: 'Chennai Egmore Railway Station',
      subtitle: 'Gandhi Irwin Road, Egmore, Chennai - 600008',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 13.0784,
      longitude: 80.2612,
    ),
    LocationItem(
      id: 'chn_tambaram',
      title: 'Tambaram Railway Station',
      subtitle: 'GST Road, Tambaram, Chennai - 600045',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 12.9249,
      longitude: 80.1172,
    ),
    LocationItem(
      id: 'mdu_junction',
      title: 'Madurai Junction Railway Station',
      subtitle: 'Railway Feeder Road, Madurai - 625001',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 9.9252,
      longitude: 78.1119,
    ),
    LocationItem(
      id: 'try_junction',
      title: 'Tiruchirappalli Junction Railway Station',
      subtitle: 'Bharathiyar Salai, Sangillyandapuram, Tiruchirappalli - 620001',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 10.7933,
      longitude: 78.6856,
    ),
    LocationItem(
      id: 'ten_junction',
      title: 'Tirunelveli Junction Railway Station',
      subtitle: 'Railway Station Road, Tirunelveli - 627001',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 8.7300,
      longitude: 77.7120,
    ),
    LocationItem(
      id: 'vlr_katpadi',
      title: 'Katpadi Junction Railway Station',
      subtitle: 'Katpadi, Vellore - 632007',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 12.9730,
      longitude: 79.1380,
    ),
    LocationItem(
      id: 'dgl_junction',
      title: 'Dindigul Junction Railway Station',
      subtitle: 'Nagai Bypass Road, Dindigul - 624001',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 10.3644,
      longitude: 77.9803,
    ),
    LocationItem(
      id: 'karur_junction',
      title: 'Karur Junction Railway Station',
      subtitle: 'Railway Station Road, Karur - 639001',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 10.9575,
      longitude: 78.0828,
    ),
    LocationItem(
      id: 'thanjavur_junction',
      title: 'Thanjavur Junction Railway Station',
      subtitle: 'Railway Station Road, Thanjavur - 613001',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 10.7766,
      longitude: 79.1360,
    ),
    LocationItem(
      id: 'villupuram_junction',
      title: 'Villupuram Junction Railway Station',
      subtitle: 'Railway Station Road, Villupuram - 605602',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 11.9392,
      longitude: 79.4975,
    ),
    LocationItem(
      id: 'nagercoil_junction',
      title: 'Nagercoil Junction Railway Station',
      subtitle: 'Railway Station Road, Nagercoil - 629001',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 8.1783,
      longitude: 77.4334,
    ),
    LocationItem(
      id: 'pollachi_junction',
      title: 'Pollachi Junction Railway Station',
      subtitle: 'Railway Station Road, Pollachi - 642001',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 10.6625,
      longitude: 77.0142,
    ),
    LocationItem(
      id: 'mettupalayam_railway',
      title: 'Mettupalayam Railway Station',
      subtitle: 'Railway Station Road, Mettupalayam - 641301',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 11.2989,
      longitude: 76.9458,
    ),
    LocationItem(
      id: 'hosur_railway',
      title: 'Hosur Railway Station',
      subtitle: 'Station Road, Hosur - 635109',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 12.7236,
      longitude: 77.8300,
    ),
    LocationItem(
      id: 'cuddalore_junction',
      title: 'Cuddalore Port Junction Railway Station',
      subtitle: 'Cuddalore Port, Cuddalore - 607003',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 11.7453,
      longitude: 79.7711,
    ),
    LocationItem(
      id: 'kumbakonam_railway',
      title: 'Kumbakonam Railway Station',
      subtitle: 'Railway Station Road, Kumbakonam - 612001',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 10.9602,
      longitude: 79.3845,
    ),
    LocationItem(
      id: 'mayiladuthurai_junction',
      title: 'Mayiladuthurai Junction Railway Station',
      subtitle: 'Mayiladuthurai - 609001',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 11.0991,
      longitude: 79.6436,
    ),
    LocationItem(
      id: 'ooty_railway',
      title: 'Udhagamandalam (Ooty) Railway Station',
      subtitle: 'Ooty, Nilgiris - 643001',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 11.4086,
      longitude: 76.6974,
    ),
    LocationItem(
      id: 'palakkad_junction',
      title: 'Palakkad Junction Railway Station (Olavakkode)',
      subtitle: 'Railway Colony, Olavakkode, Palakkad - 678002',
      distance: '',
      icon: Icons.train_rounded,
      latitude: 10.7937,
      longitude: 76.6496,
    ),
  ];

  /// Master list of Airports with verified real GPS coordinates
  static const List<LocationItem> allTamilNaduAirports = [
    LocationItem(
      id: 'cbe_airport',
      title: 'Coimbatore International Airport (CJB)',
      subtitle: 'Airport Road, Civil Aerodrome Post, Peelamedu, Coimbatore - 641014',
      distance: '',
      icon: Icons.flight_takeoff_rounded,
      latitude: 11.0300,
      longitude: 77.0434,
    ),
    LocationItem(
      id: 'chn_airport',
      title: 'Chennai International Airport (MAA)',
      subtitle: 'Grand Southern Trunk (GST) Road, Meenambakkam, Chennai - 600027',
      distance: '',
      icon: Icons.flight_takeoff_rounded,
      latitude: 12.9941,
      longitude: 80.1709,
    ),
    LocationItem(
      id: 'try_airport',
      title: 'Tiruchirappalli International Airport (TRZ)',
      subtitle: 'Trichy-Pudukkottai National Highway, Trichy - 620007',
      distance: '',
      icon: Icons.flight_takeoff_rounded,
      latitude: 10.7654,
      longitude: 78.7097,
    ),
    LocationItem(
      id: 'mdu_airport',
      title: 'Madurai International Airport (IXM)',
      subtitle: 'Airport Road, Avaniyapuram, Madurai - 625022',
      distance: '',
      icon: Icons.flight_takeoff_rounded,
      latitude: 9.8345,
      longitude: 78.0934,
    ),
    LocationItem(
      id: 'slm_airport',
      title: 'Salem Airport (SXV)',
      subtitle: 'Salem-Bangalore Highway, Kamalapuram, Salem - 636309',
      distance: '',
      icon: Icons.flight_takeoff_rounded,
      latitude: 11.7800,
      longitude: 78.0650,
    ),
    LocationItem(
      id: 'tcr_airport',
      title: 'Tuticorin Airport (TCR)',
      subtitle: 'Vagaikulam, Thoothukudi - 628103',
      distance: '',
      icon: Icons.flight_takeoff_rounded,
      latitude: 8.7240,
      longitude: 78.0260,
    ),
    LocationItem(
      id: 'vlr_airport',
      title: 'Vellore Airport (VLR)',
      subtitle: 'Airport Road, Abdullapuram, Vellore - 632010',
      distance: '',
      icon: Icons.flight_takeoff_rounded,
      latitude: 12.9090,
      longitude: 79.0670,
    ),
    LocationItem(
      id: 'blr_airport',
      title: 'Kempegowda International Airport (BLR)',
      subtitle: 'KIAL Road, Devanahalli, Bengaluru - 560300',
      distance: '',
      icon: Icons.flight_takeoff_rounded,
      latitude: 13.1986,
      longitude: 77.7066,
    ),
    LocationItem(
      id: 'cok_airport',
      title: 'Cochin International Airport (COK)',
      subtitle: 'Nedumbassery, Kochi, Kerala - 683111',
      distance: '',
      icon: Icons.flight_takeoff_rounded,
      latitude: 10.1518,
      longitude: 76.3930,
    ),
    LocationItem(
      id: 'ccj_airport',
      title: 'Calicut International Airport (CCJ)',
      subtitle: 'Karipur, Malappuram, Kerala - 673647',
      distance: '',
      icon: Icons.flight_takeoff_rounded,
      latitude: 11.1367,
      longitude: 75.9553,
    ),
  ];

  /// Returns the exact nearest Railway Junction / Main Railway Station directly based on real GPS coordinates
  static LocationItem getJunctionForLocation({
    String? city,
    double? userLat,
    double? userLng,
  }) {
    if (userLat != null && userLng != null) {
      LocationItem? closest;
      double minDistance = double.infinity;
      for (final j in allTamilNaduJunctions) {
        if (j.latitude == null || j.longitude == null) continue;
        final dist = Geolocator.distanceBetween(userLat, userLng, j.latitude!, j.longitude!);
        if (dist < minDistance) {
          minDistance = dist;
          closest = j;
        }
      }
      if (closest != null) {
        return closest;
      }
    }

    final key = normalizeCityKey(city);
    for (final j in allTamilNaduJunctions) {
      final subLower = j.subtitle.toLowerCase();
      final titleLower = j.title.toLowerCase();
      if (subLower.contains(key) || titleLower.contains(key)) {
        return j;
      }
    }
    return allTamilNaduJunctions.first;
  }

  /// Returns the exact nearest Airport directly based on real GPS coordinates
  static LocationItem getAirportForLocation({
    String? city,
    double? userLat,
    double? userLng,
  }) {
    if (userLat != null && userLng != null) {
      LocationItem? closest;
      double minDistance = double.infinity;
      for (final a in allTamilNaduAirports) {
        if (a.latitude == null || a.longitude == null) continue;
        final dist = Geolocator.distanceBetween(userLat, userLng, a.latitude!, a.longitude!);
        if (dist < minDistance) {
          minDistance = dist;
          closest = a;
        }
      }
      if (closest != null) {
        return closest;
      }
    }

    final key = normalizeCityKey(city);
    if (key == 'chennai') return allTamilNaduAirports[1];
    if (key == 'trichy') return allTamilNaduAirports[2];
    if (key == 'madurai') return allTamilNaduAirports[3];
    if (key == 'salem') return allTamilNaduAirports[4];
    return allTamilNaduAirports.first; // Coimbatore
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
