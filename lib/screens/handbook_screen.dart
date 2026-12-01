import 'package:flutter/material.dart';

import '../data/disease_info.dart';
import '../data/handbook.dart';
import '../utils/text_search.dart';
import '../widgets/handbook_photo.dart';
import 'disease_detail_screen.dart';
import 'disease_library_screen.dart';

class HandbookScreen extends StatefulWidget {
  const HandbookScreen({super.key});

  @override
  State<HandbookScreen> createState() => _HandbookScreenState();
}

class _HandbookScreenState extends State<HandbookScreen> {
  String _query = '';
  GuideTopic? _topic;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final articles = handbook
        .where(
          (article) =>
              (_topic == null ||
                  article.topic == _topic ||
                  (_topic == GuideTopic.harvest && article.id == 'ripe')) &&
              matchesQuery(article.searchText, _query),
        )
        .toList();
    final diseases =
        _query.isEmpty || (_topic != null && _topic != GuideTopic.protection)
        ? <DiseaseInfo>[]
        : kDiseases
              .where(
                (info) => matchesQuery(
                  [info.displayName, info.summary, ...info.symptoms].join(' '),
                  _query,
                ),
              )
              .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Cẩm nang')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          TextField(
            onChanged: (value) => setState(() => _query = value.trim()),
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              labelText: 'Tìm kỹ thuật hoặc tên bệnh',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Tất cả'),
                selected: _topic == null,
                onSelected: (_) => setState(() => _topic = null),
              ),
              for (final topic in GuideTopic.values)
                ChoiceChip(
                  label: Text(topic.label),
                  selected: _topic == topic,
                  onSelected: (selected) =>
                      setState(() => _topic = selected ? topic : null),
                ),
            ],
          ),
          if (_query.isEmpty &&
              (_topic == null || _topic == GuideTopic.protection))
            Card(
              child: ListTile(
                leading: const Icon(Icons.health_and_safety_outlined),
                title: const Text('Bệnh hại cây đậu phộng'),
                subtitle: Text('${kDiseases.length} nhóm bệnh để tra cứu'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const DiseaseLibraryScreen(),
                  ),
                ),
              ),
            ),
          for (final info in diseases)
            ListTile(
              leading: const Icon(Icons.coronavirus_outlined),
              title: Text(info.displayName),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DiseaseDetailScreen(info: info),
                ),
              ),
            ),
          if (articles.isEmpty && diseases.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text('Không tìm thấy nội dung phù hợp.'),
            ),
          for (final article in articles)
            Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => openGuideArticle(context, article),
                child: Row(
                  children: [
                    SizedBox(
                      width: 104,
                      height: 82,
                      child: HandbookPhoto(article.image),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              article.topic.label,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              article.title,
                              style: theme.textTheme.titleSmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(right: 10),
                      child: Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

void openGuideArticle(BuildContext context, GuideArticle article) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => GuideArticleScreen(article: article),
    ),
  );
}

class GuideArticleScreen extends StatelessWidget {
  const GuideArticleScreen({super.key, required this.article});

  final GuideArticle article;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(article.topic.label)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox(
              height: 185,
              child: HandbookPhoto(
                article.image,
                fit:
                    article.topic == GuideTopic.harvest ||
                        [
                          'plant',
                          'seedling',
                          'pegging',
                          'ipm',
                          'harvest',
                        ].contains(article.image)
                    ? BoxFit.contain
                    : BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(article.title, style: theme.textTheme.headlineSmall),
          for (final section in article.sections) ...[
            const SizedBox(height: 18),
            Text(section.title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(section.body, style: const TextStyle(height: 1.55)),
          ],
          for (final photo in article.extraImages)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: HandbookPhoto(photo, fit: BoxFit.contain),
            ),
          if (article.note.isNotEmpty)
            Card(
              margin: const EdgeInsets.only(top: 18),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(article.note),
              ),
            ),
          const SizedBox(height: 20),
          Text(article.source, style: theme.textTheme.bodySmall),
          const SizedBox(height: 4),
          Text('Cập nhật ${article.updated}', style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
