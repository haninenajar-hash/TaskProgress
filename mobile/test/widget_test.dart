import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskprogress/models/task.dart';
import 'package:taskprogress/models/user.dart';
import 'package:taskprogress/screens/login_screen.dart';
import 'package:taskprogress/theme/app_theme.dart';
import 'package:taskprogress/utils/formatters.dart';
import 'package:taskprogress/utils/labels.dart';
import 'package:taskprogress/widgets/rows.dart';

void main() {
  group('Conversions JSON', () {
    test('AppUser lit la réponse de /auth/me', () {
      final user = AppUser.fromJson({
        'id': 3,
        'first_name': 'Yassine',
        'last_name': 'Trabelsi',
        'email': 'yassine.trabelsi@taskprogress.test',
        'job_title': 'Développeur mobile',
        'department': 'Informatique',
        'role': 'employee',
        'role_label': 'Employé',
        'status': 'active',
        'created_at': '2026-08-20 10:00:00',
      });
      expect(user.fullName, 'Yassine Trabelsi');
      expect(user.initials, 'YT');
      expect(user.isManager, isFalse);
      expect(user.createdAt, DateTime(2026, 8, 20, 10));
    });

    test('Task accepte les nombres envoyés comme texte et les booléens SQL', () {
      final task = Task.fromJson({
        'id': '7',
        'project_id': 2,
        'title': 'Module de géolocalisation',
        'status': 'in_progress',
        'priority': 'critical',
        'progress': '30',
        'due_date': '2026-11-27',
        'is_overdue': 1,
      });
      expect(task.id, 7);
      expect(task.progress, 30);
      expect(task.isOverdue, isTrue);
      expect(task.assigneeId, isNull);
      expect(task.comments, isEmpty);
    });
  });

  group('Mise en forme', () {
    test('dates et tailles', () {
      expect(formatDate(DateTime(2026, 11, 3)), '03/11/2026');
      expect(toApiDate(DateTime(2026, 1, 9)), '2026-01-09');
      expect(formatFileSize(512), '512 o');
      expect(formatFileSize(2048), '2 Ko');
      expect(formatFileSize(3 * 1024 * 1024), '3.0 Mo');
    });

    test('libellé d\'échéance', () {
      final today = DateTime.now();
      expect(dueLabel(today), "Aujourd'hui");
      expect(dueLabel(today.add(const Duration(days: 1))), 'Demain');
      expect(dueLabel(today.subtract(const Duration(days: 3))), 'En retard de 3 j');
    });

    test('statuts métier', () {
      expect(taskStatusLabel('pending_review'), 'En validation');
      expect(taskStatusLabel('to_fix'), 'À corriger');
      expect(taskStatuses.length, 5);
    });
  });

  testWidgets('Écran de connexion : validation des champs obligatoires', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: const LoginScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Connexion'), findsOneWidget);
    expect(find.text('Se souvenir de mon e-mail'), findsOneWidget);

    await tester.tap(find.text('Se connecter'));
    await tester.pump();
    expect(find.text("L'adresse e-mail est obligatoire."), findsOneWidget);
    expect(find.text('Le mot de passe est obligatoire.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'pas-un-email');
    await tester.tap(find.text('Se connecter'));
    await tester.pump();
    expect(find.text('Adresse e-mail invalide.'), findsOneWidget);
  });

  testWidgets('Ligne de tâche : statut, priorité, avancement et retard', (tester) async {
    final task = Task.fromJson({
      'id': 5,
      'project_id': 1,
      'project_name': 'Refonte du portail client',
      'title': 'Correction des formulaires',
      'status': 'to_fix',
      'priority': 'high',
      'progress': 70,
      'due_date': toApiDate(DateTime.now().subtract(const Duration(days: 2))),
      'is_overdue': 1,
    });
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: TaskRow(task: task, onTap: () {})),
    ));
    expect(find.text('Correction des formulaires'), findsOneWidget);
    expect(find.text('À corriger'), findsOneWidget);
    expect(find.text('Haute'), findsOneWidget);
    expect(find.text('70 %'), findsOneWidget);
    expect(find.text('En retard de 2 j'), findsOneWidget);
  });
}
