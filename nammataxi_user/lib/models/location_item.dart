import 'package:flutter/material.dart';

class LocationItem {
  final String id;
  final String title;
  final String subtitle;
  final String distance;
  final IconData icon;

  const LocationItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.distance,
    required this.icon,
  });

  static List<LocationItem> get dummyLocations => [
    const LocationItem(
      id: 'loc_home',
      title: 'Home',
      subtitle: 'Anna Nagar West Extension, Chennai',
      distance: '3.4 km',
      icon: Icons.home_rounded,
    ),
    const LocationItem(
      id: 'loc_work',
      title: 'Work / Office',
      subtitle: 'Tidel Park, Rajiv Gandhi Salai, Taramani',
      distance: '12.8 km',
      icon: Icons.work_rounded,
    ),
    const LocationItem(
      id: 'loc_airport',
      title: 'Chennai International Airport (MAA)',
      subtitle: 'GST Road, Meenambakkam',
      distance: '15.2 km',
      icon: Icons.flight_takeoff_rounded,
    ),
    const LocationItem(
      id: 'loc_central',
      title: 'Puratchi Thalaivar Dr. M.G.R Central',
      subtitle: 'Kannappar Thidal, Periyamet, Chennai',
      distance: '8.5 km',
      icon: Icons.train_rounded,
    ),
    const LocationItem(
      id: 'loc_mall',
      title: 'Express Avenue Mall',
      subtitle: 'Whites Road, Royapettah',
      distance: '6.1 km',
      icon: Icons.shopping_bag_rounded,
    ),
  ];
}
