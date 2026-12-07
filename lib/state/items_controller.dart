import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../data/item_repository.dart';
import '../data/item_store.dart';
import '../models/plan_item.dart';
import '../utils/date_text.dart';

final Provider<ItemRepository> itemRepositoryProvider =
    Provider<ItemRepository>((Ref ref) => ItemRepository(SembastItemStore()));

/// 一次操作的前后两份整表快照。撤回 / 恢复都靠它：
/// 位置重排、序号归一这类连带写入自然一起还原。
class UndoEntry {
  const UndoEntry({required this.before, required this.after, this.page});

  final List<PlanItem> before;
  final List<PlanItem> after;

  /// 这次操作主要影响哪一页；撤回后据此跳页。
  final ItemKind? page;
}

class ItemsState {
  const ItemsState({
    required this.loading,
    required this.items,
    this.canUndo = false,
    this.canRedo = false,
  });

  final bool loading;
  final List<PlanItem> items;
  final bool canUndo;
  final bool canRedo;

  List<PlanItem> of(ItemKind kind) => sortedByKind(kind, items);
}

final NotifierProvider<ItemsController, ItemsState> itemsProvider =
    NotifierProvider<ItemsController, ItemsState>(ItemsController.new);

class ItemsController extends Notifier<ItemsState> {
  static const Uuid _uuid = Uuid();
  static const int _maxUndo = 30;

  final List<UndoEntry> _undo = <UndoEntry>[];
  final List<UndoEntry> _redo = <UndoEntry>[];

  bool _disposed = false;
  bool _restoring = false;

  ItemRepository get _repo => ref.read(itemRepositoryProvider);

  @override
  ItemsState build() {
    ref.onDispose(() => _disposed = true);
    Future<void>.microtask(_reload);
    return const ItemsState(loading: true, items: <PlanItem>[]);
  }

  Future<void> _reload() async {
    final List<PlanItem> items = await _repo.loadAll();
    if (_disposed) return;
    state = _stateOf(items);
  }

  ItemsState _stateOf(List<PlanItem> items, {bool loading = false}) =>
      ItemsState(
        loading: loading,
        items: items,
        canUndo: _undo.isNotEmpty,
        canRedo: _redo.isNotEmpty,
      );

