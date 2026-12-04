import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../data/item_repository.dart';
import '../data/item_store.dart';
import '../models/plan_item.dart';
import '../utils/date_text.dart';

final Provider<ItemRepository> itemRepositoryProvider =
    Provider<ItemRepository>((Ref ref) => ItemRepository(SembastItemStore()));

class ItemsState {
  const ItemsState({required this.loading, required this.items});

  final bool loading;
  final List<PlanItem> items;

  List<PlanItem> of(ItemKind kind) => sortedByKind(kind, items);
}

final NotifierProvider<ItemsController, ItemsState> itemsProvider =
    NotifierProvider<ItemsController, ItemsState>(ItemsController.new);

class ItemsController extends Notifier<ItemsState> {
  static const Uuid _uuid = Uuid();

  bool _disposed = false;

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
    state = ItemsState(loading: false, items: items);
  }

  PlanItem? _find(String id) {
    for (final PlanItem item in state.items) {
      if (item.id == id) return item;
    }
    return null;
  }

  int _nextPosition(ItemKind kind) {
    final List<PlanItem> list = sortedByKind(kind, state.items);
    if (list.isEmpty) return 0;
    return list.last.position + 1;
  }

  Future<void> add({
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
      position: kind == ItemKind.ddl ? 0 : _nextPosition(kind),
      dueDate: dueDate == null ? null : formatDateKey(dueDate),
      dueMinute: dueMinute,
    );
    await _repo.put(item);
    await _reload();
  }

  Future<void> update(PlanItem updated) async {
    final PlanItem? previous = _find(updated.id);
    await _repo.put(updated);
    if (previous != null && previous.kind != updated.kind) {
      await _normalize(previous.kind);
    }
    await _reload();
  }

  Future<void> toggleDone(PlanItem item) async {
    final PlanItem updated = item.isDone
        ? item.copyWith(clearCompleted: true)
        : item.copyWith(completedAt: DateTime.now());
    await _repo.put(updated);
    await _reload();
  }

  Future<void> remove(PlanItem item) async {
    await _repo.delete(item.id);
    await _normalize(item.kind);
    await _reload();
  }

  Future<void> removeAll(List<PlanItem> items) async {
    if (items.isEmpty) return;
    await _repo.deleteAll(
      items.map((PlanItem item) => item.id).toList(),
    );
    final Set<ItemKind> kinds =
        items.map((PlanItem item) => item.kind).toSet();
    for (final ItemKind kind in kinds) {
      await _normalize(kind);
    }
    await _reload();
  }

  Future<void> reorder(ItemKind kind, int oldIndex, int newIndex) async {
    if (kind == ItemKind.ddl) return;
    final List<PlanItem> list = sortedByKind(kind, state.items).toList();
    if (oldIndex < 0 || oldIndex >= list.length) return;
    final int target = newIndex.clamp(0, list.length - 1);
    final PlanItem moved = list.removeAt(oldIndex);
    list.insert(target, moved);
    await _repo.putAll(withNormalizedPositions(list));
    await _reload();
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
    await _repo.put(updated);
    await _normalize(item.kind);
    await _reload();
  }

  Future<void> _normalize(ItemKind kind) async {
    if (kind == ItemKind.ddl) return;
    final List<PlanItem> items = await _repo.loadAll();
    final List<PlanItem> list = sortedByKind(kind, items);
    if (list.isEmpty) return;
    await _repo.putAll(withNormalizedPositions(list));
  }
}
