import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/handbook.dart';
import '../services/garden_store.dart';
import '../theme/app_colors.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/handbook_photo.dart';
import 'garden_screens.dart';
import 'handbook_screen.dart';
import 'history_screen.dart';
import 'scan_screen.dart';
import 'weather_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onSelect});

  final ValueChanged<AppTab> onSelect;

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  Future<void> _openCommunity(BuildContext context) async {
    try {
      if (await launchUrl(
        Uri.https('khuyennongvn.gov.vn', '/dien-dan-khuyen-nong-nong-nghiep'),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {
      // The device may not have a browser.
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không mở được diễn đàn khuyến nông.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final store = GardenStore.instance;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bệnh Đậu Phộng'),
        leading: const Icon(Icons.eco_outlined, color: AppColors.primaryDark),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final garden = store.activeGarden;
          final now = DateTime.now();
          final today = DateUtils.dateOnly(now);
          final days = garden?.daysSinceSowing(now);
          final stage = days == null || days < 0 ? null : GrowthStage.at(days);
          final dailyArticles = handbook
              .where((article) => article.topic != GuideTopic.questions)
              .toList();
          final tip =
              stage?.article ??
              dailyArticles[DateTime.utc(
                    now.year,
                    now.month,
                    now.day,
                  ).difference(DateTime.utc(2000)).inDays.abs() %
                  dailyArticles.length];
          final due =
              store.activities
                  .where(
                    (item) =>
                        item.isReminder &&
                        !item.done &&
                        !item.date.isAfter(today) &&
                        (garden == null || item.gardenId == garden.id),
                  )
                  .toList()
                ..sort((a, b) => a.date.compareTo(b.date));

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: SizedBox(
                  height: 205,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const HandbookPhoto('field'),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Color(0xDD102A13)],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(18),
                        child: Align(
                          alignment: Alignment.bottomLeft,
                          child: Text(
                            garden?.name ?? 'Chăm sóc cây đậu phộng',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => _open(context, const ScanScreen()),
                icon: const Icon(Icons.document_scanner_outlined),
                label: const Text('Quét bệnh AI'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: [
                  ActionChip(
                    onPressed: () => onSelect(AppTab.library),
                    avatar: const Icon(Icons.menu_book_outlined),
                    label: const Text('Kỹ thuật canh tác'),
                  ),
                  ActionChip(
                    onPressed: () => onSelect(AppTab.history),
                    avatar: const Icon(Icons.edit_note),
                    label: const Text('Nhật ký vườn'),
                  ),
                  ActionChip(
                    onPressed: () => onSelect(AppTab.assistant),
                    avatar: const Icon(Icons.chat_outlined),
                    label: const Text('Trợ lý cây đậu phộng'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Góc chăm sóc hôm nay', style: theme.textTheme.titleMedium),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.eco_outlined),
                  title: Text(tip.title),
                  subtitle: Text(
                    stage == null
                        ? 'Kiến thức mỗi ngày'
                        : '$days ngày sau gieo · Giai đoạn ước tính',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => openGuideArticle(context, tip),
                ),
              ),
              if (due.isNotEmpty)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.notifications_active_outlined),
                    title: Text('${due.length} việc chăm sóc đến hạn'),
                    subtitle: Text(
                      due.first.text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      final target = store.byId(due.first.gardenId);
                      if (target != null) {
                        _open(
                          context,
                          GardenActivityScreen(
                            garden: target,
                            remindersOnly: true,
                          ),
                        );
                      }
                    },
                  ),
                ),
              const SizedBox(height: 8),
              GardenWeatherCard(garden: garden),
              const SizedBox(height: 16),
              Text('Tiện ích', style: theme.textTheme.titleMedium),
              Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.event_outlined),
                    label: const Text('Lịch mùa vụ'),
                    onPressed: () => _open(context, const SeasonScreen()),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.photo_library_outlined),
                    label: const Text('Thư viện ảnh'),
                    onPressed: () => _open(context, const ScanArchiveScreen()),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.bar_chart),
                    label: const Text('Thống kê'),
                    onPressed: () => _open(
                      context,
                      const ScanArchiveScreen(statistics: true),
                    ),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.notifications_outlined),
                    label: const Text('Nhắc chăm sóc'),
                    onPressed: garden == null
                        ? () => onSelect(AppTab.history)
                        : () => _open(
                            context,
                            GardenActivityScreen(
                              garden: garden,
                              remindersOnly: true,
                            ),
                          ),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.groups_outlined),
                    label: const Text('Diễn đàn khuyến nông'),
                    onPressed: () => _openCommunity(context),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
