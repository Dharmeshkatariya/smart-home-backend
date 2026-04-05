class AuthUser {
  final String id;
  final String email;
  final String? username;
  final String? fullName;
  final String? role;
  final String? tenantId;
  final String? token;
  final String? refreshToken;

  AuthUser({
    required this.id,
    required this.email,
    this.username,
    this.fullName,
    this.role,
    this.tenantId,
    this.token,
    this.refreshToken,
  });

  Map<String, dynamic> toJson() {
    return {
      "id": id,
      "email": email,
      "username": username,
      "fullName": fullName,
      "role": role,
      "tenantId": tenantId,
      "token": token,
      "refreshToken": refreshToken,
    };
  }

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json["id"]?.toString() ??
          json["_id"]?.toString() ??
          json["userId"]?.toString() ?? "",
      email: json["email"] ?? "",
      username: json["username"] ?? json["email"],
      fullName: json["fullName"] ?? json["name"] ?? json["displayName"],
      role: json["role"]?.toString(),
      tenantId: json["tenantId"]?.toString(),
      token: json["token"] ?? json["accessToken"],
      refreshToken: json["refreshToken"],
    );
  }
}