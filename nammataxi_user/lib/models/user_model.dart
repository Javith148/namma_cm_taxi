class UserModel {
  final String name;
  final String phoneNumber;
  final String? email;
  final String gender;
  final String dob;

  const UserModel({
    required this.name,
    required this.phoneNumber,
    this.email,
    required this.gender,
    required this.dob,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'phoneNumber': phoneNumber,
    'email': email ?? '',
    'gender': gender,
    'dob': dob,
  };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    name: json['name'] as String? ?? 'User',
    phoneNumber: json['phoneNumber'] as String? ?? '',
    email: json['email'] as String?,
    gender: json['gender'] as String? ?? 'Not specified',
    dob: json['dob'] as String? ?? '',
  );
}
