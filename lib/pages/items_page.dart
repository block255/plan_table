import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/plan_item.dart';
import '../state/items_controller.dart';
import '../theme/palette.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/empty_state.dart';
import '../widgets/item_card.dart';
import '../widgets/item_editor_sheet.dart';
import '../widgets/selection_bar.dart';

class ItemsPage extends ConsumerStatefulWidget {
  const ItemsPage({super.key, required this.kind});

  final ItemKind kind;

  @override
  ConsumerState<ItemsPage> createState() => _ItemsPageState();
}

class _ItemsPageState extends ConsumerState<ItemsPage> {
  final Set<String> _selected = <String>{};
  bool _selectionMode = false;

  ItemKind get _kind => widget.kind;
  bool get _isDdl => _kind == ItemKind.ddl;

  @override
  Widget build(BuildContext context) {
    final ItemsState state = ref.watch(itemsProvider);
    final List<PlanItem> items = state.of(_kind);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: _selectionMode
          ? null
          : FloatingActionButton(
              onPressed: _openNew,
              child: const Icon(Icons.add, size: 24),
            ),
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _buildHeader(items.length),
            Expanded(
              child: state.loading
                  ? const Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      ),
                    )
                  : items.isEmpty
                      ? _buildEmpty()
                      : _buildList(items),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _selectionMode
          ? SelectionBar(
              count: _selected.length,
              onDelete: _deleteSelected,
            )
          : null,
    );
  }

  Widget _buildHeader(int count) {
    if (_selectionMode) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 10, 2),
        child: Row(
          children: <Widget>[
            IconButton(
              onPressed: _exitSelection,
              icon: const Icon(Icons.close, size: 22),
              color: AppPalette.ink,
            ),
            Text(
              '已选 ${_selected.length} 项',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
            const Spacer(),
            TextButton(
              onPressed: _selectAll,
              child: const Text(
                '全选',
                style: TextStyle(color: AppPalette.accent),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 16, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: <Widget>[
          Text(
            itemKindLabel(_kind),
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w600,
              letterSpacing: .3,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$count ${_kind == ItemKind.longTerm ? '个' : '件'}',
            style: const TextStyle(fontSize: 12, color: AppPalette.inkSecondary),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    final String title;
    final IconData icon;
    switch (_kind) {
      case ItemKind.shortTerm:
        title = '还没有短期事项';
        icon = Icons.checklist_rtl;
      case ItemKind.ddl:
        title = '还没有 DDL';
        icon = Icons.event_note_outlined;
      case ItemKind.longTerm:
        title = '还没有长期计划';
        icon = Icons.eco_outlined;
    }
    return EmptyState(
      icon: icon,
      title: title,
      subtitle: '点右下角的 + 记一件',
    );
  }

  Widget _buildList(List<PlanItem> items) {
    if (_isDdl) {
      return ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
        itemCount: items.length,
        itemBuilder: (BuildContext context, int index) => Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: _buildCard(items[index], index),
        ),
      );
    }

    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
      buildDefaultDragHandles: false,
      itemCount: items.length,
      onReorderItem: (int oldIndex, int newIndex) =>
          ref.read(itemsProvider.notifier).reorder(_kind, oldIndex, newIndex),
      proxyDecorator: (Widget child, int index, Animation<double> animation) =>
          Material(
        color: Colors.transparent,
        elevation: 8,
        borderRadius: BorderRadius.circular(14),
        child: child,
      ),
      itemBuilder: (BuildContext context, int index) {
        final PlanItem item = items[index];
        return Padding(
          key: ValueKey<String>(item.id),
          padding: const EdgeInsets.only(bottom: 9),
          child: _buildCard(item, index),
        );
      },
    );
  }

  Widget _buildCard(PlanItem item, int index) {
    final DdlStatus? status = _isDdl ? ddlStatusOf(item, DateTime.now()) : null;
    return ItemCard(
      item: item,
      number: _isDdl ? null : index + 1,
      status: status,
      selected: _selected.contains(item.id),
      selectionMode: _selectionMode,
      onTap: () {
        if (_selectionMode) {
          _toggleSelection(item.id);
        } else {
          showItemEditor(context, item: item, kind: _kind);
        }
      },
      onToggleDone: () => ref.read(itemsProvider.notifier).toggleDone(item),
      onLongPress: () {
        if (_selectionMode) {
          _toggleSelection(item.id);
        } else {
          _enterSelection(item.id);
        }
      },
      trailing: (!_isDdl && !_selectionMode)
          ? ReorderableDragStartListener(
              index: index,
              child: const Padding(
                padding: EdgeInsets.only(left: 4, top: 2, bottom: 2),
                child: Icon(
                  Icons.drag_indicator,
                  size: 18,
                  color: AppPalette.dragHandle,
                ),
              ),
            )
          : null,
    );
  }

  void _openNew() => showItemEditor(context, kind: _kind);

  void _enterSelection(String id) {
    setState(() {
      _selectionMode = true;
      _selected.add(id);
    });
  }

  void _exitSelection() {
    setState(() {
      _selectionMode = false;
      _selected.clear();
    });
  }

  void _toggleSelection(String id) {
    setState(() {
      if (!_selected.remove(id)) {
        _selected.add(id);
      }
      if (_selected.isEmpty) {
        _selectionMode = false;
      }
    });
  }

  void _selectAll() {
    final List<PlanItem> items = ref.read(itemsProvider).of(_kind);
    setState(() {
      _selected
        ..clear()
        ..addAll(items.map((PlanItem item) => item.id));
    });
  }

  Future<void> _deleteSelected() async {
    final List<PlanItem> targets = ref
        .read(itemsProvider)
        .items
        .where((PlanItem item) => _selected.contains(item.id))
        .toList();
    if (targets.isEmpty) return;
    final bool confirmed = await showConfirmDialog(
      context,
      title: '删除 ${targets.length} 项？',
      message: '删除后无法恢复。',
    );
    if (!confirmed) return;
    await ref.read(itemsProvider.notifier).removeAll(targets);
    if (mounted) {
      _exitSelection();
    }
  }
}
