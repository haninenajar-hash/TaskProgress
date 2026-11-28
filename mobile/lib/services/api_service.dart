import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../models/activity.dart';
import '../models/deliverable.dart';
import '../models/project.dart';
import '../models/task.dart';
import '../models/user.dart';
import 'session_service.dart';

/// Erreur renvoyée par l'API (ou problème réseau) avec un message lisible.
class ApiException implements Exception {
  final String message;
  final int statusCode;
  final Map<String, String> fieldErrors;

  ApiException(this.message, {this.statusCode = 0, this.fieldErrors = const {}});

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// Accès à l'API REST TaskProgress (HTTP + JSON, jeton Bearer).
class ApiService {
  static const _timeout = Duration(seconds: 20);

  /// Appelé quand la session n'est plus valide (retour à l'écran de connexion).
  static void Function()? onUnauthorized;

  static Uri _uri(String path, [Map<String, String?>? query]) {
    final params = <String, String>{};
    query?.forEach((key, value) {
      if (value != null && value.isNotEmpty) params[key] = value;
    });
    return Uri.parse('${SessionService.apiUrl}$path').replace(queryParameters: params.isEmpty ? null : params);
  }

  static Map<String, String> _headers({bool json = true}) => {
        'Accept': 'application/json',
        if (json) 'Content-Type': 'application/json',
        if (SessionService.token != null) 'Authorization': 'Bearer ${SessionService.token}',
      };

  static Future<Map<String, dynamic>> _send(Future<http.Response> Function() request) async {
    http.Response response;
    try {
      response = await request().timeout(_timeout);
    } on SocketException {
      throw ApiException('Impossible de joindre le serveur. Vérifiez votre connexion et l\'adresse du serveur.');
    } on TimeoutException {
      throw ApiException('Le serveur ne répond pas. Réessayez dans un instant.');
    } on http.ClientException {
      throw ApiException('Connexion au serveur interrompue.');
    }
    return _decode(response.statusCode, response.body);
  }

  static Map<String, dynamic> _decode(int status, String body) {
    Map<String, dynamic> data = {};
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) data = decoded;
    } catch (_) {
      if (status >= 200 && status < 300) {
        throw ApiException('Réponse du serveur illisible.', statusCode: status);
      }
    }
    if (status >= 200 && status < 300) return data;

