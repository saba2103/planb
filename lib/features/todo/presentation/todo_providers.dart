import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:planb/core/analytics/analytics_provider.dart';
import 'package:planb/core/analytics/planb_analytics.dart';
import 'package:planb/core/time/date_math.dart';
import 'package:planb/core/time/todo_rules.dart';
import 'package:planb/features/auth/presentation/auth_providers.dart';
import 'package:planb/features/home/presentation/home_providers.dart';
import 'package:planb/features/todo/data/todo_model.dart';
import 'package:planb/features/todo/data/todo_repository.dart';
import 'package:planb/features/todo/domain/todo_list_snapshot.dart';
import 'package:planb/features/todo/domain/todo_when_slot.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'todo_providers.g.dart';

/// Reactive stream of all active (non-deleted) todos from local PowerSync
/// SQLite.
@riverpod
Stream<List<TodoModel>> todoStream(Ref ref) {
  return ref.watch(todoRepositoryProvider).watchTodos();
}

/// Complete reactive [TodoListSnapshot] derived from local todos and the
/// current calendar day from [homeClockProvider] (so overdue counts and
/// indicators automatically roll over at midnight).
@riverpod
AsyncValue<TodoListSnapshot> todoListSnapshot(Ref ref) {
  final today = ref.watch(homeClockProvider.select((s) => s.date));
  final todosAsync = ref.watch(todoStreamProvider);
  return todosAsync.whenData(
    (todos) => TodoListSnapshot.build(todos: todos, today: today),
  );
}

/// Coordinates local-first Todo mutations, privacy-safe analytics, and mobile
/// haptic feedback.
@Riverpod(keepAlive: true)
class TodoActionsController extends _$TodoActionsController {
  @override
  void build() {}

  String _resolveUserId() {
    final authUser = ref.read(authUserStreamProvider).asData?.value;
    if (authUser != null && authUser.id.isNotEmpty) return authUser.id;
    final profile = ref.read(currentProfileProvider).asData?.value;
    if (profile != null && profile.userId.isNotEmpty) return profile.userId;
    throw StateError('Sign in to add or edit todos.');
  }

  /// Creates a new todo for [date] and records privacy-safe analytics.
  Future<TodoModel?> addTodo({
    required String title,
    required DateTime date,
    TodoWhenSlot? whenSlot,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return null;

    final userId = _resolveUserId();
    final repo = ref.read(todoRepositoryProvider);
    final today = ref.read(homeClockProvider).date;
    final analytics = ref.read(planBAnalyticsProvider);
    final normalizedDate = dateOnly(date);

    final created = await repo.createTodo(
      userId: userId,
      title: trimmed,
      date: normalizedDate,
      whenSlot: whenSlot,
    );

    analytics.trackTodoCreated(
      dateBucket: todoDateBucket(normalizedDate, today),
    );
    return created;
  }

  /// Toggles [todo]'s done state (`done_at` set/cleared). Fires a light haptic
  /// on iOS/Android when ticking a todo off.
  Future<void> toggleTodo(TodoModel todo) async {
    final nextDone = !todo.isDone;
    final today = ref.read(homeClockProvider).date;
    final wasOverdue = isTodoOverdue(todo, today);
    final repo = ref.read(todoRepositoryProvider);
    final analytics = ref.read(planBAnalyticsProvider);

    if (nextDone && _isMobilePlatform) {
      unawaited(HapticFeedback.lightImpact());
    }

    await repo.toggleTodoDone(todo.id, isDone: nextDone);
    analytics.trackTodoToggled(isDone: nextDone, wasOverdue: wasOverdue);
  }

  /// Updates [todo]'s title and when slot inline. Unchanged fields are not
  /// written.
  Future<void> editTodo(
    TodoModel todo, {
    required String title,
    required TodoWhenSlot? whenSlot,
  }) async {
    final trimmed = title.trim();
    final titleChanged = trimmed.isNotEmpty && trimmed != todo.title.trim();
    final whenChanged = whenSlot != todo.whenSlot;
    if (!titleChanged && !whenChanged) return;

    final repo = ref.read(todoRepositoryProvider);
    final analytics = ref.read(planBAnalyticsProvider);
    if (titleChanged) await repo.updateTodoTitle(todo.id, trimmed);
    if (whenChanged) await repo.updateTodoWhenSlot(todo.id, whenSlot);
    analytics.trackTodoEdited();
  }

  /// Soft-deletes [todo] (supports Undo via [restoreTodo]).
  Future<void> deleteTodo(TodoModel todo) async {
    final today = ref.read(homeClockProvider).date;
    final wasOverdue = isTodoOverdue(todo, today);
    final repo = ref.read(todoRepositoryProvider);
    final analytics = ref.read(planBAnalyticsProvider);

    await repo.softDeleteTodo(todo.id);
    analytics.trackTodoDeleted(wasDone: todo.isDone, wasOverdue: wasOverdue);
  }

  /// Restores a previously soft-deleted todo (Undo snackbar).
  Future<void> restoreTodo(String id) async {
    await ref.read(todoRepositoryProvider).restoreTodo(id);
  }

  /// Moves [todo] to [targetDate] when dragged onto another date group.
  Future<void> moveTodoToDate(TodoModel todo, DateTime targetDate) async {
    final normalizedTarget = dateOnly(targetDate);
    if (isSameCalendarDate(todo.date, normalizedTarget)) return;

    final today = ref.read(homeClockProvider).date;
    final repo = ref.read(todoRepositoryProvider);
    final analytics = ref.read(planBAnalyticsProvider);

    await repo.moveTodoToDate(todo.id, normalizedTarget);

    if (_isMobilePlatform) {
      unawaited(HapticFeedback.selectionClick());
    }

    analytics.trackTodoMoved(
      targetDateBucket: todoDateBucket(normalizedTarget, today),
    );
  }

  bool get _isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);
}
