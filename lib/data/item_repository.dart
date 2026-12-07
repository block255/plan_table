import '../models/plan_item.dart';
import 'item_store.dart';

/// 只管读写，排序与序号逻辑在 [ItemsController] 里。
class ItemRepository {
  ItemRepository(this._store);

  final ItemStore _store;

  Future<List<PlanItem>> loadAll() => _store.loadAll();

  Future<void> put(PlanItem item) => _store.put(item);

  Future<void> putAll(List<PlanItem> items) => _store.putAll(items);

  Future<void> delete(String id) => _store.delete(id);

  Future<void> deleteAll(List<String> ids) => _store.deleteAll(ids);

  Future<void> replaceAll(List<PlanItem> items) => _store.replaceAll(items);
}