    final message = data['error']?.toString() ?? 'Erreur du serveur ($status).';
    final errors = <String, String>{};
    if (data['errors'] is Map) {
      (data['errors'] as Map).forEach((key, value) => errors[key.toString()] = value.toString());
    }
    if (status == 401 && SessionService.token != null) {
      onUnauthorized?.call();
    }
    throw ApiException(message, statusCode: status, fieldErrors: errors);
  }

  static Future<Map<String, dynamic>> get(String path, [Map<String, String?>? query]) =>
      _send(() => http.get(_uri(path, query), headers: _headers()));

  static Future<Map<String, dynamic>> post(String path, [Map<String, dynamic>? body]) =>
      _send(() => http.post(_uri(path), headers: _headers(), body: jsonEncode(body ?? {})));

  static Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body) =>
      _send(() => http.put(_uri(path), headers: _headers(), body: jsonEncode(body)));

  static Future<Map<String, dynamic>> delete(String path) =>
      _send(() => http.delete(_uri(path), headers: _headers()));

  // ------------------------------------------------------------ Authentification

  static Future<bool> health(String baseUrl) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/health')).timeout(const Duration(seconds: 8));
      return response.statusCode == 200 && response.body.contains('"ok"');
    } catch (_) {
      return false;
    }
  }

  static Future<AppUser> login(String email, String password) async {
    final data = await post('/auth/login', {'email': email, 'password': password});
    final user = AppUser.fromJson(data['user']);
    await SessionService.save(data['token'], user);
    return user;
  }

  static Future<AppUser> me() async => AppUser.fromJson((await get('/auth/me'))['user']);

  static Future<void> logout() async {
    try {
      await post('/auth/logout');
    } on ApiException {
      // La session locale est supprimée même si le serveur est injoignable.
    }
    await SessionService.clear();
  }

  static Future<void> changePassword(String current, String newPassword) =>
      put('/auth/password', {'current_password': current, 'new_password': newPassword});

  // ------------------------------------------------------------ Tableau de bord

  static Future<Map<String, dynamic>> dashboard() async => (await get('/dashboard'))['dashboard'];

  static Future<List<Activity>> activity({int limit = 50}) async {
    final data = await get('/activity', {'limit': '$limit'});
    return (data['activity'] as List).map((e) => Activity.fromJson(e)).toList();
  }

  // ------------------------------------------------------------ Projets

  static Future<List<Project>> projects({String status = 'current'}) async {
    final data = await get('/projects', {'status': status});
    return (data['projects'] as List).map((e) => Project.fromJson(e)).toList();
  }

  static Future<Project> project(int id) async => Project.fromJson((await get('/projects/$id'))['project']);

  static Future<Project> createProject(Map<String, dynamic> body) async =>
      Project.fromJson((await post('/projects', body))['project']);

  static Future<Project> updateProject(int id, Map<String, dynamic> body) async =>
      Project.fromJson((await put('/projects/$id', body))['project']);

  static Future<void> archiveProject(int id) => post('/projects/$id/archive');

  static Future<void> deleteProject(int id) => delete('/projects/$id');

  static Future<void> addMember(int projectId, int userId) => post('/projects/$projectId/members', {'user_id': userId});

  static Future<void> removeMember(int projectId, int userId) => delete('/projects/$projectId/members/$userId');

  // ------------------------------------------------------------ Tâches

  static Future<List<Task>> tasks({int? projectId, String? status, bool overdue = false, String? search}) async {
    final data = await get('/tasks', {
      'project_id': projectId?.toString(),
      'status': status,
      'overdue': overdue ? '1' : null,
      'q': search,
    });
    return (data['tasks'] as List).map((e) => Task.fromJson(e)).toList();
  }

  static Future<Task> task(int id) async => Task.fromJson((await get('/tasks/$id'))['task']);

  static Future<Task> createTask(Map<String, dynamic> body) async => Task.fromJson((await post('/tasks', body))['task']);

  static Future<Task> updateTask(int id, Map<String, dynamic> body) async =>
      Task.fromJson((await put('/tasks/$id', body))['task']);

  static Future<Task> updateProgress(int id, {String? status, int? progress, String? comment}) async {
    final body = <String, dynamic>{
      'status': ?status,
      'progress': ?progress,
      if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim(),
    };
    return Task.fromJson((await put('/tasks/$id/progress', body))['task']);
  }

  static Future<void> deleteTask(int id) => delete('/tasks/$id');

  static Future<void> addComment(int taskId, String body) => post('/tasks/$taskId/comments', {'body': body});

  // ------------------------------------------------------------ Livrables

  /// Envoi du fichier en multipart/form-data (champ « file »).
  static Future<Deliverable> uploadDeliverable(int taskId, List<int> bytes, String fileName, String note) async {
    final request = http.MultipartRequest('POST', _uri('/tasks/$taskId/deliverables'))
      ..headers.addAll(_headers(json: false))
      ..fields['note'] = note
      ..files.add(http.MultipartFile.fromBytes('file', bytes, filename: fileName));
    final data = await _send(() async => http.Response.fromStream(await request.send()));
    return Deliverable.fromJson(data['deliverable']);
  }

  static Future<List<Deliverable>> deliverables({String status = 'submitted'}) async {
    final data = await get('/deliverables', {'status': status});
    return (data['deliverables'] as List).map((e) => Deliverable.fromJson(e)).toList();
  }

  static Future<Deliverable> deliverable(int id) async =>
      Deliverable.fromJson((await get('/deliverables/$id'))['deliverable']);

  static Future<Deliverable> reviewDeliverable(int id, String decision, String comment) async =>
      Deliverable.fromJson((await post('/deliverables/$id/review', {'decision': decision, 'comment': comment}))['deliverable']);

  /// Télécharge le fichier dans le dossier temporaire et retourne son chemin local.
  static Future<String> downloadDeliverable(Deliverable deliverable) async {
    http.Response response;
    try {
      response = await http
          .get(_uri('/deliverables/${deliverable.id}/download'), headers: _headers(json: false))
          .timeout(const Duration(seconds: 60));
    } on SocketException {
      throw ApiException('Impossible de joindre le serveur pour télécharger le fichier.');
    } on TimeoutException {
      throw ApiException('Le téléchargement a expiré. Réessayez.');
    }
    if (response.statusCode != 200) {
      _decode(response.statusCode, response.body);
    }
    final dir = await getTemporaryDirectory();
    final safeName = deliverable.originalName.replaceAll(RegExp(r'[^\w.\-]'), '_');
    final file = File('${dir.path}/livrable_${deliverable.id}_$safeName');
    await file.writeAsBytes(response.bodyBytes);
    return file.path;
  }

  // ------------------------------------------------------------ Notifications

  static Future<(List<AppNotification>, int)> notifications() async {
    final data = await get('/notifications');
    final list = (data['notifications'] as List).map((e) => AppNotification.fromJson(e)).toList();
    return (list, data['unread'] as int);
  }

  static Future<int> unreadCount() async => (await get('/notifications/unread-count'))['unread'] as int;

  static Future<void> markRead(int id) => post('/notifications/$id/read');

  static Future<void> markAllRead() => post('/notifications/read-all');

  // ------------------------------------------------------------ Comptes et rôles

  static Future<List<AppUser>> users({String? role, String? status, String? search}) async {
    final data = await get('/users', {'role': role, 'status': status, 'q': search});
    return (data['users'] as List).map((e) => AppUser.fromJson(e)).toList();
  }

  static Future<Map<String, dynamic>> user(int id) async => (await get('/users/$id'))['user'];

  static Future<AppUser> createUser(Map<String, dynamic> body) async =>
      AppUser.fromJson((await post('/users', body))['user']);

  static Future<AppUser> updateUser(int id, Map<String, dynamic> body) async =>
      AppUser.fromJson((await put('/users/$id', body))['user']);

  static Future<List<Role>> roles() async {
    final data = await get('/roles');
    return (data['roles'] as List).map((e) => Role.fromJson(e)).toList();
  }
}
