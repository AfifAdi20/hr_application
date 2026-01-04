class Employee {
  final int? id;
  final String name;
  final String email;
  final String phone;
  final String password;
  final String? position;
  final String? department;
  final String? photoPath;
  final DateTime createdAt;

  Employee({
    this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.password,
    this.position,
    this.department,
    this.photoPath,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'password': password,
      'position': position,
      'department': department,
      'photo_path': photoPath,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Employee.fromMap(Map<String, dynamic> map) {
    return Employee(
      id: map['id'] as int?,
      name: map['name'] as String,
      email: map['email'] as String,
      phone: map['phone'] as String,
      password: map['password'] as String,
      position: map['position'] as String?,
      department: map['department'] as String?,
      photoPath: map['photo_path'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  factory Employee.fromApiJson(Map<String, dynamic> json) {
    return Employee(
      id: json['id'] as int?,
      name: json['name'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String,
      password: '',
      position: json['position'] as String?,
      department: json['department'] as String?,
      photoPath: json['photoPath'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  Employee copyWith({
    int? id,
    String? name,
    String? email,
    String? phone,
    String? password,
    String? position,
    String? department,
    String? photoPath,
    DateTime? createdAt,
  }) {
    return Employee(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      password: password ?? this.password,
      position: position ?? this.position,
      department: department ?? this.department,
      photoPath: photoPath ?? this.photoPath,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

