import 'package:flutter/material.dart';

import '../data/handbook.dart';
import '../models/garden.dart';
import '../services/garden_store.dart';
import '../widgets/handbook_photo.dart';
import 'handbook_screen.dart';

String gardenDate(DateTime date) => '${date.day}/${date.month}/${date.year}';

void showGardenError(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Không lưu được. Hãy kiểm tra bộ nhớ và thử lại.'),
    ),
  );
}

class GardenProfileForm extends StatefulWidget {
  const GardenProfileForm({super.key, this.garden});

  final Garden? garden;

  @override
  State<GardenProfileForm> createState() => _GardenProfileFormState();
}

class _GardenProfileFormState extends State<GardenProfileForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.garden?.name);
  late final _area = TextEditingController(
    text: widget.garden?.area.toString(),
  );
  late final _variety = TextEditingController(text: widget.garden?.variety);
  late final _location = TextEditingController(text: widget.garden?.location);
  late DateTime _sownAt = widget.garden?.sownAt ?? DateTime.now();
  bool _saving = false;

  double? get _areaNumber =>
      double.tryParse(_area.text.trim().replaceAll(',', '.'));

  @override
  void dispose() {
    for (final controller in [_name, _area, _variety, _location]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await GardenStore.instance.saveGarden(
        Garden(
          id:
              widget.garden?.id ??
              DateTime.now().microsecondsSinceEpoch.toString(),
          name: _name.text.trim(),
          area: _areaNumber!,
          variety: _variety.text.trim(),
          sownAt: _sownAt,
          location: _location.text.trim(),
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        showGardenError(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    String? requiredText(String? text) =>
        text == null || text.trim().isEmpty ? 'Vui lòng nhập thông tin' : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.garden == null ? 'Tạo vườn mới' : 'Sửa hồ sơ vườn'),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const ClipRRect(
              borderRadius: BorderRadius.all(Radius.circular(18)),
              child: SizedBox(height: 116, child: HandbookPhoto('field')),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Tên vườn hoặc thửa ruộng',
              ),
              validator: requiredText,
            ),
            TextFormField(
              controller: _area,
              decoration: const InputDecoration(labelText: 'Diện tích (m²)'),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: (_) {
                final value = _areaNumber;
                return value != null && value.isFinite && value > 0
                    ? null
                    : 'Nhập diện tích lớn hơn 0';
              },
            ),
            TextFormField(
              controller: _variety,
              decoration: const InputDecoration(
                labelText: 'Giống đậu phộng',
                hintText: 'Ví dụ L14, LDH09, đậu phộng sẻ',
              ),
              validator: requiredText,
            ),
            TextFormField(
              controller: _location,
              decoration: const InputDecoration(labelText: 'Địa điểm trồng'),
              validator: requiredText,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.event_outlined),
              title: const Text('Ngày gieo trồng'),
              subtitle: Text(gardenDate(_sownAt)),
              onTap: _saving
                  ? null
                  : () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: _sownAt,
                        firstDate: DateTime(2000),
                        lastDate: DateTime.now().add(const Duration(days: 366)),
                      );
                      if (date != null && mounted) {
                        setState(() => _sownAt = date);
                      }
                    },
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: const Text('Lưu hồ sơ'),
            ),
          ],
        ),
      ),
    );
  }
}

class GardenActivityScreen extends StatelessWidget {
  const GardenActivityScreen({
    super.key,
    required this.garden,
    this.remindersOnly = false,
  });

  final Garden garden;
  final bool remindersOnly;

