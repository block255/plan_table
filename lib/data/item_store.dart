import 'package:sembast/sembast.dart';

import '../models/plan_item.dart';
import 'db_factory.dart';

/// 存储接口：生产用 sembast，测试用内存实现。
abstract class ItemStore {
  Future<List<PlanItem>> loadAll();
  Future<void> put(PlanItem item);
  Future<void> putAll(List<PlanItem> items);
  Future<void> delete(String id);
  Future<void> deleteAll(List<String> ids);

  /// 整表替换：撤回 / 恢复用，一次事务里清空重写。
  Future<void> replaceAll(List<PlanItem> items);
}

class SembastItemStore implements ItemStore {
  static const String _dbName = 'plan_table.db';
  static final StoreRef<String, Map<String, Object?>> _store =
      stringMapStoreFactory.store('items');

  Database? _db;

  Future<Database> _open() async {
    final Database? cached = _db;
    if (cached != null) return cached;
    final Database db = await openAppDatabase(_dbName);
    _db = db;
    return db;
  }

  @override
  Future<List<PlanItem>> loadAll() async {
    final Database db = await _open();
    final List<RecordSnapshot<String, Map<String, Object?>>> records =
        await _store.find(db);
    return records
        .map((RecordSnapshot<String, Map<String, Object?>> record) =>
            PlanItem.fromMap(record.value))
        .toList();
  }

  @override
  Future<void> put(PlanItem item) async {
    final Database db = await _open();
    await _store.record(item.id).put(db, item.toMap());
  }

  @override
  Future<void> putAll(List<PlanItem> items) async {
    if (items.isEmpty) return;
    final Database db = await _open();
    await db.transaction((Transaction txn) async {
      for (final PlanItem item in items) {
        await _store.record(item.id).put(txn, item.toMap());
      }
    });
  }

  @override
  Future<void> delete(String id) async {
    final Database db = await _open();
    await _store.record(id).delete(db);
  }

  @override
  Future<void> deleteAll(List<String> ids) async {
    if (ids.isEmpty) return;
    final Database db = await _open();
    await db.transaction((Transaction txn) async {
      for (final String id in ids) {
        await _store.record(id).delete(txn);
      }
    });
  }

  @override
  Future<void> replaceAll(List<PlanItem> items) async {
    final Database db = await _open();
    await db.transaction((Transaction txn) async {
      await _store.delete(txn);
      for (final PlanItem item in items) {
        await _store.record(item.id).put(txn, item.toMap());
      }
    });
  }
}

/// 测试用：不落盘的实现。
class MemoryItemStore implements ItemStore {
  final Map<String, PlanItem> _items = <String, PlanItem>{};

  @override
  Future<List<PlanItem>> loadAll() async => _items.values.toList();

  @override
  Future<void> put(PlanItem item) async {
    _items[item.id] = item;
  }

  @override
  Future<void> putAll(List<PlanItem> items) async {
    for (final PlanItem item in items) {
      _items[item.id] = item;
    }
  }

  @override
  Future<void> delete(String id) async {
    _items.remove(id);
  }

  @override
  Future<void> deleteAll(List<String> ids) async {
    for (final String id in ids) {
      _items.remove(id);
    }
  }

  @override
  Future<void> replaceAll(List<PlanItem> items) async {
    _items.clear();
    for (final PlanItem item in items) {
      _items[item.id] = item;
    }
  }
}
