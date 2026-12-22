import 'package:flutter/material.dart';

import '../app/app_theme.dart';
import '../app/common_widgets.dart';
import '../app/packing_checklist.dart';
import '../app/veri_fin_scope.dart';
import '../l10n/app_localizations.dart';

class PackingChecklistPanel extends StatelessWidget {
  const PackingChecklistPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = VeriFinScope.of(context);
    final items = controller.packingItems;
    final completed = items.where(controller.isPackingItemCompleted).length;
    final remaining = controller.packingRequiredRemaining;
    final accent = Theme.of(context).colorScheme.primary;
    return VeriCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.backpack_outlined, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.packingTitle,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const PackingChecklistPage(),
                  ),
                ),
                icon: const Icon(Icons.tune_rounded, size: 17),
                label: Text(l10n.packingManage),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            remaining == 0
                ? l10n.packingAllRequiredDone
                : l10n.packingRemainingRequired(remaining),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: remaining == 0
                  ? accent
                  : Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.58),
            ),
          ),
          const SizedBox(height: 10),
          if (items.isEmpty)
            Text(l10n.packingEmpty)
          else
            for (final item in items)
              _PackingRow(
                item: item,
                completed: controller.isPackingItemCompleted(item),
                onComplete: () => controller.completePackingItem(item.id),
              ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              Icon(Icons.check_circle_outline, size: 15, color: accent),
              const SizedBox(width: 5),
              Text(l10n.packingConfirmed(completed, items.length)),
              const Spacer(),
              TextButton(
                onPressed: completed == 0 ? null : () => _confirmReset(context),
                child: Text(l10n.packingReset),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.packingResetTodayTitle),
        content: Text(l10n.packingResetTodayBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.packingCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.packingResetConfirm),
          ),
        ],
      ),
    );
    if (yes == true && context.mounted) {
      VeriFinScope.of(context).resetPackingDay();
    }
  }
}

class _PackingRow extends StatelessWidget {
  const _PackingRow({
    required this.item,
    required this.completed,
    required this.onComplete,
  });

  final PackingItem item;
  final bool completed;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final muted = Theme.of(
      context,
    ).colorScheme.onSurface.withValues(alpha: 0.52);
    return InkWell(
      onTap: completed ? null : onComplete,
      borderRadius: BorderRadius.circular(veriRadiusSm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: <Widget>[
            Icon(
              completed
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked,
              size: 21,
              color: completed ? Theme.of(context).colorScheme.primary : muted,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                item.name,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  decoration: completed ? TextDecoration.lineThrough : null,
                  color: completed ? muted : null,
                ),
              ),
            ),
            if (!item.required)
              Text(
                l10n.packingOptional,
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: muted),
              ),
          ],
        ),
      ),
    );
  }
}

class PackingChecklistPage extends StatefulWidget {
  const PackingChecklistPage({super.key});

  @override
  State<PackingChecklistPage> createState() => _PackingChecklistPageState();
}

class _PackingChecklistPageState extends State<PackingChecklistPage> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = VeriFinScope.of(context);
    final items = controller.packingItems;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.packingTitle),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.packingResetTimeTooltip,
            icon: const Icon(Icons.schedule_rounded),
            onPressed: () =>
                _chooseResetHour(context, controller.packingResetHour),
          ),
          IconButton(
            tooltip: l10n.packingAddTooltip,
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _editItem(context),
          ),
        ],
      ),
      body: SafeArea(
        child: VeriPage(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
              Text(
                l10n.packingCompletionHint,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              VeriCard(
                padding: EdgeInsets.zero,
                child: items.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(18),
                        child: Text(l10n.packingEmptyManage),
                      )
                    : ReorderableListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: items.length,
                        onReorderItem: (oldIndex, newIndex) {
                          VeriFinScope.of(
                            context,
                          ).reorderPackingItems(oldIndex, newIndex);
                        },
                        itemBuilder: (context, index) {
                          final item = items[index];
                          final done = controller.isPackingItemCompleted(item);
                          return ListTile(
                            key: ValueKey(item.id),
                            leading: Icon(
                              done
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked,
                              color: done
                                  ? Theme.of(context).colorScheme.primary
                                  : null,
                            ),
                            title: Text(item.name),
                            subtitle: Text(
                              item.required
                                  ? l10n.packingRequired
                                  : l10n.packingOptional,
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                IconButton(
                                  tooltip: l10n.packingEditTooltip,
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () =>
                                      _editItem(context, item: item),
                                ),
                                IconButton(
                                  tooltip: l10n.packingDeleteTooltip,
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                  ),
                                  onPressed: () =>
                                      controller.deletePackingItem(item.id),
                                ),
                                ReorderableDragStartListener(
                                  index: index,
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 6),
                                    child: Icon(Icons.drag_handle_rounded),
                                  ),
                                ),
                              ],
                            ),
                            onTap: done
                                ? null
                                : () => controller.completePackingItem(item.id),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () => _confirmReset(context),
                icon: const Icon(Icons.restart_alt_rounded),
                label: Text(l10n.packingResetTodayButton),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.packingResetSchedule(
                  '${controller.packingResetHour.toString().padLeft(2, '0')}:00',
                ),
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _editItem(BuildContext context, {PackingItem? item}) async {
    final l10n = AppLocalizations.of(context);
    final controller = VeriFinScope.of(context);
    final nameController = TextEditingController(text: item?.name ?? '');
    var required = item?.required ?? true;
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(
            item == null ? l10n.packingAddItem : l10n.packingEditItem,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: nameController,
                autofocus: true,
                decoration: InputDecoration(labelText: l10n.packingNameLabel),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: required,
                onChanged: (value) => setState(() => required = value ?? true),
                title: Text(l10n.packingRequiredItem),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.packingCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.packingSave),
            ),
          ],
        ),
      ),
    );
    if (result != true || nameController.text.trim().isEmpty) {
      nameController.dispose();
      return;
    }
    if (item == null) {
      controller.addPackingItem(nameController.text, required: required);
    } else {
      controller.updatePackingItem(
        item.id,
        name: nameController.text,
        required: required,
      );
    }
    nameController.dispose();
  }

  Future<void> _chooseResetHour(BuildContext context, int current) async {
    final l10n = AppLocalizations.of(context);
    final controller = VeriFinScope.of(context);
    final hour = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.packingNewDayQuestion),
        children: <Widget>[
          for (var hour = 0; hour < 24; hour++)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, hour),
              child: Row(
                children: <Widget>[
                  Icon(
                    hour == current
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Text('${hour.toString().padLeft(2, '0')}:00'),
                ],
              ),
            ),
        ],
      ),
    );
    if (hour != null) controller.setPackingResetHour(hour);
  }

  Future<void> _confirmReset(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.packingResetTodayTitle),
        content: Text(l10n.packingResetTodayBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.packingCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.packingResetConfirm),
          ),
        ],
      ),
    );
    if (yes == true && context.mounted) {
      VeriFinScope.of(context).resetPackingDay();
    }
  }
}
