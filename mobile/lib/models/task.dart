import '../utils/formatters.dart';
import 'activity.dart';
import 'deliverable.dart';

class Task {
  final int id;
  final int projectId;
  final String projectName;
  final String projectStatus;
  final int? assigneeId;
  final String assigneeName;
  final String createdByName;
  final String title;
  final String description;
  final String priority;
  final String status;
  final int progress;
  final String expectedDeliverables;
  final DateTime? createdAt;
  final DateTime? startDate;
  final DateTime? dueDate;
  final DateTime? completedAt;
  final bool isOverdue;
  final int deliverablesCount;
  final List<TaskComment> comments;
  final List<Deliverable> deliverables;
  final List<Activity> history;

  const Task({
    required this.id,
    required this.projectId,
    required this.projectName,
    required this.projectStatus,
    required this.assigneeId,
    required this.assigneeName,
    required this.createdByName,
    required this.title,
    required this.description,
    required this.priority,
    required this.status,
    required this.progress,
    required this.expectedDeliverables,
    required this.createdAt,
    required this.startDate,
    required this.dueDate,
    required this.completedAt,
    required this.isOverdue,
    required this.deliverablesCount,
    this.comments = const [],
    this.deliverables = const [],
    this.history = const [],
  });

  factory Task.fromJson(Map<String, dynamic> json) => Task(
        id: asInt(json['id']),
        projectId: asInt(json['project_id']),
        projectName: asString(json['project_name']),
        projectStatus: asString(json['project_status']),
        assigneeId: asIntOrNull(json['assignee_id']),
        assigneeName: asString(json['assignee_name']),
        createdByName: asString(json['created_by_name']),
        title: asString(json['title']),
        description: asString(json['description']),
        priority: asString(json['priority']),
        status: asString(json['status']),
        progress: asInt(json['progress']),
        expectedDeliverables: asString(json['expected_deliverables']),
        createdAt: asDate(json['created_at']),
        startDate: asDate(json['start_date']),
        dueDate: asDate(json['due_date']),
        completedAt: asDate(json['completed_at']),
        isOverdue: asBool(json['is_overdue']),
        deliverablesCount: asInt(json['deliverables_count']),
        comments: (json['comments'] as List? ?? []).map((e) => TaskComment.fromJson(e)).toList(),
        deliverables: (json['deliverables'] as List? ?? []).map((e) => Deliverable.fromJson(e)).toList(),
        history: (json['history'] as List? ?? []).map((e) => Activity.fromJson(e)).toList(),
      );

  bool get isDone => status == 'done';
  bool get isArchived => projectStatus == 'archived';
}

class TaskComment {
  final int id;
  final int authorId;
  final String authorName;
  final String authorRole;
  final String body;
  final DateTime? createdAt;

  const TaskComment({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorRole,
    required this.body,
    required this.createdAt,
  });

  factory TaskComment.fromJson(Map<String, dynamic> json) => TaskComment(
        id: asInt(json['id']),
        authorId: asInt(json['author_id']),
        authorName: asString(json['author_name']),
        authorRole: asString(json['author_role']),
        body: asString(json['body']),
        createdAt: asDate(json['created_at']),
      );
}
