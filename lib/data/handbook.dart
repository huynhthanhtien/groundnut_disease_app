import 'disease_info.dart';

const cultivationSource =
    'Trung tâm Dịch vụ Nông nghiệp Tây Sơn, Hướng dẫn trồng thâm canh đậu phộng tưới tiết kiệm nước (QĐ 94/QĐ-SNN, 04/03/2024).';
const trainingSource =
    'Trung tâm Dịch vụ Nông nghiệp Tây Sơn, Tài liệu tập huấn trồng đậu phộng trên đất chuyển đổi.';
const handbookUpdated = '26/11/2026';

enum GuideTopic {
  basics('Tìm hiểu cây đậu phộng'),
  sowing('Gieo trồng'),
  stages('Theo giai đoạn'),
  water('Dinh dưỡng & tưới'),
  protection('Sâu bệnh & IPM'),
  harvest('Thu hoạch'),
  questions('Hỏi đáp');

  const GuideTopic(this.label);
  final String label;
}

class GuideArticle {
  const GuideArticle(
    this.id,
    this.topic,
    this.title,
    this.image,
    this.sections, {
    this.source = cultivationSource,
    this.note = '',
    this.extraImages = const [],
    this.keywords = '',
    this.updated = handbookUpdated,
  });

  final String id;
  final GuideTopic topic;
  final String title;
  final String image;
  final List<AdviceStep> sections;
  final String source;
  final String note;
  final List<String> extraImages;
  final String keywords;
  final String updated;

  String get searchText => [
    title,
    topic.label,
    keywords,
    for (final section in sections) '${section.title} ${section.body}',
  ].join(' ');
}

enum GrowthStage {
  seedling('Cây con', 0, 'seedling'),
  foliage('Phát triển thân lá', 15, 'foliage'),
  flower('Ra hoa', 30, 'flower'),
  peg('Đâm tia và hình thành quả', 45, 'pegging'),
  ripe('Quả chín và thu hoạch', 75, 'ripe');

  const GrowthStage(this.title, this.startDay, this.articleId);
  final String title;
  final int startDay;
  final String articleId;

  static GrowthStage at(int days) => values.lastWhere(
    (stage) => stage.startDay <= days,
    orElse: () => seedling,
  );

  GuideArticle get article =>
      handbook.firstWhere((item) => item.id == articleId);
}

// These are reference windows. Use the actual crop stage in the field.
const seasonalWindows = [
  AdviceStep(
    'Đông Xuân',
    'Gieo từ tháng 12 đến tháng 1 năm sau theo quy trình áp dụng tại Gia Lai.',
  ),
  AdviceStep(
    'Hè Thu',
    'Quy trình theo QĐ 94 ghi tháng 3–4. Tài liệu tập huấn trên đất chuyển đổi tại Tây Sơn ghi tháng 4–5. Đối chiếu lịch địa phương trước khi gieo.',
  ),
  AdviceStep(
    'Thu Đông',
    'Chân đất thấp: cuối tháng 6 đến tháng 7. Chân đất cao: 10–20/8 theo quy trình tham khảo.',
  ),
];

