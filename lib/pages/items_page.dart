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

enum _OrganizeAction { sink, cleanup }

class ItemsPage extends ConsumerStatefulWidget {
  const ItemsPage({super.key, required this.kind, this.onJumpToPage});

  final ItemKind kind;

  /// 撤回 / 恢复动到别的页时，请上层切过去。
  final ValueChanged<ItemKind>? onJumpToPage;

  @override
  ConsumerState<ItemsPage> createState() => _ItemsPageState();
}

class _ItemsPageState extends ConsumerState<ItemsPage> {
  final Set<String> _selected = <String>{};
  bool _selectionMode = false;

  final ScrollController _scroll = ScrollController();
  final GlobalKey _revealKey = GlobalKey();
  String? _revealId;

  ItemKind get _kind => widget.kind;
  bool get _isDdl => _kind == ItemKind.ddl;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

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
            _buildHeader(state, items),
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

  Widget _buildHeader(ItemsState state, List<PlanItem> items) {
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

    final int doneCount = items.where((PlanItem item) => item.isDone).length;
    final int sinkCount = _isDdl
        ? items.where((PlanItem item) => item.isDone && !item.sunk).length
        : doneCount;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 6, 2),
      child: Row(
        children: <Widget>[
          Expanded(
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
                  '${items.length} ${_kind == ItemKind.longTerm ? '个' : '件'}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppPalette.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          _headerIcon(
            icon: Icons.undo_rounded,
            tooltip: '撤回',
            onTap: state.canUndo ? _undo : null,
          ),
          _headerIcon(
            icon: Icons.redo_rounded,
            tooltip: '恢复',
            onTap: state.canRedo ? _redo : null,
          ),
          _organizeButton(doneCount: doneCount, sinkCount: sinkCount),
        ],
      ),
    );
  }

  Widget _headerIcon({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onTap,
  }) {
    return IconButton(
      onPressed: onTap,
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
      icon: Icon(
        icon,
        size: 20,
        color: onTap == null ? AppPalette.dragHandle : AppPalette.ink,
      ),
    );
  }

  Widget _organizeButton({required int doneCount, required int sinkCount}) {
    final bool hasDone = doneCount > 0;
    return PopupMenuButton<_OrganizeAction>(
      tooltip: '整理',
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 208, maxWidth: 250),
      onSelected: (_OrganizeAction action) {
        switch (action) {
          case _OrganizeAction.sink:
            _sinkCompleted();
          case _OrganizeAction.cleanup:
            _cleanupCompleted();
        }
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<_OrganizeAction>>[
        PopupMenuItem<_OrganizeAction>(
          value: _OrganizeAction.sink,
          enabled: sinkCount > 0,
          child: _menuRow(
            icon: Icons.vertical_align_bottom,
            label: '已完成沉底',
            count: sinkCount,
            enabled: sinkCount > 0,
          ),
        ),
        PopupMenuItem<_OrganizeAction>(
          value: _OrganizeAction.cleanup,
          enabled: hasDone,
          child: _menuRow(
            icon: Icons.delete_outline,
            label: '已完成清理',
            count: doneCount,
            enabled: hasDone,
          ),
        ),
      ],
      icon: Icon(
        Icons.cleaning_services_outlined,
        size: 19,
        color: hasDone ? AppPalette.ink : AppPalette.dragHandle,
      ),
    );
  }

  Widget _menuRow({
    required IconData icon,
    required String label,
    required int count,
    required bool enabled,
  }) {
    final Color muted =
        enabled ? AppPalette.inkSecondary : AppPalette.dragHandle;
    return Row(
      children: <Widget>[
        Icon(icon, size: 17, color: muted),
        const SizedBox(width: 10),
        Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            color: enabled ? AppPalette.ink : AppPalette.dragHandle,
          ),
        ),
        const Spacer(),
        Text('$count 项', style: TextStyle(fontSize: 11.5, color: muted)),
      ],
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
        controller: _scroll,
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
        itemCount: items.length,
        itemBuilder: (BuildContext context, int index) => Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: _revealWrap(items[index], _buildCard(items[index], index)),
        ),
      );
    }

    return ReorderableListView.builder(
      scrollController: _scroll,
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
          child: _revealWrap(item, _buildCard(item, index)),
        );
      },
    );
  }

  Widget _revealWrap(PlanItem item, Widget child) =>
      item.id == _revealId ? KeyedSubtree(key: _revealKey, child: child) : child;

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

  Future<void> _openNew() async {
    final String? newId = await showItemEditor(context, kind: _kind);
    if (newId == null || !mounted) {
      return;
    }
    _reveal(newId);
  }

  /// 新增后把列表滚到那一条：短 / 长在最上面，DDL 按日期可能落在中间。
  void _reveal(String id) {
    final List<PlanItem> items = ref.read(itemsProvider).of(_kind);
    final int index = items.indexWhere((PlanItem item) => item.id == id);
    if (index < 0) {
      return;
    }
    setState(() => _revealId = id);
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToItem(index, items));
  }

  Future<void> _scrollToItem(int index, List<PlanItem> items) async {
    if (!mounted || !_scroll.hasClients) {
      return;
    }
    const Duration duration = Duration(milliseconds: 260);
    if (index == 0) {
      await _scroll.animateTo(0, duration: duration, curve: Curves.easeOut);
      return;
    }

    // 卡片高度不一，先按估算跳到附近，再让目标自己对齐。
    double offset = 0;
    for (int i = 0; i < index && i < items.length; i++) {
      offset += _estimatedHeight(items[i]);
    }
    final double max = _scroll.position.maxScrollExtent;
    await _scroll.animateTo(
      offset.clamp(0.0, max),
      duration: duration,
      curve: Curves.easeOut,
    );
    await WidgetsBinding.instance.endOfFrame;
    final BuildContext? target = _revealKey.currentContext;
    if (target != null && target.mounted) {
      await Scrollable.ensureVisible(
        target,
        alignment: 0.35,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  double _estimatedHeight(PlanItem item) {
    double height = 22; // 卡片上下内边距
    height += 20; // 标题一行
    if (item.dueDate != null) {
      height += 23;
    }
    if (item.description.isNotEmpty) {
      height += item.description.length > 20 ? 42 : 23;
    }
    return height + 9; // 卡片间距
  }

  void _scrollToEndAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) {
        return;
      }
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _sinkCompleted() async {
    final bool changed =
        await ref.read(itemsProvider.notifier).sinkCompleted(_kind);
    if (!changed || !mounted) {
      return;
    }
    _scrollToEndAfterFrame();
  }

  Future<void> _cleanupCompleted() async {
    final int count =
        ref.read(itemsProvider).of(_kind).where((PlanItem e) => e.isDone).length;
    if (count == 0) {
      return;
    }
    final bool confirmed = await showConfirmDialog(
      context,
      title: '清理 $count 项已完成？',
      message: '可以用撤回恢复。',
      confirmLabel: '清理',
    );
    if (!confirmed) {
      return;
    }
    await ref.read(itemsProvider.notifier).clearCompleted(_kind);
  }

  Future<void> _undo() async {
    final ItemKind? page = await ref.read(itemsProvider.notifier).undo();
    if (!mounted || page == null) {
      return;
    }
    if (page != _kind) {
      widget.onJumpToPage?.call(page);
    }
  }

  Future<void> _redo() async {
    final ItemKind? page = await ref.read(itemsProvider.notifier).redo();
    if (!mounted || page == null) {
      return;
    }
    if (page != _kind) {
      widget.onJumpToPage?.call(page);
    }
  }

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
    if (targets.isEmpty) {
      return;
    }
    final bool confirmed = await showConfirmDialog(
      context,
      title: '删除 ${targets.length} 项？',
      message: '可以用撤回恢复。',
    );
    if (!confirmed) {
      return;
    }
    await ref.read(itemsProvider.notifier).removeAll(targets);
    if (mounted) {
      _exitSelection();
    }
  }
}
