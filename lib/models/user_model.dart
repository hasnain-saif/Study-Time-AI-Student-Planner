class UserModel {
  final String id;
  final String name;
  final String fatherName;
  final String sapId;
  final String semester;
  final String email;

  const UserModel({
    required this.id,
    required this.name,
    this.fatherName = '',
    this.sapId = '',
    this.semester = '',
    required this.email,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
    id: (json['id'] ?? json['_id'] ?? '').toString(),
    name: (json['full_name'] ?? json['name'] ?? '').toString(),
    fatherName: (json['fatherName'] ?? json['father_name'] ?? '').toString(),
    sapId: (json['sapId'] ?? json['sap_id'] ?? '').toString(),
    semester: (json['semester'] ?? '').toString(),
    email: (json['email'] ?? '').toString(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'full_name': name,
    'fatherName': fatherName,
    'sapId': sapId,
    'semester': semester,
    'email': email,
  };
}