const handbook = [
  GuideArticle('plant', GuideTopic.basics, 'Hiểu cây đậu phộng', 'plant', [
    AdviceStep(
      'Thân, lá, hoa và quả',
      'Đậu phộng là cây họ đậu. Lá kép thường có bốn lá chét, hoa màu vàng. Sau khi hoa thụ phấn, tia đâm xuống đất để quả phát triển. Rễ có thể mang nốt sần cố định đạm.',
    ),
    AdviceStep(
      'Điều kiện sinh trưởng',
      'Đậu phộng ưa ấm, nhiều ánh sáng và đủ ẩm. Chọn đất nhẹ, tơi và thoát nước, pH tham khảo 5,7–6,5. Đất bí hoặc đọng nước dễ làm hỏng rễ và quả.',
    ),
    AdviceStep(
      'Chọn giống',
      'Tài liệu Tây Sơn nêu đậu phộng sẻ, LDH09, LDH01, TB25, L14 và HL25. Chọn giống theo thời vụ, đất và mục tiêu sản xuất. Đậu phộng được dùng làm thực phẩm, ép dầu và làm giống.',
    ),
  ], source: trainingSource),
  GuideArticle(
    'sowing',
    GuideTopic.sowing,
    'Chuẩn bị đất, chọn giống và gieo hạt',
    'sowing',
    [
      AdviceStep(
        'Làm đất',
        'Cày bừa kỹ, dọn cỏ, lên luống rộng khoảng 1–1,1 m. Bố trí rãnh giữa luống và mương tiêu quanh ruộng, nhất là trên đất chuyển đổi.',
      ),
      AdviceStep(
        'Chọn và kiểm tra giống',
        'Chọn hạt đều, nguyên vỏ lụa, sạch bệnh. Loại hạt lép, mốc hoặc dập. Quy trình tham khảo dùng giống có tỷ lệ nảy mầm 90–95%. Xử lý giống theo hướng dẫn khuyến nông địa phương.',
      ),
      AdviceStep(
        'Gieo hạt',
        'Gieo 25 × 12 cm, 1 cây/hốc (khoảng 33 cây/m²) hoặc 25 × 20 cm, 2 cây/hốc (40 cây/m²). Lấp đất 2–3 cm. Lượng giống tham khảo 200–220 kg đậu phộng vỏ/ha với giống hạt nhỏ, 200–240 kg/ha với giống hạt lớn.',
      ),
      AdviceStep(
        'Sau khi gieo',
        'Giữ mặt luống đủ ẩm, theo dõi mầm mọc và dặm sớm khi đất đủ ẩm.',
      ),
    ],
    note: 'Chọn thời vụ theo lịch địa phương và điều kiện thực tế của thửa ruộng.',
  ),
  GuideArticle(
    'season',
    GuideTopic.sowing,
    'Lịch mùa vụ tham khảo',
    'field',
    seasonalWindows,
    source: '$cultivationSource $trainingSource',
  ),
  GuideArticle('seedling', GuideTopic.stages, 'Cây con', 'seedling', [
    AdviceStep(
      'Nhận biết',
      'Hạt nảy mầm, cây con mở lá và bắt đầu có lá thật.',
    ),
    AdviceStep(
      'Việc cần làm',
      'Kiểm tra chỗ khuyết cây và dặm sớm lúc cây có hai lá đơn. Dặm chiều mát khi đất đủ ẩm. Tỉa đúng mật độ khi cây có từ hai lá thật.',
    ),
    AdviceStep(
      'Vấn đề thường gặp',
      'Mầm thối ở chỗ trũng, cây con lở cổ rễ hoặc bị sâu xám cắn. Kiểm tra gốc trước khi dặm lại.',
    ),
  ]),
  GuideArticle('foliage', GuideTopic.stages, 'Phát triển thân lá', 'growth', [
    AdviceStep(
      'Nhận biết',
      'Cây ra thêm lá kép, tán mở rộng và bắt đầu phân cành.',
    ),
    AdviceStep(
      'Việc cần làm',
      'Làm cỏ, xới nhẹ khi có 3–4 lá thật (khoảng 10–15 ngày sau gieo). Làm cỏ lần hai ở 5–6 lá thật (khoảng 25–30 ngày), kết hợp bón thúc và vun trước khi tia phát triển.',
    ),
    AdviceStep(
      'Vấn đề thường gặp',
      'Kiểm tra sâu ăn lá, bọ trĩ và rầy ở đọt non. Nếu cây vàng hoặc còi, xem độ ẩm, rễ và dinh dưỡng trước khi bón thêm.',
    ),
  ]),
  GuideArticle('flower', GuideTopic.stages, 'Ra hoa', 'flower', [
    AdviceStep(
      'Nhận biết',
      'Hoa vàng xuất hiện ở nách lá. Thời điểm thay đổi theo giống, thời vụ và sức cây.',
    ),
    AdviceStep(
      'Việc cần làm',
      'Giữ ẩm đất ổn định. Quy trình Tây Sơn ghi mức ẩm đất tham khảo 70–80% khi ra hoa và đậu quả. Tránh tưới tràn và xử lý ngay chỗ đọng nước.',
    ),
    AdviceStep(
      'Vấn đề thường gặp',
      'Khô hạn kéo dài có thể ảnh hưởng đậu quả. Tán ẩm lâu dễ phát sinh đốm lá và gỉ sắt. Kiểm tra cả mặt dưới lá.',
    ),
  ]),
  GuideArticle(
    'pegging',
    GuideTopic.stages,
    'Đâm tia và hình thành quả',
    'pegging',
    [
      AdviceStep(
        'Nhận biết',
        'Tia từ hoa đã thụ phấn hướng xuống và chui vào đất. Quả hình thành ở đầu tia.',
      ),
      AdviceStep(
        'Việc cần làm',
        'Giữ tầng đất mặt tơi, đủ ẩm và có rãnh thoát nước. Sau lứa hoa thứ hai, có thể vun nhẹ nếu tia chưa ăn sâu. Tránh xới sâu hoặc làm đứt tia.',
      ),
      AdviceStep(
        'Vấn đề thường gặp',
        'Đất đóng váng cản tia. Đất đọng nước kéo dài làm tăng nguy cơ thối quả. Nếu nghi thối, đào kiểm tra một vài cây ở các vị trí khác nhau.',
      ),
    ],
  ),
  GuideArticle('ripe', GuideTopic.stages, 'Quả chín và thu hoạch', 'harvest', [
    AdviceStep(
      'Nhận biết',
      'Nhổ thử cây ở nhiều vị trí. Quả già có vỏ cứng, hạt đầy, mặt trong vỏ thường sẫm màu hơn.',
    ),
    AdviceStep(
      'Việc cần làm',
      'Chọn ngày ráo để thu khi khoảng 80–85% quả đã già theo quy trình. Nhổ nhẹ tay, thu gom quả sót và tách riêng quả thối, nứt hoặc mốc.',
    ),
    AdviceStep(
      'Vấn đề thường gặp',
      'Mưa và để quả ẩm thành đống làm tăng nguy cơ nấm mốc. Trải mỏng và làm khô sớm.',
    ),
  ]),
  GuideArticle(
    'nutrition',
    GuideTopic.water,
    'Bón phân cân đối',
    'plant',
    [
      AdviceStep(
        'Vai trò của dinh dưỡng',
        'Đạm hỗ trợ thân lá. Lân hỗ trợ rễ và nốt sần. Kali giúp cây điều hòa nước và nuôi quả. Canxi cần cho quả và hạt phát triển. Giữ rễ khỏe để nốt sần hoạt động tốt.',
      ),
      AdviceStep(
        'Lượng tham khảo cho 1 ha',
        'Theo quy trình Tây Sơn: 400–500 kg vôi, 10 tấn phân chuồng hoai hoặc 1 tấn hữu cơ vi sinh, 80–100 kg urê, 500–600 kg phân lân và 160–200 kg phân kali.',
      ),
      AdviceStep(
        'Thời điểm bón',
        'Bón vôi trước khi cày lần đầu. Theo quy trình, bón lót hữu cơ, lân, urê và nửa lượng kali trước khi cày lần cuối. Bón phần kali còn lại sau gieo 25–28 ngày.',
      ),
      AdviceStep(
        'Theo dõi lá và rễ',
        'Lá vàng, mép lá cháy hoặc cây còi có thể liên quan thiếu dinh dưỡng, úng hoặc bệnh rễ. Kiểm tra đất và bộ rễ trước khi điều chỉnh phân.',
      ),
    ],
    note: 'Điều chỉnh lượng phân theo đất, giống và tư vấn địa phương. Các mức trong bài áp dụng cho quy trình tham khảo tại Tây Sơn.',
  ),
  GuideArticle(
    'irrigation',
    GuideTopic.water,
    'Tưới tiết kiệm và thoát nước',
    'irrigation',
    [
      AdviceStep(
        'Theo dõi độ ẩm',
        'Kiểm tra đất ở vùng rễ, nhất là khi cây ra hoa và đâm tia. Đất khô và lá rũ khi trời đã mát có thể là dấu hiệu thiếu nước. Ruộng ẩm thì lùi lần tưới.',
      ),
      AdviceStep(
        'Tưới phun mưa',
        'Kiểm tra độ đều và lưu lượng thực tế. Quy trình Tây Sơn minh họa lắp béc so le, khoảng cách 4 m giữa hàng và 4 m giữa béc trong hàng. Chọn khoảng cách theo loại béc, áp lực và điều kiện ruộng.',
      ),
      AdviceStep(
        'Thoát nước',
        'Khơi rãnh sau mưa lớn hoặc khi dư nước tưới. Nếu đất đóng váng, xới nhẹ lúc đất se, tránh làm tổn thương tia và quả.',
      ),
    ],
    extraImages: ['sprinklers'],
  ),
  GuideArticle(
    'minipan',
    GuideTopic.water,
    'Theo dõi tưới bằng chảo Mini-pan',
    'minipan',
    [
      AdviceStep(
        'Đặt chảo',
        'Chọn chỗ giữa ruộng, không bị che bóng. Chảo trong tài liệu có đường kính 0,6–0,8 m, cao 0,3–0,5 m, có khe tràn ngang vạch 0 và thước chia milimét.',
      ),
      AdviceStep(
        'Ghi mực nước',
        'Đổ đầy đến khe tràn sau gieo và sau mỗi lần tưới. Theo dõi mực nước, lượng mưa và độ ẩm đất, kết hợp giai đoạn sinh trưởng trước khi quyết định tưới.',
      ),
    ],
    source: '$cultivationSource $trainingSource',
    note: 'Đối chiếu bảng ngưỡng và lượng tưới với cán bộ kỹ thuật. Bản quy trình ghi mm trong bảng và cm ở đoạn vận hành, còn bản tập huấn dùng cách đọc thước khác.',
  ),
  GuideArticle(
    'ipm',
    GuideTopic.protection,
    'Phòng trừ sâu bệnh tổng hợp (IPM)',
    'ipm',
    [
      AdviceStep(
        'Theo dõi đồng ruộng',
        'Quan sát nhiều điểm trên ruộng, xem cả mặt dưới lá, đọt và cổ rễ. Ghi ngày, vị trí và mức lan khi thấy bất thường.',
      ),
      AdviceStep(
        'Giảm nguồn hại',
        'Dùng giống khỏe, gieo đúng mật độ, luân canh phù hợp, dọn tàn dư bệnh và khơi thoát nước. Bảo vệ thiên địch, ưu tiên biện pháp canh tác và sinh học phù hợp.',
      ),
      AdviceStep(
        'Nhận biết nhóm dịch hại',
        'Đốm lá và gỉ sắt thuộc nhóm bệnh nấm. Héo xanh có thể do vi khuẩn. Lá khảm, biến dạng cần kiểm tra thêm khả năng bệnh virus. Côn trùng, nhện và tuyến trùng cũng có thể làm cây suy yếu.',
      ),
      AdviceStep(
        'Khi cần xử lý',
        'Xác định đúng đối tượng và mức độ trước khi xử lý. Hỏi cán bộ BVTV về sản phẩm được phép dùng cho đậu phộng và đối tượng cụ thể, rồi làm theo nhãn.',
      ),
    ],
    source: trainingSource,
  ),
  GuideArticle(
    'pests',
    GuideTopic.protection,
    'Sâu, rầy, nhện và cỏ dại',
    'growth',
    [
      AdviceStep(
        'Sâu xám và sâu cuốn lá',
        'Sâu xám hay cắn cây non sát gốc, nên kiểm tra đất quanh gốc lúc chiều mát. Sâu cuốn lá nhả tơ kết lá thành tổ. Kiểm tra các lá cuốn và theo dõi tỷ lệ cây bị hại.',
      ),
      AdviceStep(
        'Bọ trĩ, rầy mềm và rầy xanh',
        'Quan sát đọt non và mặt dưới lá để tìm côn trùng chích hút, vết bạc hoặc lá quăn. Giữ ẩm đất hợp lý và bảo vệ thiên địch.',
      ),
      AdviceStep(
        'Nhện đỏ',
        'Thường gặp trên lá già khi khô nóng, ruộng ít tưới. Kiểm tra mặt dưới lá và giữ cây đủ ẩm.',
      ),
      AdviceStep(
        'Cỏ dại và tuyến trùng',
        'Làm cỏ sớm, hạn chế làm đứt tia khi có quả. Nếu cây còi thành đám và rễ có u hoặc tổn thương, lấy mẫu để cán bộ chuyên môn xác định nguyên nhân.',
      ),
    ],
    source: trainingSource,
    keywords: 'sâu ăn lá sâu cắn gốc chích hút',
  ),
  GuideArticle(
    'white-mold',
    GuideTopic.protection,
    'Phân biệt héo rũ mốc trắng và mốc đen',
    'white-mold',
    [
      AdviceStep(
        'Mốc trắng',
        'Gốc bị nâu, có tơ nấm trắng và có thể có hạch nhỏ. Cây vàng rồi héo dần.',
      ),
      AdviceStep(
        'Mốc đen',
        'Vùng cổ rễ có vết nâu với lớp mốc dạng bột đen. Mở mục Bệnh hại để so với lở cổ rễ và héo xanh vi khuẩn.',
      ),
      AdviceStep(
        'Xử lý ban đầu',
        'Giữ rãnh thoát nước, đánh dấu ổ bệnh, vệ sinh dụng cụ và hỏi cán bộ BVTV nếu bệnh lan.',
      ),
    ],
    source: trainingSource,
  ),
  GuideArticle(
    'storage',
    GuideTopic.harvest,
    'Phơi, làm khô và bảo quản',
    'harvest',
    [
      AdviceStep(
        'Thu và phân loại',
        'Thu khi quả đã già, nhổ nhẹ tay rồi tách quả hỏng. Xử lý riêng lô mốc theo hướng dẫn chuyên môn.',
      ),
      AdviceStep(
        'Phơi hoặc sấy',
        'Trải lớp mỏng trên bạt hoặc nong sạch, đảo đều và che khi mưa. Phơi đậu phộng giống trên nong nia, tránh sân xi măng nóng. Dùng thiết bị đo độ ẩm nếu có và chọn mức phù hợp với mục đích bảo quản.',
      ),
      AdviceStep(
        'Bảo quản',
        'Để nguội rồi đóng bao sạch. Kê cách nền và tường, giữ kho khô mát. Kiểm tra định kỳ để phát hiện ẩm trở lại, sâu mọt hoặc nấm mốc.',
      ),
    ],
  ),
  GuideArticle(
    'faq',
    GuideTopic.questions,
    'Hỏi đáp thường gặp khi trồng đậu phộng',
    'field',
    [
      AdviceStep(
        'Vì sao cây chậm lớn hoặc lá vàng?',
        'Kiểm tra độ ẩm đất, rễ, mật độ, sâu hại và chế độ dinh dưỡng. Nếu vàng thành đám hoặc cây héo nhanh, chụp cả lá và gốc để nhờ kiểm tra.',
      ),
      AdviceStep(
        'Khi nào đậu phộng bắt đầu ra hoa?',
        'Theo dõi hoa vàng ở nách lá. Thời điểm thay đổi theo giống và thời tiết, nên dựa vào biểu hiện ngoài ruộng để chuyển chế độ chăm sóc.',
      ),
      AdviceStep(
        'Vì sao cần giữ ẩm khi đâm tia?',
        'Tầng đất tơi và đủ ẩm giúp tia đi vào đất. Khơi rãnh khi mưa lớn để hạn chế úng và thối quả.',
      ),
      AdviceStep(
        'Khi nào nên thu hoạch?',
        'Nhổ kiểm tra ở vài điểm. Nếu phần lớn quả đã già, hạt đầy và vỏ cứng, chọn ngày ráo để thu.',
      ),
      AdviceStep(
        'Bảo quản thế nào để tránh mốc?',
        'Loại quả dập và mốc, làm khô sớm, để nguội rồi đóng gói. Kiểm tra độ ẩm và kê bao trên kệ nơi khô mát.',
      ),
    ],
    source: '$cultivationSource $trainingSource',
  ),
];
