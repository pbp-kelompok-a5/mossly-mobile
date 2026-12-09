import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mossly_mobile/core/api_client.dart';
import 'package:mossly_mobile/core/session.dart';
import 'package:mossly_mobile/features/habits/services/habit_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Endpoint setelah CP1. Bentuk JSON mengikuti mossly/habits/api_views.py.
const _habit =
    '{"id":3,"name":"Bawa tumbler","icon":"cup-soda","tint":"moss-100",'
    '"time_of_day":"pagi","frequency_type":"daily","weekdays":null,'
    '"start_date":"2026-12-01","is_scheduled_today":true,"is_done_today":true,'
    '"current_streak":7,"longest_streak":7,"next_milestone":14}';

const _goal =
    '{"id":5,"title":"Naik KRL 20 kali","category":"transportasi",'
    '"target_value":20.0,"unit":"kali","start_date":"2026-12-01",'
    '"deadline":"2026-12-31","status":"active","progress":12.0,"percent":60,'
    '"days_left":23,"is_near_deadline":false,"completed_at":null,'
    '"checklist":[{"id":1,"label":"Isi saldo","is_done":true,'
    '"done_at":"2026-12-02T08:00:00+07:00"}]';

void main() {
  late Session session;
  late http.Request sent;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    session = Session();
    await session.signIn('test-token');
  });

  /// Menjawab setiap request dengan [body]/[status] dan menyimpan request-nya.
  HabitService reply(String body, [int status = 200]) {
    final client = MockClient((request) async {
      sent = request;
      return http.Response(body, status);
    });
    addTearDown(client.close);
    return HabitService(ApiClient(session, httpClient: client));
  }

  test('createHabit mengirim field yang diminta server', () async {
    final habit = await reply(_habit, 201).createHabit(
      name: 'Bawa tumbler',
      icon: 'cup-soda',
      timeOfDay: 'pagi',
      weekdays: [0, 1, 2, 3, 4, 5, 6],
    );

    expect(sent.method, 'POST');
    expect(sent.url.path, endsWith('/api/v1/habits/'));
    expect(jsonDecode(sent.body), {
      'name': 'Bawa tumbler',
      'icon': 'cup-soda',
      'time_of_day': 'pagi',
      'weekdays': [0, 1, 2, 3, 4, 5, 6],
    });
    expect(habit.id, 3);
  });

  test('fetchHabit membaca month_stats, rate boleh null', () async {
    final habit = await reply(
      '${_habit.substring(0, _habit.length - 1)},'
      '"month_stats":{"month":"2026-12","done":0,"scheduled":0,'
      '"rate":null,"longest":0}}',
    ).fetchHabit(3);

    expect(sent.url.path, endsWith('/api/v1/habits/3/'));
    expect(habit.monthStats?.month, '2026-12');
    expect(habit.monthStats?.rate, isNull);
  });

  test('updateHabit memakai PATCH dan deleteHabit memakai DELETE', () async {
    await reply(_habit).updateHabit(3, {'name': 'Tumbler'});
    expect(sent.method, 'PATCH');
    expect(jsonDecode(sent.body), {'name': 'Tumbler'});

    await reply('', 204).deleteHabit(3);
    expect(sent.method, 'DELETE');
    expect(sent.url.path, endsWith('/api/v1/habits/3/'));
  });

  test('checkIn membaca habit dan milestone baru', () async {
    final result = await reply(
      '{"habit":$_habit,"milestones":[{"days":3},{"days":7}]}',
    ).checkIn(3);

    expect(sent.url.path, endsWith('/api/v1/habits/3/check-in/'));
    expect(result.habit.isDoneToday, isTrue);
    expect(result.milestones, [3, 7]);
  });

  test('checkIn yang ditolak server menampilkan pesan detail', () {
    expect(
      reply(
        '{"detail":"Habit ini tidak dijadwalkan pada hari tersebut."}',
        400,
      ).checkIn(3),
      throwsA(
        isA<HabitServiceException>().having(
          (e) => e.message,
          'message',
          'Habit ini tidak dijadwalkan pada hari tersebut.',
        ),
      ),
    );
  });

  test('undoCheckIn membaca habit tanpa milestones', () async {
    final habit = await reply('{"habit":$_habit}').undoCheckIn(3);

    expect(sent.url.path, endsWith('/api/v1/habits/3/undo/'));
    expect(habit.id, 3);
  });

  test('createGoal mengirim tanggal ISO dan checklist', () async {
    await reply('$_goal}', 201).createGoal(
      title: 'Naik KRL 20 kali',
      category: 'transportasi',
      targetValue: 20,
      unit: 'kali',
      deadline: DateTime(2026, 12, 31),
      checklist: ['Isi saldo'],
    );

    expect(sent.url.path, endsWith('/api/v1/goals/'));
    expect(jsonDecode(sent.body), {
      'title': 'Naik KRL 20 kali',
      'category': 'transportasi',
      'target_value': 20,
      'unit': 'kali',
      'deadline': '2026-12-31',
      'checklist': ['Isi saldo'],
    });
  });

  test('validasi gagal digabung menjadi satu pesan', () {
    expect(
      reply(
        '{"title":["Nama goal wajib diisi."],'
        '"deadline":["Deadline tidak boleh di masa lalu."]}',
        400,
      ).createGoal(
        title: '',
        category: 'transportasi',
        targetValue: 1,
        unit: 'kali',
        deadline: DateTime(2020),
      ),
      throwsA(
        isA<HabitServiceException>().having(
          (e) => e.message,
          'message',
          'Nama goal wajib diisi.\nDeadline tidak boleh di masa lalu.',
        ),
      ),
    );
  });

  test('fetchGoal membaca progress_logs dan done_at checklist', () async {
    final goal = await reply(
      '$_goal,"progress_logs":[{"id":9,"amount":2.5,"note":"",'
      '"logged_at":"2026-12-03T07:00:00+07:00"}]}',
    ).fetchGoal(5);

    expect(sent.url.path, endsWith('/api/v1/goals/5/'));
    expect(goal.progressLogs.single.amount, 2.5);
    expect(goal.checklist.single.doneAt, DateTime.utc(2026, 12, 2, 1));
  });

  test('logProgress mengirim jumlah dan membaca goal_completed', () async {
    final result = await reply(
      '{"goal":$_goal,"progress_logs":[]},"goal_completed":true}',
      201,
    ).logProgress(5, amount: 8, note: 'Pulang kerja');

    expect(sent.url.path, endsWith('/api/v1/goals/5/progress/'));
    expect(jsonDecode(sent.body), {'amount': 8, 'note': 'Pulang kerja'});
    expect(result.goal.id, 5);
    expect(result.goalCompleted, isTrue);
  });

  test('toggleChecklistItem membaca item yang dibalas', () async {
    final item = await reply(
      '{"id":1,"label":"Isi saldo","is_done":false,"done_at":null}',
    ).toggleChecklistItem(5, 1);

    expect(sent.url.path, endsWith('/api/v1/goals/5/checklist/1/toggle/'));
    expect(item.isDone, isFalse);
    expect(item.doneAt, isNull);
  });
}