  PlanItem? _find(String id) {
    for (final PlanItem item in state.items) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// 跑一次改动：只有真的改了东西才进撤回栈；撤销栈上限 30 步。
  Future<void> _mutate({
    ItemKind? page,
    required Future<bool> Function() body,
  }) async {
    final List<PlanItem> before = List<PlanItem>.of(state.items);
    final bool changed = await body();
    if (!changed || _disposed) return;
    _undo.add(UndoEntry(
      before: before,
      after: List<PlanItem>.of(state.items),
      page: page,
    ));
    if (_undo.length > _maxUndo) {
      _undo.removeAt(0);
    }
    _redo.clear();
    state = _stateOf(state.items);
  }

  /// 新增：短 / 长落在第 1 位（其余序号顺延），DDL 仍按日期落位。
  /// 返回新条目 id，供列表滚到它。
  Future<String> add({
    required ItemKind kind,
    required String title,
    String description = '',
    int? color,
    DateTime? dueDate,
    int? dueMinute,
  }) async {
    final PlanItem item = PlanItem(
      id: _uuid.v4(),
      kind: kind,
      title: title.trim(),
      description: description.trim(),
      color: color,
      createdAt: DateTime.now(),
      position: 0,
      dueDate: dueDate == null ? null : formatDateKey(dueDate),
      dueMinute: dueMinute,
    );
    await _mutate(page: kind, body: () async {
      if (kind == ItemKind.ddl) {
        await _repo.put(item);
      } else {
        final List<PlanItem> rest = sortedByKind(kind, state.items);
        await _repo.putAll(withNormalizedPositions(<PlanItem>[item, ...rest]));
      }
      await _reload();
      return true;
    });
    return item.id;
  }

  Future<void> update(PlanItem updated) async {
    final PlanItem? previous = _find(updated.id);
    if (previous != null && previous == updated) return;
    await _mutate(page: previous?.kind ?? updated.kind, body: () async {
      await _repo.put(updated);
      if (previous != null && previous.kind != updated.kind) {
        await _normalize(previous.kind);
      }
      await _reload();
      return true;
    });
  }

  Future<void> toggleDone(PlanItem item) async {
    // 取消完成时顺手清掉沉底标记：没完成的事情不该还压在列表底下。
    final PlanItem updated = item.isDone
        ? item.copyWith(clearCompleted: true, sunk: false)
        : item.copyWith(completedAt: DateTime.now());
    await _mutate(page: item.kind, body: () async {
      await _repo.put(updated);
      await _reload();
      return true;
    });
  }

  Future<void> remove(PlanItem item) async {
    await _mutate(page: item.kind, body: () async {
      await _repo.delete(item.id);
      await _normalize(item.kind);
      await _reload();
      return true;
    });
  }

  Future<void> removeAll(List<PlanItem> items) async {
    if (items.isEmpty) return;
    final Set<ItemKind> kinds =
        items.map((PlanItem item) => item.kind).toSet();
    await _mutate(page: items.first.kind, body: () async {
      await _repo.deleteAll(
        items.map((PlanItem item) => item.id).toList(),
      );
      for (final ItemKind kind in kinds) {
        await _normalize(kind);
      }
      await _reload();
      return true;
    });
  }

  Future<void> reorder(ItemKind kind, int oldIndex, int newIndex) async {
    if (kind == ItemKind.ddl) return;
    final List<PlanItem> list = sortedByKind(kind, state.items).toList();
    if (oldIndex < 0 || oldIndex >= list.length) return;
    final int target = newIndex.clamp(0, list.length - 1);
    if (oldIndex == target) return;
    final PlanItem moved = list.removeAt(oldIndex);
    list.insert(target, moved);
    await _mutate(page: kind, body: () async {
      await _repo.putAll(withNormalizedPositions(list));
      await _reload();
      return true;
    });
  }

  Future<void> convertToDdl(
    PlanItem item, {
    required DateTime dueDate,
    int? dueMinute,
    String? title,
    String? description,
    int? color,
  }) async {
    final PlanItem updated = item.copyWith(
      kind: ItemKind.ddl,
      dueDate: formatDateKey(dueDate),
      dueMinute: dueMinute,
      clearDueMinute: dueMinute == null,
      title: title,
      description: description,
      color: color,
      clearColor: color == null,
    );
    await _mutate(page: item.kind, body: () async {
      await _repo.put(updated);
      await _normalize(item.kind);
      await _reload();
      return true;
    });
  }

  /// 已完成沉底。短 / 长：把已完成的挪到末尾；DDL：给已完成的打沉底标记，
  /// 列表上不出现任何标记。返回是否真的改动了顺序。
  Future<bool> sinkCompleted(ItemKind kind) async {
    if (kind == ItemKind.ddl) {
      final List<PlanItem> targets = state.items
          .where((PlanItem item) =>
              item.kind == ItemKind.ddl && item.isDone && !item.sunk)
          .toList();
      if (targets.isEmpty) return false;
      await _mutate(page: kind, body: () async {
        await _repo.putAll(
          targets.map((PlanItem item) => item.copyWith(sunk: true)).toList(),
        );
        await _reload();
        return true;
      });
      return true;
    }

    final List<PlanItem> list = sortedByKind(kind, state.items);
    final List<PlanItem> ordered = <PlanItem>[
      ...list.where((PlanItem item) => !item.isDone),
      ...list.where((PlanItem item) => item.isDone),
    ];
    if (_sameOrder(list, ordered)) return false;
    await _mutate(page: kind, body: () async {
      await _repo.putAll(withNormalizedPositions(ordered));
      await _reload();
      return true;
    });
    return true;
  }

  /// 清理本页全部已完成项，返回删掉的条数。
  Future<int> clearCompleted(ItemKind kind) async {
    final List<PlanItem> targets = state.items
        .where((PlanItem item) => item.kind == kind && item.isDone)
        .toList();
    if (targets.isEmpty) return 0;
    await _mutate(page: kind, body: () async {
      await _repo.deleteAll(
        targets.map((PlanItem item) => item.id).toList(),
      );
      await _normalize(kind);
      await _reload();
      return true;
    });
    return targets.length;
  }

  /// 撤回一步，返回被撤回的操作发生在哪一页（null = 没得撤）。
  Future<ItemKind?> undo() async {
    if (_undo.isEmpty || _restoring) return null;
    final UndoEntry entry = _undo.removeLast();
    _redo.add(entry);
    await _restore(entry.before);
    return entry.page;
  }

  /// 恢复（逆撤回）一步。
  Future<ItemKind?> redo() async {
    if (_redo.isEmpty || _restoring) return null;
    final UndoEntry entry = _redo.removeLast();
    _undo.add(entry);
    await _restore(entry.after);
    return entry.page;
  }

  Future<void> _restore(List<PlanItem> items) async {
    _restoring = true;
    try {
      await _repo.replaceAll(items);
      await _reload();
    } finally {
      _restoring = false;
    }
  }

  Future<void> _normalize(ItemKind kind) async {
    if (kind == ItemKind.ddl) return;
    final List<PlanItem> items = await _repo.loadAll();
    final List<PlanItem> list = sortedByKind(kind, items);
    if (list.isEmpty) return;
    await _repo.putAll(withNormalizedPositions(list));
  }

  static bool _sameOrder(List<PlanItem> a, List<PlanItem> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id) return false;
    }
    return true;
  }
}