  @override
  Widget build(BuildContext context) {
    final store = GardenStore.instance;
    return Scaffold(
      appBar: AppBar(
        title: Text(remindersOnly ? 'Nhắc chăm sóc' : 'Ghi chép chăm sóc'),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final items =
              store.activities
                  .where(
                    (item) =>
                        item.gardenId == garden.id &&
                        item.isReminder == remindersOnly,
                  )
                  .toList()
                ..sort(
                  (a, b) => remindersOnly
                      ? a.date.compareTo(b.date)
                      : b.date.compareTo(a.date),
                );
          final today = DateUtils.dateOnly(DateTime.now());
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
            children: [
              ListTile(
                leading: const Icon(Icons.grass),
                title: Text(garden.name),
                subtitle: Text(
                  remindersOnly
                      ? 'Việc đến hạn xuất hiện ở Trang chủ.'
                      : 'Ghi lại những lần tưới, bón phân và thăm ruộng.',
                ),
              ),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    remindersOnly ? 'Chưa có lịch nhắc.' : 'Chưa có ghi chép.',
                  ),
                ),
              for (final item in items)
                if (remindersOnly)
                  CheckboxListTile(
                    title: Text(item.text),
                    subtitle: Text(
                      '${gardenDate(item.date)}${!item.done && item.date.isBefore(today) ? ' · Quá hạn' : ''}',
                    ),
                    value: item.done,
                    onChanged: (value) async {
                      try {
                        await store.setActivityDone(item.id, value ?? false);
                      } catch (_) {
                        if (context.mounted) showGardenError(context);
                      }
                    },
                  )
                else
                  ListTile(
                    leading: const Icon(Icons.sticky_note_2_outlined),
                    title: Text(item.text),
                    subtitle: Text(gardenDate(item.date)),
                  ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                _GardenActivityForm(garden: garden, reminder: remindersOnly),
          ),
        ),
        icon: const Icon(Icons.add),
        label: Text(remindersOnly ? 'Thêm lịch nhắc' : 'Thêm ghi chép'),
      ),
    );
  }
}

class _GardenActivityForm extends StatefulWidget {
  const _GardenActivityForm({required this.garden, required this.reminder});

  final Garden garden;
  final bool reminder;

  @override
  State<_GardenActivityForm> createState() => _GardenActivityFormState();
}

class _GardenActivityFormState extends State<_GardenActivityForm> {
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  String _text = '';
  bool _saving = false;

  Future<void> _save() async {
    if (_text.isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      await GardenStore.instance.addActivity(
        GardenActivity(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          gardenId: widget.garden.id,
          text: _text,
          date: _date,
          isReminder: widget.reminder,
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        showGardenError(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.reminder ? 'Thêm lịch nhắc' : 'Thêm ghi chép'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            autofocus: true,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (value) => setState(() => _text = value.trim()),
            decoration: const InputDecoration(
              labelText: 'Công việc',
              border: OutlineInputBorder(),
            ),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_outlined),
            title: Text(gardenDate(_date)),
            onTap: _saving
                ? null
                : () async {
                    final now = DateUtils.dateOnly(DateTime.now());
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: widget.reminder ? now : DateTime(2000),
                      lastDate: widget.reminder
                          ? now.add(const Duration(days: 365))
                          : now,
                    );
                    if (picked != null && mounted) {
                      setState(() => _date = picked);
                    }
                  },
          ),
          FilledButton(
            onPressed: _text.isEmpty || _saving ? null : _save,
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }
}

class SeasonScreen extends StatelessWidget {
  const SeasonScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lịch mùa vụ')),
      body: ListenableBuilder(
        listenable: GardenStore.instance,
        builder: (context, _) {
          final garden = GardenStore.instance.activeGarden;
          final days = garden?.daysSinceSowing(DateTime.now());
          final stage = days == null || days < 0 ? null : GrowthStage.at(days);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (garden != null) ...[
                ListTile(
                  title: Text(garden.name),
                  subtitle: Text(
                    'Gieo ngày ${gardenDate(garden.sownAt)}${days! < 0 ? ' · Chưa đến ngày gieo' : ' · $days ngày sau gieo'}',
                  ),
                ),
                for (final item in GrowthStage.values)
                  ListTile(
                    leading: Icon(
                      stage == item
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                    ),
                    title: Text(item.title),
                    subtitle: Text(
                      'Mốc tham khảo từ ngày ${item.startDay} sau gieo',
                    ),
                    onTap: () => openGuideArticle(context, item.article),
                  ),
                const Divider(),
              ],
              Text(
                'Thời vụ tham khảo tại Tây Sơn',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              for (final item in seasonalWindows)
                ListTile(title: Text(item.title), subtitle: Text(item.body)),
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text(
                  'Đối chiếu lịch thời vụ địa phương và giai đoạn thực tế ngoài ruộng.',
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
