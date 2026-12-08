import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import '../../../core/api_client.dart';
import '../models/goal.dart';
import '../models/habit.dart';

/// Pesan gagal modul habit
class HabitServiceException implements Exception {
  const HabitServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Pemanggilan endpoint modul Sustainable Habit & Goal Tracker
/// Memakai ApiClient bersama
class HabitService {
  HabitService(this._api);

  /// Mengambil ApiClient dari Provider
  factory HabitService.of(BuildContext context) =>
      HabitService(context.read<ApiClient>());

  final ApiClient _api;
  static const _timeout = Duration(seconds: 20);

  /// GET /api/v1/habits/ (ringkasan hari ini + daftar habit)
  Future<HabitOverview> fetchHabits() async {
    final data = await _send(_api.get('/habits/'));
    if (data is! Map<String, dynamic>) {
      throw const HabitServiceException('Respons daftar habit tidak valid.');
    }
    try {
      return HabitOverview.fromJson(data);
    } on FormatException {
      throw const HabitServiceException('Respons daftar habit tidak valid.');
    }
  }

  /// GET /api/v1/goals/ (daftar goal beserta progres dan checklist)
  Future<List<Goal>> fetchGoals() async {
    final data = await _send(_api.get('/goals/'));
    if (data is! List) {
      throw const HabitServiceException('Respons daftar goal tidak valid.');
    }
    try {
      return data.whereType<Map<String, dynamic>>().map(Goal.fromJson).toList();
    } on FormatException {
      throw const HabitServiceException('Respons daftar goal tidak valid.');
    }
  }

  /// POST /api/v1/habits/ (201, satu habit). [weekdays] berisi angka hari
  /// (Senin = 0); ketujuh hari berarti setiap hari.
  Future<Habit> createHabit({
    required String name,
    required String icon,
    required String timeOfDay,
    required List<int> weekdays,
  }) async {
    final data = await _send(
      _api.post(
        '/habits/',
        body: {
          'name': name,
          'icon': icon,
          'time_of_day': timeOfDay,
          'weekdays': weekdays,
        },
      ),
    );
    return _parse(data, Habit.fromJson, 'habit');
  }

  /// GET `/api/v1/habits/<id>/` (habit + month_stats)
  Future<Habit> fetchHabit(int id) async =>
      _parse(await _send(_api.get('/habits/$id/')), Habit.fromJson, 'habit');

  /// PATCH `/api/v1/habits/<id>/`; [changes] memakai kunci yang sama dengan
  /// createHabit: name, icon, time_of_day, weekdays.
  Future<Habit> updateHabit(int id, Map<String, dynamic> changes) async =>
      _parse(
        await _send(_api.patch('/habits/$id/', body: changes)),
        Habit.fromJson,
        'habit',
      );

  /// DELETE `/api/v1/habits/<id>/` (204)
  Future<void> deleteHabit(int id) => _send(_api.delete('/habits/$id/'));

  /// POST `/api/v1/habits/<id>/check-in/`; [milestones] berisi jumlah hari
  /// milestone yang baru tercapai, urut naik, bisa kosong.
  Future<({Habit habit, List<int> milestones})> checkIn(int id) async {
    final data = await _send(_api.post('/habits/$id/check-in/'));
    final habit = _parse(
      data is Map ? data['habit'] : null,
      Habit.fromJson,
      'check-in',
    );
    final milestones = data is Map && data['milestones'] is List
        ? [
            for (final m in data['milestones'] as List)
              if (m is Map && m['days'] is int) m['days'] as int,
          ]
        : <int>[];
    return (habit: habit, milestones: milestones);
  }

  /// POST `/api/v1/habits/<id>/undo/` (selalu 200)
  Future<Habit> undoCheckIn(int id) async {
    final data = await _send(_api.post('/habits/$id/undo/'));
    return _parse(data is Map ? data['habit'] : null, Habit.fromJson, 'undo');
  }

