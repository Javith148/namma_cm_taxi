import 'package:flutter/material.dart';

class PromoBanner {
  final String id;
  final String title;
  final String discountText;
  final String couponCode;
  final String description;
  final Color primaryColor;
  final Color accentColor;
  final IconData icon;

  const PromoBanner({
    required this.id,
    required this.title,
    required this.discountText,
    required this.couponCode,
    required this.description,
    required this.primaryColor,
    required this.accentColor,
    required this.icon,
  });

  static List<PromoBanner> get dummyPromos => [
    const PromoBanner(
      id: 'promo_1',
      title: 'First Ride Offer',
      discountText: 'FLAT 50% OFF',
      couponCode: 'NAMMA50',
      description: 'Valid on Auto and Mini Cabs up to ₹75',
      primaryColor: Color(0xFFFFB300),
      accentColor: Color(0xFFD32F2F),
      icon: Icons.local_offer_rounded,
    ),
    const PromoBanner(
      id: 'promo_2',
      title: 'Daily Commute Pass',
      discountText: 'Save ₹300/week',
      couponCode: 'OFFICEPASS',
      description: 'Zero surge guarantee on peak office hours',
      primaryColor: Color(0xFFFFA000),
      accentColor: Color(0xFFC62828),
      icon: Icons.card_membership_rounded,
    ),
    const PromoBanner(
      id: 'promo_3',
      title: 'Weekend Outstation',
      discountText: '₹250 Cashback',
      couponCode: 'WEEKENDTRIP',
      description: 'Book Pondy, Mahabs or Ooty with top drivers',
      primaryColor: Color(0xFFFFC107),
      accentColor: Color(0xFFB71C1C),
      icon: Icons.landscape_rounded,
    ),
  ];
}
