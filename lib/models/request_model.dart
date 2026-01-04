class Request {
  final int? id;
  final String type; // 'Cuti', 'Izin', 'Lembur'
  final String employeeName;
  final String employeeEmail;
  final String startDate;
  final String? endDate; // null for Izin and Lembur
  final String reason;
  final String status; // 'Pending', 'Approved', 'Rejected'
  final DateTime createdAt;

  Request({
    this.id,
    required this.type,
    required this.employeeName,
    required this.employeeEmail,
    required this.startDate,
    this.endDate,
    required this.reason,
    this.status = 'Pending',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'employee_name': employeeName,
      'employee_email': employeeEmail,
      'start_date': startDate,
      'end_date': endDate,
      'reason': reason,
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Request.fromMap(Map<String, dynamic> map) {
    return Request(
      id: map['id'] as int?,
      type: map['type'] as String,
      employeeName: map['employee_name'] as String,
      employeeEmail: map['employee_email'] as String,
      startDate: map['start_date'] as String,
      endDate: map['end_date'] as String?,
      reason: map['reason'] as String,
      status: map['status'] as String? ?? 'Pending',
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  factory Request.fromApiJson(Map<String, dynamic> json) {
    return Request(
      id: json['id'] as int?,
      type: json['type'] as String,
      employeeName: json['employeeName'] as String,
      employeeEmail: json['employeeEmail'] as String,
      startDate: json['startDate'] as String,
      endDate: json['endDate'] as String?,
      reason: json['reason'] as String,
      status: json['status'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  Request copyWith({
    int? id,
    String? type,
    String? employeeName,
    String? employeeEmail,
    String? startDate,
    String? endDate,
    String? reason,
    String? status,
    DateTime? createdAt,
  }) {
    return Request(
      id: id ?? this.id,
      type: type ?? this.type,
      employeeName: employeeName ?? this.employeeName,
      employeeEmail: employeeEmail ?? this.employeeEmail,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      reason: reason ?? this.reason,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  String get displayDate {
    if (endDate != null && endDate!.isNotEmpty) {
      return '$startDate - $endDate';
    }
    return startDate;
  }
}

