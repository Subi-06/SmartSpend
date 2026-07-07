class UserModel {
  final String uid;
  final String email;
  final String displayName;
  final String currency;
  final bool isDarkMode;

  UserModel({
    required this.uid,
    required this.email,
    required this.displayName,
    this.currency = 'INR (₹)',
    this.isDarkMode = true,
  });

  UserModel copyWith({
    String? uid,
    String? email,
    String? displayName,
    String? currency,
    bool? isDarkMode,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      currency: currency ?? this.currency,
      isDarkMode: isDarkMode ?? this.isDarkMode,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'currency': currency,
      'isDarkMode': isDarkMode,
    };
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      uid: json['uid'] ?? '',
      email: json['email'] ?? '',
      displayName: json['displayName'] ?? '',
      currency: json['currency'] ?? 'INR (₹)',
      isDarkMode: json['isDarkMode'] ?? true,
    );
  }
}
