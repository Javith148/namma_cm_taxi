import '../core/constants/api_constants.dart';
import 'bank_account_model.dart';

enum AccountStatus {
  pending,  // Under Review by Admin
  approved, // Admin Approved - can go online
  rejected, // Admin Rejected with reason
}

class DriverModel {
  final String id;
  final String name;
  final String phone;
  final String email;
  final String city;
  final String? district;
  final String? area;
  final String vehicleCategory;
  final String vehicleModel;
  final String vehicleNumber;
  final String licenseNumber;
  final AccountStatus accountStatus;
  final String rejectionReason;

  // Real Document Image Paths
  final String? profilePhotoPath;
  final String? licenseFrontPath;
  final String? licenseBackPath;
  final String? rcBookPath;

  // Bank Account Details for Payout
  final BankAccountModel? bankAccount;

  // Real Performance Stats (Start from 0 for new driver)
  final double rating;
  final int totalTrips;
  final double walletBalance;
  final String joiningDate;

  const DriverModel({
    required this.id,
    required this.name,
    required this.phone,
    this.email = '',
    required this.city,
    this.district = 'Coimbatore',
    this.area = 'Gandhipuram',
    required this.vehicleCategory,
    required this.vehicleModel,
    required this.vehicleNumber,
    required this.licenseNumber,
    this.accountStatus = AccountStatus.pending,
    this.rejectionReason = '',
    this.profilePhotoPath,
    this.licenseFrontPath,
    this.licenseBackPath,
    this.rcBookPath,
    this.bankAccount,
    this.rating = 5.0,
    this.totalTrips = 0,
    this.walletBalance = 0.0,
    this.joiningDate = 'Today',
  });

  bool get isApproved => accountStatus == AccountStatus.approved;
  bool get isPending => accountStatus == AccountStatus.pending;
  bool get isRejected => accountStatus == AccountStatus.rejected;

  bool get hasBankConfigured => bankAccount != null && bankAccount!.isComplete;

  DriverModel copyWith({
    String? id,
    String? name,
    String? phone,
    String? email,
    String? city,
    String? district,
    String? area,
    String? vehicleCategory,
    String? vehicleModel,
    String? vehicleNumber,
    String? licenseNumber,
    AccountStatus? accountStatus,
    String? rejectionReason,
    String? profilePhotoPath,
    String? licenseFrontPath,
    String? licenseBackPath,
    String? rcBookPath,
    BankAccountModel? bankAccount,
    double? rating,
    int? totalTrips,
    double? walletBalance,
    String? joiningDate,
  }) {
    return DriverModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      city: city ?? this.city,
      district: district ?? this.district,
      area: area ?? this.area,
      vehicleCategory: vehicleCategory ?? this.vehicleCategory,
      vehicleModel: vehicleModel ?? this.vehicleModel,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      licenseNumber: licenseNumber ?? this.licenseNumber,
      accountStatus: accountStatus ?? this.accountStatus,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      profilePhotoPath: profilePhotoPath ?? this.profilePhotoPath,
      licenseFrontPath: licenseFrontPath ?? this.licenseFrontPath,
      licenseBackPath: licenseBackPath ?? this.licenseBackPath,
      rcBookPath: rcBookPath ?? this.rcBookPath,
      bankAccount: bankAccount ?? this.bankAccount,
      rating: rating ?? this.rating,
      totalTrips: totalTrips ?? this.totalTrips,
      walletBalance: walletBalance ?? this.walletBalance,
      joiningDate: joiningDate ?? this.joiningDate,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'city': city,
      'district': district,
      'area': area,
      'vehicle_category': vehicleCategory,
      'vehicle_model': vehicleModel,
      'vehicle_number': vehicleNumber,
      'license_number': licenseNumber,
      'account_status': accountStatus.name,
      'rejection_reason': rejectionReason,
      'profile_photo_path': profilePhotoPath,
      'license_front_path': licenseFrontPath,
      'license_back_path': licenseBackPath,
      'rc_book_path': rcBookPath,
      'bank_account': bankAccount?.toJson(),
      'rating': rating,
      'total_trips': totalTrips,
      'wallet_balance': walletBalance,
      'joining_date': joiningDate,
    };
  }

  factory DriverModel.fromJson(Map<String, dynamic> json) {
    AccountStatus status = AccountStatus.pending;
    if (json['account_status'] == 'approved') {
      status = AccountStatus.approved;
    } else if (json['account_status'] == 'rejected') {
      status = AccountStatus.rejected;
    }

    return DriverModel(
      id: (json['driver_id'] ?? json['id'])?.toString() ?? 'DRV-TN-1',
      name: json['name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      city: json['city']?.toString() ?? 'Coimbatore',
      district: json['district']?.toString() ?? json['city']?.toString() ?? 'Coimbatore',
      area: json['area']?.toString() ?? 'Gandhipuram',
      vehicleCategory: json['vehicle_category']?.toString() ?? 'Daily Ride (Mini Cab)',
      vehicleModel: json['vehicle_model']?.toString() ?? '',
      vehicleNumber: json['vehicle_number']?.toString() ?? '',
      licenseNumber: json['license_number']?.toString() ?? '',
      accountStatus: status,
      rejectionReason: json['rejection_reason']?.toString() ?? '',
      profilePhotoPath: json['profile_photo_path']?.toString(),
      licenseFrontPath: json['license_front_path']?.toString(),
      licenseBackPath: json['license_back_path']?.toString(),
      rcBookPath: json['rc_book_path']?.toString(),
      bankAccount: json['bank_account'] is Map
          ? BankAccountModel.fromJson(Map<String, dynamic>.from(json['bank_account'] as Map))
          : ((json['account_number'] != null && json['account_number'].toString().isNotEmpty)
              ? BankAccountModel(
                  accountHolderName: json['account_holder_name']?.toString() ?? json['name']?.toString() ?? '',
                  accountNumber: json['account_number']?.toString() ?? '',
                  ifscCode: json['ifsc_code']?.toString() ?? '',
                  bankName: json['bank_name']?.toString() ?? '',
                  branchName: json['branch_name']?.toString() ?? '',
                )
              : null),
      rating: double.tryParse(json['rating']?.toString() ?? '') ?? 5.0,
      totalTrips: int.tryParse(json['total_trips']?.toString() ?? '') ?? 0,
      walletBalance: double.tryParse(json['wallet_balance']?.toString() ?? '') ?? 0.0,
      joiningDate: json['joining_date']?.toString() ?? 'Today',
    );
  }

  String? get profilePhotoUrl {
    if (profilePhotoPath == null || profilePhotoPath!.trim().isEmpty) return null;
    final raw = profilePhotoPath!.trim();
    final base = ApiConstants.serverUrl.replaceAll(RegExp(r'/+$'), '');

    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      final uri = Uri.tryParse(raw);
      if (uri != null) {
        final host = uri.host.toLowerCase();
        if (host == 'localhost' || host == '127.0.0.1' || host.contains('ngrok')) {
          final cleanPath = uri.path.replaceAll(RegExp(r'^/+'), '');
          return '$base/$cleanPath';
        }
      }
      return raw;
    }
    return '$base/${raw.startsWith('/') ? raw.substring(1) : raw}';
  }
}
