import '../utils/formatters.dart';

class AppUser {
  final int id;
  final String firstName;
  final String lastName;
  final String email;
  final String jobTitle;
  final String department;
  final String role; // 'manager' ou 'employee'
  final String roleLabel;
  final String status; // 'active' ou 'inactive'
  final DateTime? createdAt;
  final DateTime? lastLoginAt;
  final int openTasks;
  final int overdueTasks;

  const AppUser({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.jobTitle,
    required this.department,
    required this.role,
    required this.roleLabel,
    required this.status,
    this.createdAt,
    this.lastLoginAt,
    this.openTasks = 0,
    this.overdueTasks = 0,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: asInt(json['id']),
        firstName: asString(json['first_name']),
        lastName: asString(json['last_name']),
        email: asString(json['email']),
        jobTitle: asString(json['job_title']),
        department: asString(json['department']),
        role: asString(json['role']),
        roleLabel: asString(json['role_label']),
        status: asString(json['status']),
        createdAt: asDate(json['created_at']),
        lastLoginAt: asDate(json['last_login_at']),
        openTasks: asInt(json['open_tasks']),
        overdueTasks: asInt(json['overdue_tasks']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
        'job_title': jobTitle,
        'department': department,
        'role': role,
        'role_label': roleLabel,
        'status': status,
        'created_at': createdAt?.toIso8601String(),
        'last_login_at': lastLoginAt?.toIso8601String(),
      };

  String get fullName => '$firstName $lastName';
  String get initials =>
      '${firstName.isNotEmpty ? firstName[0] : ''}${lastName.isNotEmpty ? lastName[0] : ''}'.toUpperCase();
  bool get isManager => role == 'manager';
  bool get isActive => status == 'active';
}

class Role {
  final int id;
  final String code;
  final String label;
  final String description;
  final int usersCount;
  final List<String> permissions;

  const Role({
    required this.id,
    required this.code,
    required this.label,
    required this.description,
    required this.usersCount,
    required this.permissions,
  });

  factory Role.fromJson(Map<String, dynamic> json) => Role(
        id: asInt(json['id']),
        code: asString(json['code']),
        label: asString(json['label']),
        description: asString(json['description']),
        usersCount: asInt(json['users_count']),
        permissions: (json['permissions'] as List? ?? []).map((e) => e.toString()).toList(),
      );
}
