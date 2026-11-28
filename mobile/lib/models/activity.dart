import '../utils/formatters.dart';

/// Ligne de l'historique d'activité.
class Activity {
  final int id;
  final String action;
  final String? oldValue;
  final String? newValue;
  final String details;
  final DateTime? createdAt;
  final String actorName;
  final int? projectId;
  final String projectName;
  final int? taskId;
  final String taskTitle;

  const Activity({
    required this.id,
    required this.action,
    required this.oldValue,
    required this.newValue,
    required this.details,
    required this.createdAt,
    required this.actorName,
    required this.projectId,
    required this.projectName,
    required this.taskId,
    required this.taskTitle,
  });

  factory Activity.fromJson(Map<String, dynamic> json) => Activity(
        id: asInt(json['id']),
        action: asString(json['action']),
        oldValue: json['old_value']?.toString(),
        newValue: json['new_value']?.toString(),
        details: asString(json['details']),
        createdAt: asDate(json['created_at']),
        actorName: asString(json['actor_name']),
        projectId: asIntOrNull(json['project_id']),
        projectName: asString(json['project_name']),
        taskId: asIntOrNull(json['task_id']),
        taskTitle: asString(json['task_title']),
      );
}

/// Notification reçue par l'utilisateur.
class AppNotification {
  final int id;
  final String type;
  final String title;
  final String message;
  final int? taskId;
  final int? projectId;
  final bool isRead;
  final DateTime? createdAt;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.taskId,
    required this.projectId,
    required this.isRead,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) => AppNotification(
        id: asInt(json['id']),
        type: asString(json['type']),
        title: asString(json['title']),
        message: asString(json['message']),
        taskId: asIntOrNull(json['task_id']),
        projectId: asIntOrNull(json['project_id']),
        isRead: asBool(json['is_read']),
        createdAt: asDate(json['created_at']),
      );
}
