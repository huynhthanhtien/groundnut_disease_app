import 'dart:io';

import 'package:flutter/material.dart';

import '../data/disease_info.dart';
import '../data/handbook.dart';
import '../models/garden.dart';
import '../models/history_entry.dart';
import '../services/garden_store.dart';
import '../services/history_store.dart';
import '../services/scan_analysis.dart';
import '../theme/app_colors.dart';
import '../utils/text_search.dart';
import 'garden_screens.dart';
import 'result_screen.dart';

enum _Filter {
  all('Tất cả'),
  diseased('Nghi có bệnh'),
  severe('Lan nặng'),
  thisWeek('Tuần này');

  const _Filter(this.label);
  final String label;
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _search = TextEditingController();
  _Filter _filter = _Filter.all;
  bool _comparing = false;
  final Set<String> _selected = {};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(HistoryEntry entry) {
    final analysis = entry.analysis;
    final text = [
      entry.note,
      GardenStore.instance.byId(entry.gardenId)?.name ?? 'Chưa gán vườn',
      if (!analysis.isConfident) 'Không xác định',
      for (final label in {for (final d in entry.detections) d.className})
        displayNameFor(label),
    ].join(' ');
    return matchesQuery(text, _search.text.trim()) &&
        switch (_filter) {
          _Filter.all => true,
          _Filter.diseased => analysis.isConfident,
          _Filter.severe =>
            analysis.isConfident && analysis.severity == Severity.severe,
          _Filter.thisWeek => entry.savedAt.isAfter(
            DateTime.now().subtract(const Duration(days: 7)),
          ),
        };
  }

  Future<void> _confirmDelete(HistoryEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa lượt quét?'),
        content: const Text('Ảnh và kết quả này sẽ bị xóa khỏi máy.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await HistoryStore.instance.delete(entry.id);
    } catch (_) {
      if (mounted) showGardenError(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gardens = GardenStore.instance;
    final history = HistoryStore.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Nhật ký vườn')),
      body: ListenableBuilder(
        listenable: Listenable.merge([gardens, history]),
        builder: (context, _) {
          final garden = gardens.activeGarden;
          final entries = history.entries
              .where((entry) => garden == null || entry.gardenId == garden.id)
              .toList();
          final shown = entries.where(_matches).toList();
          final selected = entries
              .where((entry) => _selected.contains(entry.id))
              .toList();
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                sliver: SliverList.list(
                  children: [
                    _GardenSelector(
                      garden: garden,
                      onChanged: () => setState(_selected.clear),
                    ),
                    if (garden != null) _ProfileCard(garden: garden),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Lịch sử · ${entries.length} lượt',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        if (entries.length >= 2 || _comparing)
                          TextButton.icon(
                            onPressed: () => setState(() {
                              _comparing = !_comparing;
                              _selected.clear();
                            }),
                            icon: Icon(
                              _comparing ? Icons.close : Icons.compare_outlined,
                            ),
                            label: Text(_comparing ? 'Hủy' : 'So sánh'),
                          ),
                      ],
                    ),
                    if (_comparing)
                      FilledButton(
                        onPressed: selected.length != 2
                            ? null
                            : () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => _CompareScreen(
                                    entries: selected.reversed.toList(),
                                  ),
                                ),
                              ),
                        child: Text('So sánh ảnh (${selected.length}/2)'),
                      ),
                    if (entries.isNotEmpty) ...[
                      TextField(
                        controller: _search,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search),
                          labelText: 'Tìm ghi chú, vườn hoặc tên bệnh',
                        ),
                      ),
                      SizedBox(
                        height: 52,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            for (final filter in _Filter.values)
                              Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  label: Text(filter.label),
                                  selected: filter == _filter,
                                  onSelected: (_) =>
                                      setState(() => _filter = filter),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                    if (shown.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Text(
                          entries.isEmpty
                              ? 'Chưa có lượt quét. Kết quả sẽ được lưu tự động sau khi phân tích.'
                              : 'Không tìm thấy lượt quét phù hợp.',
                        ),
                      ),
                  ],
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverList.builder(
                  itemCount: shown.length,
                  itemBuilder: (context, index) {
                    final entry = shown[index];
                    final checked = _selected.contains(entry.id);
                    final analysis = entry.analysis;
                    return ListTile(
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox.square(
                          dimension: 54,
                          child: _HistoryPhoto(
                            entry,
                            fit: BoxFit.cover,
                            cacheWidth: 150,
                          ),
                        ),
                      ),
                      title: Text(_resultLabel(entry)),
                      subtitle: Text(
                        [
                          _scanTime(entry.savedAt),
                          if (analysis.primary != null)
                            '${(analysis.primary!.confidence * 100).round()}%',
                          if (garden == null)
                            gardens.byId(entry.gardenId)?.name ??
                                'Chưa gán vườn',
                          if (entry.note.isNotEmpty) entry.note,
                        ].join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: _comparing
                          ? Checkbox(
                              value: checked,
                              onChanged: checked || selected.length < 2
                                  ? (_) => _toggle(entry.id)
                                  : null,
                            )
                          : IconButton(
                              tooltip: 'Xóa lượt quét',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _confirmDelete(entry),
                            ),
                      onTap: _comparing
                          ? checked || selected.length < 2
                                ? () => _toggle(entry.id)
                                : null
                          : () => openHistoryScan(context, entry),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _toggle(String id) => setState(() {
    if (!_selected.remove(id)) _selected.add(id);
  });
}

class _GardenSelector extends StatelessWidget {
  const _GardenSelector({required this.garden, required this.onChanged});

  final Garden? garden;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final store = GardenStore.instance;
    return Wrap(
      spacing: 12,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (store.gardens.isNotEmpty)
          DropdownButton<String>(
            value: garden?.id ?? '',
            items: [
              const DropdownMenuItem(value: '', child: Text('Tất cả vườn')),
              for (final item in store.gardens)
                DropdownMenuItem(
                  value: item.id,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 180),
                    child: Text(item.name, overflow: TextOverflow.ellipsis),
                  ),
                ),
            ],
            onChanged: (id) async {
              try {
                await store.selectGarden(id);
                if (context.mounted) onChanged();
              } catch (_) {
                if (context.mounted) showGardenError(context);
              }
            },
          ),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const GardenProfileForm()),
          ),
          icon: const Icon(Icons.add),
          label: const Text('Tạo vườn mới'),
        ),
      ],
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.garden});

  final Garden garden;

  @override
  Widget build(BuildContext context) {
    final days = garden.daysSinceSowing(DateTime.now());
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    garden.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Sửa hồ sơ',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => GardenProfileForm(garden: garden),
                    ),
                  ),
                ),
              ],
            ),
            Text(
              '${garden.area.toString().replaceFirst(RegExp(r'\.0$'), '')} m² · ${garden.variety} · ${garden.location}',
            ),
            Text(
              'Gieo ${gardenDate(garden.sownAt)} · ${days < 0 ? 'Chưa đến ngày gieo' : '${GrowthStage.at(days).title} (ước tính)'}',
            ),
            Wrap(
              children: [
                TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => GardenActivityScreen(garden: garden),
                    ),
                  ),
                  icon: const Icon(Icons.edit_note),
                  label: const Text('Ghi chép'),
                ),
                TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => GardenActivityScreen(
                        garden: garden,
                        remindersOnly: true,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.notifications_outlined),
                  label: const Text('Lịch nhắc'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> openHistoryScan(BuildContext context, HistoryEntry entry) async {
  try {
    final bytes = await File(entry.imagePath).readAsBytes();
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ResultScreen(
          imageBytes: bytes,
          imageWidth: entry.imageWidth,
          imageHeight: entry.imageHeight,
          detections: entry.detections,
          savedEntry: entry,
        ),
      ),
    );
  } on FileSystemException {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không mở được ảnh đã lưu.')),
      );
    }
  }
}

