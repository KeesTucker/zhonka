import 'package:flutter/material.dart';
import 'package:kees_ds/kees_ds.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../app/controllers/home_controller.dart';
import '../../app/controllers/task_list_controller.dart';
import '../../app/formatting.dart';
import '../../app/scope.dart';
import '../../domain/models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'account_screen.dart';
import 'list_editor.dart';
import 'task_detail_screen.dart';
import 'task_list_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final _controller = HomeController(AppScope.of(context));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openTaskList(TaskListSource source) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => TaskListScreen(source: source)));

  void _openAccount() => Navigator.push(context, MaterialPageRoute(builder: (_) => const AccountScreen()));

  void _openNewTask(String listId) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => TaskDetailScreen.creating(listId: listId)));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final state = _controller.state;
      final hero = HeroTheme.of(context);
      return Scaffold(
        appBar: AppBar(
          title: const Text('Zhonka'),
          actions: [
            HIconButton(label: 'Account and sync', icon: PhosphorIconsRegular.gear, onPressed: _openAccount),
            Gap.s2,
          ],
        ),
        floatingActionButton: state.defaultListId == null
            ? null
            : HButton(
                size: HButtonSize.lg,
                icon: PhosphorIconsRegular.plus,
                onPressed: opensRouteOrDialog(() => _openNewTask(state.defaultListId!)),
                child: const Text('New task'),
              ),
        body: RefreshIndicator(
          onRefresh: _controller.syncNow,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(HeroSpacing.s4, 0, HeroSpacing.s4, HeroSpacing.s24),
            children: [
              _SmartListGrid(
                counts: state.smartListCounts,
                onOpen: (smartList) => _openTaskList(SmartListSource(smartList)),
              ),
              Gap.s3,
              _SyncStatusLine(state: state, onTap: _openAccount),
              SectionLabel(
                'My lists',
                actions: [
                  HButton(
                    variant: HButtonVariant.ghost,
                    size: HButtonSize.sm,
                    icon: PhosphorIconsRegular.plus,
                    onPressed: opensRouteOrDialog(() => showListEditor(context)),
                    child: const Text('Add list'),
                  ),
                ],
              ),
              if (state.lists.isEmpty)
                const HEmptyState(
                  icon: PhosphorIconsRegular.listChecks,
                  title: 'No lists yet',
                  message: 'Add a list to start keeping tasks.',
                )
              else
                HListGroup(
                  children: [
                    for (final summary in state.lists)
                      HListRow(
                        title: summary.list.name,
                        leading: ListBadge(colour: summary.list.colour),
                        trailing: Text('${summary.openTaskCount}', style: HeroType.textBase.tabular.c(hero.textMuted)),
                        onTap: () => _openTaskList(UserListSource(summary.list.id)),
                      ),
                  ],
                ),
            ],
          ),
        ),
      );
    },
  );
}

/// The list's colour as a round badge with a list icon, as Reminders draws it.
class ListBadge extends StatelessWidget {
  const ListBadge({super.key, required this.colour, this.icon = PhosphorIconsFill.listBullets});
  final ListColour colour;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    return Container(
      width: HeroSpacing.s8,
      height: HeroSpacing.s8,
      decoration: BoxDecoration(shape: BoxShape.circle, color: colour.crayon.of(hero).c500),
      child: Icon(icon, size: HeroIconSize.md, color: onCrayonFill),
    );
  }
}

class _SmartListGrid extends StatelessWidget {
  const _SmartListGrid({required this.counts, required this.onOpen});
  final Map<SmartList, int> counts;
  final ValueChanged<SmartList> onOpen;

  static const _columns = 2;

  @override
  Widget build(BuildContext context) {
    const smartLists = SmartList.values;
    final rows = <Widget>[];
    for (var start = 0; start < smartLists.length; start += _columns) {
      final rowLists = smartLists.skip(start).take(_columns).toList();
      rows.add(
        Padding(
          padding: const EdgeInsets.only(top: HeroSpacing.s3),
          child: Row(
            children: [
              for (var index = 0; index < _columns; index++) ...[
                if (index > 0) Gap.s3,
                Expanded(
                  child: index < rowLists.length
                      ? _SmartListTile(
                          smartList: rowLists[index],
                          count: counts[rowLists[index]],
                          onTap: () => onOpen(rowLists[index]),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }
}

class _SmartListTile extends StatelessWidget {
  const _SmartListTile({required this.smartList, required this.count, required this.onTap});
  final SmartList smartList;
  final int? count;
  final VoidCallback onTap;

  /// Smart lists are categories, so each takes a crayon.
  (IconData, HCrayon) get _look => switch (smartList) {
    SmartList.today => (PhosphorIconsFill.calendarDot, HCrayon.blue),
    SmartList.scheduled => (PhosphorIconsFill.calendarBlank, HCrayon.coral),
    SmartList.all => (PhosphorIconsFill.tray, HCrayon.teal),
    SmartList.flagged => (PhosphorIconsFill.flag, HCrayon.orange),
    SmartList.completed => (PhosphorIconsFill.checkCircle, HCrayon.green),
  };

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final (icon, crayon) = _look;
    return HCard(
      onTap: onTap,
      semanticLabel: count == null ? smartListTitle(smartList) : '${smartListTitle(smartList)}, $count',
      padding: const EdgeInsets.all(HeroSpacing.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: HeroSpacing.s8,
                height: HeroSpacing.s8,
                decoration: BoxDecoration(shape: BoxShape.circle, color: crayon.of(hero).c500),
                child: Icon(icon, size: HeroIconSize.md, color: onCrayonFill),
              ),
              const Spacer(),
              if (count != null) Text('$count', style: HeroType.titleXl.tabular.c(hero.text)),
            ],
          ),
          Gap.s2,
          Text(smartListTitle(smartList), style: HeroType.textSmStrong.c(hero.textMuted)),
        ],
      ),
    );
  }
}

class _SyncStatusLine extends StatelessWidget {
  const _SyncStatusLine({required this.state, required this.onTap});
  final HomeState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hero = HeroTheme.of(context);
    final icon = switch (state) {
      HomeState(hasAccount: false) => PhosphorIconsRegular.cloudSlash,
      HomeState(isSyncing: true) => PhosphorIconsRegular.arrowsClockwise,
      HomeState(hasSyncFailed: true) => PhosphorIconsRegular.warningCircle,
      _ => PhosphorIconsRegular.cloudCheck,
    };
    final colour = state.hasSyncFailed ? hero.dangerText : hero.textMuted;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: HeroSpacing.s2),
        child: Row(
          children: [
            Icon(icon, size: HeroIconSize.sm, color: colour),
            Gap.s2,
            Expanded(child: Text(state.syncStatusText, style: HeroType.textSm.c(colour))),
          ],
        ),
      ),
    );
  }
}