  /// POST /api/v1/goals/ (201, satu goal). [startDate] opsional (server
  /// mengisi hari ini).
  Future<Goal> createGoal({
    required String title,
    required String category,
    required num targetValue,
    required String unit,
    required DateTime deadline,
    DateTime? startDate,
    List<String> checklist = const [],
  }) async {
    final data = await _send(
      _api.post(
        '/goals/',
        body: {
          'title': title,
          'category': category,
          'target_value': targetValue,
          'unit': unit,
          'deadline': _date(deadline),
          if (startDate != null) 'start_date': _date(startDate),
          'checklist': checklist,
        },
      ),
    );
    return _parse(data, Goal.fromJson, 'goal');
  }

  /// GET `/api/v1/goals/<id>/` (goal + progress_logs)
  Future<Goal> fetchGoal(int id) async =>
      _parse(await _send(_api.get('/goals/$id/')), Goal.fromJson, 'goal');

  /// POST `/api/v1/goals/<id>/progress/` (201)
  Future<({Goal goal, bool goalCompleted})> logProgress(
    int id, {
    required num amount,
    String note = '',
  }) async {
    final data = await _send(
      _api.post('/goals/$id/progress/', body: {'amount': amount, 'note': note}),
    );
    final goal = _parse(
      data is Map ? data['goal'] : null,
      Goal.fromJson,
      'progres',
    );
    return (
      goal: goal,
      goalCompleted: data is Map && data['goal_completed'] == true,
    );
  }

  /// POST `/api/v1/goals/<id>/checklist/<item_id>/toggle/` (item itu)
  Future<GoalChecklistItem> toggleChecklistItem(int goalId, int itemId) async =>
      _parse(
        await _send(_api.post('/goals/$goalId/checklist/$itemId/toggle/')),
        GoalChecklistItem.fromJson,
        'checklist',
      );

  /// JSON satu objek → model; bentuk yang salah menjadi pesan, bukan crash.
  T _parse<T>(
    Object? data,
    T Function(Map<String, dynamic>) fromJson,
    String what,
  ) {
    if (data is Map<String, dynamic>) {
      try {
        return fromJson(data);
      } on FormatException {
        // jatuh ke pesan di bawah
      }
    }
    throw HabitServiceException('Respons $what tidak valid.');
  }

  /// Tanggal ISO tanpa jam, misalnya "2026-12-31"
  static String _date(DateTime d) => d.toIso8601String().substring(0, 10);

  /// Mengubah timeout, error jaringan, dan error HTTP menjadi pesan yang jelas
  Future<dynamic> _send(Future<dynamic> request) async {
    try {
      return await request.timeout(_timeout);
    } on TimeoutException {
      throw const HabitServiceException(
        'Server belum merespons. Silakan coba lagi.',
      );
    } on http.ClientException {
      throw const HabitServiceException(
        'Tidak dapat terhubung ke server. Periksa koneksi lalu coba lagi.',
      );
    } on ApiException catch (error) {
      throw HabitServiceException(_messageFor(error));
    }
  }

  String _messageFor(ApiException error) {
    if (error.statusCode == 401) {
      return 'Sesi kamu sudah berakhir. Silakan masuk kembali.';
    }
    if (error.statusCode == 404) {
      // Di detail berarti datanya sudah tidak ada; di daftar, layanan belum ada.
      return 'Data tidak ditemukan. Muat ulang lalu coba lagi.';
    }
    if (error.statusCode >= 500) {
      return 'Server sedang bermasalah. Silakan coba lagi nanti.';
    }
    // Validasi gagal: {"nama_field": ["pesan"]} digabung jadi satu pesan.
    final body = error.body;
    if (body is Map) {
      final lines = [
        for (final value in body.values)
          if (value is String)
            value
          else if (value is List)
            ...value.whereType<String>(),
      ];
      if (lines.isNotEmpty) {
        return lines.join('\n');
      }
    }
    return error.message;
  }
}
