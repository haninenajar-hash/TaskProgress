import '../utils/formatters.dart';

class Deliverable {
  final int id;
  final int taskId;
  final String taskTitle;
  final String taskStatus;
  final String projectName;
  final String originalName;
  final String mimeType;
  final int sizeBytes;
  final int version;
  final String status;
  final String note;
  final DateTime? submittedAt;
  final String uploadedByName;
  final List<DeliverableReview> reviews;

  const Deliverable({
    required this.id,
    required this.taskId,
    required this.taskTitle,
    required this.taskStatus,
    required this.projectName,
    required this.originalName,
    required this.mimeType,
    required this.sizeBytes,
    required this.version,
    required this.status,
    required this.note,
    required this.submittedAt,
    required this.uploadedByName,
    this.reviews = const [],
  });

  factory Deliverable.fromJson(Map<String, dynamic> json) => Deliverable(
        id: asInt(json['id']),
        taskId: asInt(json['task_id']),
        taskTitle: asString(json['task_title']),
        taskStatus: asString(json['task_status']),
        projectName: asString(json['project_name']),
        originalName: asString(json['original_name']),
        mimeType: asString(json['mime_type']),
        sizeBytes: asInt(json['size_bytes']),
        version: asInt(json['version']),
        status: asString(json['status']),
        note: asString(json['note']),
        submittedAt: asDate(json['submitted_at']),
        uploadedByName: asString(json['uploaded_by_name']),
        reviews: (json['reviews'] as List? ?? []).map((e) => DeliverableReview.fromJson(e)).toList(),
      );

  String get extension {
    final dot = originalName.lastIndexOf('.');
    return dot == -1 ? '' : originalName.substring(dot + 1).toUpperCase();
  }

  bool get isPending => status == 'submitted';
}

class DeliverableReview {
  final int id;
  final String decision;
  final String comment;
  final DateTime? reviewedAt;
  final String reviewerName;

  const DeliverableReview({
    required this.id,
    required this.decision,
    required this.comment,
    required this.reviewedAt,
    required this.reviewerName,
  });

  factory DeliverableReview.fromJson(Map<String, dynamic> json) => DeliverableReview(
        id: asInt(json['id']),
        decision: asString(json['decision']),
        comment: asString(json['comment']),
        reviewedAt: asDate(json['reviewed_at']),
        reviewerName: asString(json['reviewer_name']),
      );
}
