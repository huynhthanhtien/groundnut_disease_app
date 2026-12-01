import 'dart:io';

import 'package:flutter/material.dart';

import '../data/disease_info.dart';
import '../models/history_entry.dart';
import '../services/garden_store.dart';
import '../services/handbook_assistant.dart';
import '../services/history_store.dart';
import '../theme/app_colors.dart';
import 'disease_detail_screen.dart';
import 'handbook_screen.dart';
import 'history_screen.dart';
import 'scan_screen.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _messages =
      <({String question, HandbookAnswer answer, HistoryEntry? scan})>[];
  DiseaseInfo? _lastDisease;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send(String text) {
    final question = text.trim();
    if (question.isEmpty) return;
    final store = GardenStore.instance;
    final garden = store.activeGarden;
    final recent = garden == null
        ? null
        : HistoryStore.instance.entries
              .where((entry) => entry.gardenId == garden.id)
              .firstOrNull;
    final notes = store.activities.where(
      (item) => !item.isReminder && item.gardenId == garden?.id,
    );
    final answer = answerFromHandbook(
      question,
      garden: garden,
      latest: recent,
      recentNote: notes.isEmpty
          ? null
          : notes.reduce((a, b) => a.date.isAfter(b.date) ? a : b),
      previousDisease: _lastDisease,
    );
    _input.clear();
    _append(question, answer);
  }

  void _append(String text, HandbookAnswer answer, {HistoryEntry? scan}) {
    setState(() {
      _messages.add((question: text, answer: answer, scan: scan));
      _lastDisease = answer.disease;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _askWithImage() async {
    FocusScope.of(context).unfocus();
    final scan = await Navigator.of(context).push<HistoryEntry>(
      MaterialPageRoute(builder: (_) => const ScanScreen(returnScan: true)),
    );
    if (scan != null && mounted) {
      _append(
        'Ảnh này có dấu hiệu bất thường gì?',
        explainScan(scan),
        scan: scan,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Trợ lý cây đậu phộng')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                Card(
                  color: AppColors.primaryDark,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Hỏi cẩm nang ngoại tuyến',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            fontSize: 17,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Tra cứu bệnh, cách chăm sóc và các ghi chép vườn trên máy.',
                          style: TextStyle(color: Colors.white),
                        ),
                        ListenableBuilder(
                          listenable: GardenStore.instance,
                          builder: (context, _) => Text(
                            'Đang theo dõi: ${GardenStore.instance.activeGarden?.name ?? 'Chưa chọn vườn'}',
                            style: const TextStyle(
                              color: AppColors.primaryBright,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_messages.isEmpty)
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final question in const [
                        'Bệnh gỉ sắt có dấu hiệu gì?',
                        'Chăm sóc lúc đâm tia thế nào?',
                        'Xử lý sâu ăn lá ra sao?',
                        'Vườn của tôi cần làm gì?',
                      ])
                        ActionChip(
                          label: Text(question),
                          onPressed: () => _send(question),
                        ),
                    ],
                  ),
                for (final message in _messages) ...[
                  Align(
                    alignment: Alignment.centerRight,
                    child: Card(
                      color: theme.colorScheme.primaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(message.question),
                      ),
                    ),
                  ),
                  if (message.scan case final scan?)
                    Align(
                      alignment: Alignment.centerRight,
                      child: SizedBox(
                        height: 90,
                        width: 120,
                        child: Image.file(
                          File(scan.imagePath),
                          fit: BoxFit.cover,
                          cacheWidth: 300,
                          errorBuilder: (_, _, _) =>
                              const Icon(Icons.broken_image_outlined),
                        ),
                      ),
                    ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(message.answer.text),
                          if (message.answer.article case final article?)
                            TextButton(
                              onPressed: () =>
                                  openGuideArticle(context, article),
                              child: const Text('Đọc bài trong Cẩm nang'),
                            ),
                          if (message.answer.disease case final info?)
                            TextButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      DiseaseDetailScreen(info: info),
                                ),
                              ),
                              child: const Text('Xem hồ sơ bệnh'),
                            ),
                          if (message.scan case final scan?)
                            TextButton(
                              onPressed: () => openHistoryScan(context, scan),
                              child: const Text('Mở kết quả quét'),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(8, 4, 8, 8),
            child: Row(
              children: [
                IconButton(
                  onPressed: _askWithImage,
                  tooltip: 'Hỏi bằng ảnh',
                  icon: const Icon(Icons.add_a_photo_outlined),
                ),
                Expanded(
                  child: TextField(
                    controller: _input,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _send,
                    decoration: const InputDecoration(
                      hintText: 'Hỏi về cây đậu phộng',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _send(_input.text),
                  tooltip: 'Gửi câu hỏi',
                  icon: const Icon(Icons.send_outlined),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
