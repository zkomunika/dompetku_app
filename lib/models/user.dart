class User {
  final int id;
  final String name;
  final String email;
  final String? whatsapp;

  User({required this.id, required this.name, required this.email, this.whatsapp});

  factory User.fromJson(Map<String, dynamic> json) => User(
    id: json['id'],
    name: json['name'],
    email: json['email'],
    whatsapp: json['whatsapp'],
  );
}