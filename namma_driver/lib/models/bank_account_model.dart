class BankAccountModel {
  final String accountHolderName;
  final String accountNumber;
  final String ifscCode;
  final String bankName;
  final String branchName;
  final String? passbookPhotoPath;
  final bool isVerified;
  final DateTime? updatedAt;

  const BankAccountModel({
    required this.accountHolderName,
    required this.accountNumber,
    required this.ifscCode,
    required this.bankName,
    required this.branchName,
    this.passbookPhotoPath,
    this.isVerified = false,
    this.updatedAt,
  });

  bool get isComplete =>
      accountHolderName.trim().isNotEmpty &&
      accountNumber.trim().isNotEmpty &&
      ifscCode.trim().isNotEmpty &&
      bankName.trim().isNotEmpty &&
      (passbookPhotoPath != null && passbookPhotoPath!.isNotEmpty);

  BankAccountModel copyWith({
    String? accountHolderName,
    String? accountNumber,
    String? ifscCode,
    String? bankName,
    String? branchName,
    String? passbookPhotoPath,
    bool? isVerified,
    DateTime? updatedAt,
  }) {
    return BankAccountModel(
      accountHolderName: accountHolderName ?? this.accountHolderName,
      accountNumber: accountNumber ?? this.accountNumber,
      ifscCode: ifscCode ?? this.ifscCode,
      bankName: bankName ?? this.bankName,
      branchName: branchName ?? this.branchName,
      passbookPhotoPath: passbookPhotoPath ?? this.passbookPhotoPath,
      isVerified: isVerified ?? this.isVerified,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'account_holder_name': accountHolderName,
      'account_number': accountNumber,
      'ifsc_code': ifscCode,
      'bank_name': bankName,
      'branch_name': branchName,
      'passbook_photo_path': passbookPhotoPath,
      'is_verified': isVerified,
      'updated_at': updatedAt?.toIso8601String(),
    };
  }

  factory BankAccountModel.fromJson(Map<String, dynamic> json) {
    return BankAccountModel(
      accountHolderName: json['account_holder_name'] as String? ?? '',
      accountNumber: json['account_number'] as String? ?? '',
      ifscCode: json['ifsc_code'] as String? ?? '',
      bankName: json['bank_name'] as String? ?? '',
      branchName: json['branch_name'] as String? ?? '',
      passbookPhotoPath: json['passbook_photo_path'] as String?,
      isVerified: json['is_verified'] as bool? ?? false,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
    );
  }
}
