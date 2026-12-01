import '../data/disease_info.dart';
import '../data/handbook.dart';
import '../models/garden.dart';
import '../models/history_entry.dart';
import '../utils/text_search.dart';

class HandbookAnswer {
  const HandbookAnswer(this.text, {this.article, this.disease});

  final String text;
  final GuideArticle? article;
  final DiseaseInfo? disease;
}

const _commonWords = {
  'a',
  'ai',
  'anh',
  'bi',
  'cach',
  'cay',
  'cho',
  'co',
  'cua',
  'da',
  'dau',
  'de',
  'den',
  'gi',
  'giup',
  'khi',
  'khong',
  'lam',
  'lac',
  'la',
  'mot',
  'nao',
  'nen',
  'nhu',
  'phong',
  'ra',
  'sao',
  'the',
  'thi',
  'toi',
  'va',
  'vi',
  'voi',
};

String _normalize(String text) =>
    foldVietnamese(text).replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

Set<String> _words(String text) =>
    _normalize(text)
        .split(' ')
        .where((word) => word.length >= 2 && !_commonWords.contains(word))
        .toSet();

bool _has(String text, String phrase) => ' $text '.contains(' $phrase ');

const _diseaseTerms = {
  'Early and Late leaf spot': ['dom la', 'dom nau'],
  'Rust-Leaf': ['gi sat', 'ri sat'],
  'Fungus leaf': ['nam la'],
  'black fungus-grondnut': ['thoi co re', 'moc den goc'],
  'Black Fungus Pod': ['moc den qua', 'moc den hat'],
  'brown Fungus Pod': ['thoi qua', 'qua thoi'],
  'damping-off': ['lo co re', 'chet cay con', 'do guc'],
  'bacterial-wilt': ['heo xanh', 'heo dot ngot', 'heo vi khuan'],
};

HandbookAnswer answerFromHandbook(
  String question, {
  Garden? garden,
  HistoryEntry? latest,
  GardenActivity? recentNote,
  DiseaseInfo? previousDisease,
  DateTime? now,
}) {
  final query = _normalize(question);
  final words = _words(query);
  DiseaseInfo? disease;
  for (final entry in _diseaseTerms.entries) {
    if (entry.value.any((term) => _has(query, term))) {
      disease = diseaseInfoFor(entry.key);
      break;
    }
  }
  if (_has(query, 'benh nay')) disease ??= previousDisease;
  if (disease != null) {
    // "đậu phộng" folds to "dau phong"; don't read it as "phòng".
    final intent = query.replaceAll('dau phong', ' ');
    final prevention = _has(intent, 'phong') || _has(intent, 'han che');
    final action = prevention
        ? disease.prevention.take(2).join(' ')
        : disease.steps.first.body;
    return HandbookAnswer(
      '${disease.displayName}. ${disease.summary}\n\n'
      '${disease.symptoms.take(2).join(' ')}\n\n'
      '${prevention ? 'Phòng ngừa' : 'Việc nên làm'}: $action',
      disease: disease,
    );
  }
  if ((_has(query, 'vuon') || _has(query, 'lan quet')) && garden != null) {
    final days = garden.daysSinceSowing(now ?? DateTime.now());
    final stage = days < 0 ? null : GrowthStage.at(days);
    final findings = latest == null
        ? 'Vườn chưa có lượt quét.'
        : latest.analysis.isConfident
        ? 'Lượt quét gần nhất gợi ý ${displayNameFor(latest.analysis.primary!.className)}.'
        : 'Lượt quét gần nhất có kết quả không xác định.';
    return HandbookAnswer(
      '${garden.name} · giống ${garden.variety}. '
      '${stage == null ? 'Chưa đến ngày gieo.' : '$days ngày sau gieo, giai đoạn ước tính: ${stage.title}.'}\n\n'
      '$findings'
      '${recentNote == null ? '' : '\nGhi chép gần nhất: ${recentNote.text}'}'
      '${stage == null ? '' : '\n\n${stage.article.sections[1].body}'}',
      article: stage?.article,
    );
  }
  if (_has(query, 'vuon') && garden == null) {
    return const HandbookAnswer(
      'Chọn một vườn trong Nhật ký vườn để xem gợi ý theo giống, ngày gieo và các kết quả đã lưu.',
    );
  }

  GuideArticle? bestArticle;
  AdviceStep? bestSection;
  var bestScore = 0;
  for (final article in handbook) {
    final titleWords = _words('${article.title} ${article.keywords}');
    for (final section in article.sections) {
      final sectionWords = _words(section.title);
      final bodyWords = _words(section.body);
      final score =
          3 * words.intersection(titleWords).length +
          3 * words.intersection(sectionWords).length +
          words.intersection(bodyWords).length;
      if (score > bestScore) {
        bestScore = score;
        bestArticle = article;
        bestSection = section;
      }
    }
  }
  if (bestArticle != null && bestSection != null && bestScore >= 3) {
    return HandbookAnswer(
      '${bestSection.title}\n\n${bestSection.body}',
      article: bestArticle,
    );
  }
  if (_has(query, 'heo')) {
    return const HandbookAnswer(
      'Kiểm tra độ ẩm đất và gốc cây. Cây héo nhanh khi lá còn xanh có thể cần kiểm tra héo xanh vi khuẩn. '
      'Nếu gốc có vết thối hoặc mốc, tra cứu lở cổ rễ hoặc héo rũ do nấm. Hỏi cán bộ chuyên môn nếu cây héo thành đám.',
    );
  }
  return const HandbookAnswer(
    'Cẩm nang chưa có câu trả lời phù hợp. Hãy thử nêu tên bệnh, dấu hiệu cụ thể hoặc giai đoạn của cây.',
  );
}

HandbookAnswer explainScan(HistoryEntry entry) {
  final result = entry.analysis;
  if (!result.isConfident) {
    return const HandbookAnswer(
      'Kết quả quét ảnh là Không xác định. Chụp rõ vùng có triệu chứng ở vài cây hoặc nhờ cán bộ khuyến nông xem mẫu.',
    );
  }
  final detection = result.primary!;
  final info = diseaseInfoFor(detection.className);
  return HandbookAnswer(
    'Quét ảnh gợi ý ${displayNameFor(detection.className)} (${(detection.confidence * 100).round()}%). '
    '${info?.steps.first.body ?? 'Tham khảo cán bộ khuyến nông nếu cây có dấu hiệu bất thường.'}',
    disease: info,
  );
}
