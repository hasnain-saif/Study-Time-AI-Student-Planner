class UserModel {
  final String id;
  final String name;
  final String fatherName;
  final String sapId;
  final String semester;
  final String email;

  UserModel({
    required this.id,
    required this.name,
    required this.fatherName,
    required this.sapId,
    required this.semester,
    required this.email,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['_id'] ?? "",
      name: json['name'] ?? "",
      fatherName: json['fatherName'] ?? "",
      sapId: json['sapId'] ?? "",
      semester: json['semester'] ?? "",
      email: json['email'] ?? "",
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'name': name,
      'fatherName': fatherName,
      'sapId': sapId,
      'semester': semester,
      'email': email,
    };
  }
}