String _scanTime(DateTime date) =>
    '${gardenDate(date)} · ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

String _resultLabel(HistoryEntry entry) => entry.analysis.isConfident
    ? displayNameFor(entry.analysis.primary!.className)
    : 'Không xác định';

class _HistoryPhoto extends StatelessWidget {
  const _HistoryPhoto(this.entry, {this.fit = BoxFit.contain, this.cacheWidth});

  final HistoryEntry entry;
  final BoxFit fit;
  final int? cacheWidth;

  @override
  Widget build(BuildContext context) {
    return Image.file(
      File(entry.imagePath),
      fit: fit,
      cacheWidth: cacheWidth,
      errorBuilder: (_, _, _) => const ColoredBox(
        color: AppColors.surfaceDim,
        child: Center(child: Icon(Icons.broken_image_outlined)),
      ),
    );
  }
}

class _CompareScreen extends StatelessWidget {
  const _CompareScreen({required this.entries});

  final List<HistoryEntry> entries;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('So sánh hai lần quét')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final entry in entries)
                Expanded(
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AspectRatio(
                          aspectRatio: 1,
                          child: InteractiveViewer(child: _HistoryPhoto(entry)),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_scanTime(entry.savedAt)),
                              Text(
                                _resultLabel(entry),
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              if (entry.analysis.primary != null)
                                Text(
                                  'Độ tin cậy ${(entry.analysis.primary!.confidence * 100).round()}%',
                                ),
                              if (entry.note.isNotEmpty) Text(entry.note),
                              TextButton(
                                onPressed: () =>
                                    openHistoryScan(context, entry),
                                child: const Text('Mở kết quả'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.all(8),
            child: Text(
              'Kéo phóng to từng ảnh để đối chiếu vết bệnh. Độ tin cậy phụ thuộc vào ảnh chụp.',
            ),
          ),
        ],
      ),
    );
  }
}

class ScanArchiveScreen extends StatelessWidget {
  const ScanArchiveScreen({super.key, this.statistics = false});

  final bool statistics;

  @override
  Widget build(BuildContext context) {
    final store = HistoryStore.instance;
    return Scaffold(
      appBar: AppBar(
        title: Text(statistics ? 'Thống kê lượt quét' : 'Thư viện ảnh'),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([store, GardenStore.instance]),
        builder: (context, _) {
          final garden = GardenStore.instance.activeGarden;
          final entries = store.entries
              .where((entry) => garden == null || entry.gardenId == garden.id)
              .toList();
          final scope = garden?.name ?? 'Tất cả vườn';
          if (statistics) {
            final counts = <String, int>{};
            for (final entry in entries) {
              counts.update(
                _resultLabel(entry),
                (count) => count + 1,
                ifAbsent: () => 1,
              );
            }
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ListTile(
                  title: Text(scope),
                  subtitle: Text('${entries.length} lượt quét'),
                ),
                for (final count in counts.entries)
                  ListTile(
                    title: Text(count.key),
                    trailing: Text('${count.value}'),
                  ),
              ],
            );
          }
          if (entries.isEmpty) {
            return Center(child: Text('$scope chưa có ảnh đã quét.'));
          }
          return GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 180,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final entry = entries[index];
              return ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: GridTile(
                  footer: GridTileBar(
                    backgroundColor: Colors.black54,
                    title: Text(gardenDate(entry.savedAt)),
                  ),
                  child: GestureDetector(
                    onTap: () => openHistoryScan(context, entry),
                    child: _HistoryPhoto(
                      entry,
                      fit: BoxFit.cover,
                      cacheWidth: 400,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
