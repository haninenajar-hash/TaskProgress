import '../utils/formatters.dart';
import 'activity.dart';
import 'task.dart';

class Project {
  final int id;
  final String name;
  final String description;
  final DateTime? startDate;
  final DateTime? endDate;
  final String status;
  final int managerId;
  final String managerName;
  final int membersCount;
  final int tasksCount;
  final int doneCount;
  final int overdueCount;
  final int progress;
  final List<ProjectMember> members;
  final List<Task> tasks;
  final List<Activity> activity;

  const Project({
    required this.id,
    required this.name,
    required this.description,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.managerId,
    required this.managerName,
    required this.membersCount,
    required this.tasksCount,
    required this.doneCount,
    required this.overdueCount,
    required this.progress,
    this.members = const [],
    this.tasks = const [],
    this.activity = const [],
  });

  factory Project.fromJson(Map<String, dynamic> json) => Project(
        id: asInt(json['id']),
        name: asString(json['name']),
        description: asString(json['description']),
        startDate: asDate(json['start_date']),
        endDate: asDate(json['end_date']),
        status: asString(json['status']),
        managerId: asInt(json['manager_id']),
        managerName: asString(json['manager_name']),
        membersCount: asInt(json['members_count']),
        tasksCount: asInt(json['tasks_count']),
        doneCount: asInt(json['done_count']),
        overdueCount: asInt(json['overdue_count']),
        progress: asInt(json['progress']),
        members: (json['members'] as List? ?? []).map((e) => ProjectMember.fromJson(e)).toList(),
        tasks: (json['tasks'] as List? ?? []).map((e) => Task.fromJson(e)).toList(),
        activity: (json['activity'] as List? ?? []).map((e) => Activity.fromJson(e)).toList(),
      );

  bool get isArchived => status == 'archived';
}

class ProjectMember {
  final int id;
  final String firstName;
  final String lastName;
  final String email;
  final String jobTitle;
  final String department;
  final String status;
  final int openTasks;

  const ProjectMember({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.jobTitle,
    required this.department,
    required this.status,
    required this.openTasks,
  });

  factory ProjectMember.fromJson(Map<String, dynamic> json) => ProjectMember(
        id: asInt(json['id']),
        firstName: asString(json['first_name']),
        lastName: asString(json['last_name']),
        email: asString(json['email']),
        jobTitle: asString(json['job_title']),
        department: asString(json['department']),
        status: asString(json['status']),
        openTasks: asInt(json['open_tasks']),
      );

  String get fullName => '$firstName $lastName';
  String get initials => '${firstName.isNotEmpty ? firstName[0] : ''}${lastName.isNotEmpty ? lastName[0] : ''}'.toUpperCase();
}
