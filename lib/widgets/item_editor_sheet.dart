import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/plan_item.dart';
import '../state/items_controller.dart';
import '../theme/palette.dart';
import '../utils/date_text.dart';
import 'auto_scrollbar.dart';

/// 打开编辑弹层。新增时返回新条目 id（供列表滚过去），编辑时返回 null。
Future<String?> showItemEditor(
  BuildContext context, {
  PlanItem? item,
  required ItemKind kind,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    barrierColor: const Color(0x66000000),
    builder: (BuildContext context) => ItemEditorSheet(item: item, kind: kind),
  );
}

class ItemEditorSheet extends ConsumerStatefulWidget {
  const ItemEditorSheet({super.key, this.item, required this.kind});

  final PlanItem? item;
  final ItemKind kind;

  @override
  ConsumerState<ItemEditorSheet> createState() => _ItemEditorSheetState();
}

class _ItemEditorSheetState extends ConsumerState<ItemEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  final ScrollController _sheetScroll = ScrollController();
  final ScrollController _descriptionScroll = ScrollController();
  late ItemKind _kind;
  int? _color;
  DateTime? _dueDate;
  int? _dueMinute;
  bool _sunk = false;
  String? _error;
  bool _saving = false;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    final PlanItem? item = widget.item;
    _kind = item?.kind ?? widget.kind;
    _titleController = TextEditingController(text: item?.title ?? '');
    _descriptionController =
        TextEditingController(text: item?.description ?? '');
    _color = item?.color;
    _sunk = item?.sunk ?? false;
    final String? due = item?.dueDate;
    _dueDate = due == null
        ? (_kind == ItemKind.ddl ? DateTime.now() : null)
        : DateTime.parse(due);
    _dueMinute = item?.dueMinute;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _sheetScroll.dispose();
    _descriptionScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(top: 10, bottom: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFE6DED4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Flexible(
              child: AutoScrollbar(
                controller: _sheetScroll,
                child: SingleChildScrollView(
                  controller: _sheetScroll,
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      _label('项目名'),
                      TextField(
                        controller: _titleController,
                        autofocus: !_isEditing,
                        textInputAction: TextInputAction.next,
                        style: const TextStyle(fontSize: 15),
                        decoration: const InputDecoration(),
                      ),
                      const SizedBox(height: 14),
                      _label('详细描述（可选）'),
                      AutoScrollbar(
                        controller: _descriptionScroll,
                        thickness: 3,
                        child: TextField(
                          controller: _descriptionController,
                          scrollController: _descriptionScroll,
                          minLines: 2,
                          maxLines: 5,
                          style: const TextStyle(fontSize: 14, height: 1.5),
                          decoration: const InputDecoration(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _label('颜色'),
                      _buildColorRow(),
                      if (_kind == ItemKind.ddl) ...<Widget>[
                        const SizedBox(height: 16),
                        _label('日期'),
                        _buildDateTile(),
                        const SizedBox(height: 10),
                        _buildTimeRow(),
                      ],
                      if (_isEditing &&
                          widget.item!.kind != ItemKind.ddl &&
                          _kind != ItemKind.ddl) ...<Widget>[
                        const SizedBox(height: 4),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: _startConvert,
                            style: TextButton.styleFrom(
                              foregroundColor: AppPalette.accent,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                            ),
                            icon: const Icon(Icons.event_outlined, size: 18),
                            label: const Text('转为 DDL'),
                          ),
                        ),
                      ],
                      if (_isEditing &&
                          widget.item!.sunk &&
                          widget.item!.kind == ItemKind.ddl &&
                          _kind == ItemKind.ddl) ...<Widget>[
                        const SizedBox(height: 4),
                        if (_sunk) ...<Widget>[
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: () => setState(() => _sunk = false),
                              style: TextButton.styleFrom(
                                foregroundColor: AppPalette.accent,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                              ),
                              icon: const Icon(
                                Icons.vertical_align_bottom,
                                size: 18,
                              ),
                              label: const Text('取消沉底'),
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.only(left: 4, bottom: 2),
                            child: Text(
                              '这一条已完成，被「已完成沉底」放到了列表末尾',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppPalette.inkSecondary,
                              ),
                            ),
                          ),
                        ] else
                          const Padding(
                            padding: EdgeInsets.only(left: 4, top: 2),
                            child: Text(
                              '保存后取消沉底',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppPalette.inkSecondary,
                              ),
                            ),
                          ),
                      ],
                      if (_error != null) ...<Widget>[
                        const SizedBox(height: 6),
                        Text(
                          _error!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppPalette.red,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppPalette.line)),
              ),
              child: Row(
                children: <Widget>[
                  if (_isEditing)
                    TextButton(
                      onPressed: _saving ? null : _delete,
                      style: TextButton.styleFrom(
                        foregroundColor: AppPalette.red,
                        padding: EdgeInsets.zero,
                      ),
                      child: const Text('删除'),
                    ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(
                      '取消',
                      style: TextStyle(color: AppPalette.inkSecondary),
                    ),
                  ),
                  const SizedBox(width: 6),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppPalette.accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 12,
                      ),
                      textStyle: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    child: Text(_primaryLabel),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String get _primaryLabel =>
      _isEditing && widget.item!.kind != ItemKind.ddl && _kind == ItemKind.ddl
          ? '转到 DDL'
          : '保存';

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppPalette.inkSecondary,
          ),
        ),
      );

  Widget _buildColorRow() {
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: <Widget>[
        _ColorDot(
          color: null,
          selected: _color == null,
          onTap: () => setState(() => _color = null),
        ),
        for (int i = 0; i < AppPalette.itemColors.length; i++)
          _ColorDot(
            color: AppPalette.itemColors[i],
            selected: _color == i,
            onTap: () => setState(() => _color = i),
          ),
      ],
    );
  }

  Widget _buildDateTile() {
    final DateTime? date = _dueDate;
    return InkWell(
      onTap: _pickDate,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: AppPalette.field,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: <Widget>[
            const Icon(
              Icons.calendar_today_outlined,
              size: 17,
              color: AppPalette.inkSecondary,
            ),
            const SizedBox(width: 10),
            Text(
              date == null ? '选择日期' : formatDateTitle(date),
              style: TextStyle(
                fontSize: 14,
                color: date == null ? AppPalette.inkSecondary : AppPalette.ink,
              ),
            ),
            const Spacer(),
            const Icon(Icons.chevron_right, size: 18, color: AppPalette.inkSecondary),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeRow() {
    final bool enabled = _dueMinute != null;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 4, 8, 4),
      decoration: BoxDecoration(
        color: AppPalette.field,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.schedule, size: 17, color: AppPalette.inkSecondary),
          const SizedBox(width: 10),
          const Text('时刻（可选）', style: TextStyle(fontSize: 14)),
          const Spacer(),
          if (enabled)
            TextButton(
              onPressed: _pickTime,
              child: Text(
                formatMinuteOfDay(_dueMinute!),
                style: const TextStyle(fontSize: 14, color: AppPalette.accent),
              ),
            ),
          Switch(
            value: enabled,
            onChanged: (bool value) {
              setState(() {
                _dueMinute = value ? 9 * 60 : null;
              });
              if (value) _pickTime();
            },
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      locale: const Locale('zh', 'CN'),
      initialDate: _dueDate ?? now,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: '选择日期',
      cancelText: '取消',
      confirmText: '确定',
    );
    if (picked != null && mounted) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _pickTime() async {
    final int? current = _dueMinute;
    final TimeOfDay initial = current == null
        ? const TimeOfDay(hour: 9, minute: 0)
        : TimeOfDay(hour: current ~/ 60, minute: current % 60);
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: initial,
      helpText: '选择时刻',
      cancelText: '取消',
      confirmText: '确定',
    );
    if (picked != null && mounted) {
      setState(() => _dueMinute = picked.hour * 60 + picked.minute);
    }
  }

  void _startConvert() {
    setState(() {
      _kind = ItemKind.ddl;
      _dueDate ??= DateTime.now();
    });
  }

  Future<void> _save() async {
    final String title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _error = '给这件事起个名字');
      return;
    }
    if (_kind == ItemKind.ddl && _dueDate == null) {
      setState(() => _error = 'DDL 需要一个日期');
      return;
    }

    setState(() {
      _error = null;
      _saving = true;
    });

    final ItemsController controller = ref.read(itemsProvider.notifier);
    final PlanItem? item = widget.item;
    String? createdId;
    try {
      if (item == null) {
        createdId = await controller.add(
          kind: _kind,
          title: title,
          description: _descriptionController.text,
          color: _color,
          dueDate: _kind == ItemKind.ddl ? _dueDate : null,
          dueMinute: _kind == ItemKind.ddl ? _dueMinute : null,
        );
      } else if (item.kind != _kind && _kind == ItemKind.ddl) {
        await controller.convertToDdl(
          item,
          dueDate: _dueDate!,
          dueMinute: _dueMinute,
          title: title,
          description: _descriptionController.text,
          color: _color,
        );
      } else {
        await controller.update(
          item.copyWith(
            title: title,
            description: _descriptionController.text,
            color: _color,
            clearColor: _color == null,
            dueDate: _kind == ItemKind.ddl && _dueDate != null
                ? formatDateKey(_dueDate!)
                : null,
            dueMinute: _kind == ItemKind.ddl ? _dueMinute : null,
            clearDueMinute: _kind == ItemKind.ddl && _dueMinute == null,
            sunk: _kind == ItemKind.ddl ? _sunk : false,
          ),
        );
      }
      if (mounted) {
        Navigator.of(context).pop(createdId);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Future<void> _delete() async {
    final PlanItem? item = widget.item;
    if (item == null) {
      return;
    }
    await ref.read(itemsProvider.notifier).remove(item);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color? color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: color ?? Colors.white,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected
                ? AppPalette.ink
                : (color == null
                    ? AppPalette.checkBorder
                    : const Color(0x14000000)),
            width: selected ? 2 : 1,
          ),
        ),
        child: color == null
            ? const Icon(Icons.block, size: 17, color: AppPalette.inkSecondary)
            : null,
      ),
    );
  }
}
