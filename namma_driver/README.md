# Namma CM Driver 🚖

Official Driver Partner application for **Namma CM Taxi**, developed in Flutter with the exact same visual design system, colors, typography, and zero-commission ethos.

---

## 🎨 Theme & Brand Identity (Matched with User App)
- **Primary Yellow**: `#FFB300` (Taxi Gold), `#FFA000`, `#FFF8E1`
- **Secondary Red**: `#D32F2F` (Crimson Red), `#B71C1C`, `#FFEBEE`
- **Status Colors**: Duty Emerald Online (`#10B981`), Neutral Grey Offline (`#6B7280`)
- **Typography**:
  - Headings & Badges: **Poppins**
  - Body & Numbers: **Inter**
- **Brand Slogans**:
  - *Ungal Uzhaippu, Namma Vetri (Your Hard Work, Our Success)*
  - *Zero Commission • Instant Payouts • Safe Navigation*

---

## 🚀 Key Modules & Architecture

```
lib/
├── core/
│   ├── constants/
│   │   ├── app_colors.dart         # Exact taxi amber gold & crimson palette
│   │   └── app_strings.dart        # Bilingual English & Tamil strings
│   ├── services/
│   │   ├── location_service.dart   # GPS coordinates & Tamil Nadu reverse geocoding
│   │   └── storage_service.dart    # SharedPreferences with resilient in-memory fallback
│   └── theme/
│       └── app_theme.dart          # Poppins + Inter typography & Material 3 styling
├── models/
│   ├── driver_model.dart           # Driver profile, vehicle specs, and badge status
│   ├── ride_request_model.dart     # Incoming ride request, passenger info, OTP
│   ├── trip_model.dart             # Completed trip history data
│   └── earnings_model.dart         # Daily, weekly, monthly stats and incentive targets
├── providers/
│   ├── auth_provider.dart          # Login, OTP verification & Instant Auto-Approval
│   ├── driver_duty_provider.dart   # Online/offline duty toggle & auto ride simulation
│   ├── trip_provider.dart          # Ride lifecycle: Incoming -> Accepted -> Arrived -> Start with OTP -> Complete
│   ├── earnings_provider.dart      # Wallet balance, instant payout, and incentive calculations
│   └── navigation_provider.dart    # 5-tab bottom navigation shell
├── screens/
│   ├── splash/                     # Animated taxi emblem splash with Tamil slogans
│   ├── auth/                       # Phone login, 4-digit OTP, and Auto-Approved registration
│   ├── duty/                       # Map radar, online/offline switch, and live ride sheets
│   ├── earnings/                   # Wallet balance, weekly bar chart, and instant bank payout
│   ├── trips/                      # Filterable ride history (All, UPI, Cash)
│   ├── ratings/                    # 4.9★ rating breakdown, passenger reviews & badges
│   ├── profile/                    # Driver ID card, verified documents & SOS helpline
│   └── main_layout_screen.dart     # Bottom navigation bar
└── main.dart                       # App initialization with offline font protection
```

---

## ⚡ Complete Ride Lifecycle Flow

1. **Duty Toggle**: Driver flips toggle from **OFFLINE** to **ONLINE (Go Online)**.
2. **Incoming Ride Alert**: 15-second countdown timer with passenger details (*Karthik Raja*, 4.9 ★, Vadapalani to Express Avenue, ₹185).
3. **Heading to Pickup**: Live route on map, passenger Call & Chat shortcuts, and **"Arrived at Pickup"** button.
4. **OTP Verification**: Enter 4-digit Ride Start OTP (`7392` matching the User App) to start the trip.
5. **Trip in Progress**: Safe navigation to destination with 112 SOS hotline.
6. **Ride Completion & Zero-Commission Receipt**: 100% fare payout to driver, 5-star passenger rating, and instant return to radar.
7. **Instant Payout**: One-tap transfer from Wallet to Bank / UPI (*GPay / PhonePe*).

---

## 🛠️ How to Run

```bash
cd namma_driver
flutter run
```
