class UserModel {
  final int id;
  final String name;
  final String? email;
  final String? imageUrl;
  final bool isOnline;

  UserModel({
    required this.id,
    required this.name,
    this.email,
    this.imageUrl,
    this.isOnline = false,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      imageUrl: json['image_url'],
    );
  }
}
