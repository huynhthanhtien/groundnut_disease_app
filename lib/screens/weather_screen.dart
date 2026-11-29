import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/garden.dart';
import '../services/app_settings.dart';
import '../services/weather_service.dart';
import 'garden_screens.dart';

const _weather = WeatherService();

class GardenWeatherCard extends StatefulWidget {
  const GardenWeatherCard({super.key, required this.garden});

  final Garden? garden;

  @override
  State<GardenWeatherCard> createState() => _GardenWeatherCardState();
}

class _GardenWeatherCardState extends State<GardenWeatherCard> {
  WeatherLocation? _place;
  Future<GardenWeather>? _forecast;

  Future<void> _choose(BuildContext context) async {
    final garden = widget.garden;
    final selected = await Navigator.of(context).push<WeatherLocation>(
      MaterialPageRoute(
        builder: (_) => _WeatherLocationScreen(initial: garden?.location ?? ''),
      ),
    );
    if (!mounted || selected == null) return;
    try {
      await AppSettings.instance.setWeatherPlace(garden?.id, selected);
    } catch (_) {
      if (context.mounted) showGardenError(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppSettings.instance,
      builder: (context, _) {
        final place = AppSettings.instance.weatherPlaceFor(widget.garden?.id);
        if (_place != place) {
          _place = place;
          _forecast = place == null ? null : _weather.forecast(place);
        }
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.cloud_outlined),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Thời tiết khu vực vườn',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    if (place != null)
                      IconButton(
                        tooltip: 'Đổi địa điểm dự báo',
                        onPressed: () => _choose(context),
                        icon: const Icon(Icons.location_on_outlined),
                      ),
                  ],
                ),
                if (place == null)
                  TextButton.icon(
                    onPressed: () => _choose(context),
                    icon: const Icon(Icons.place_outlined),
                    label: const Text('Chọn địa điểm dự báo'),
                  )
                else ...[
                  Text(place.name),
                  const SizedBox(height: 8),
                  FutureBuilder<GardenWeather>(
                    key: ValueKey(place),
                    future: _forecast,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const LinearProgressIndicator();
                      }
                      final forecast = snapshot.data;
                      if (forecast == null) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Chưa tải được dự báo. Kiểm tra kết nối mạng.',
                            ),
                            TextButton(
                              onPressed: () => setState(
                                () => _forecast = _weather.forecast(place),
                              ),
                              child: const Text('Thử lại'),
                            ),
                          ],
                        );
                      }
                      return _ForecastView(
                        forecast: forecast,
                        onRefresh: () => setState(
                          () => _forecast = _weather.forecast(place),
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ForecastView extends StatelessWidget {
  const _ForecastView({required this.forecast, required this.onRefresh});

  final GardenWeather forecast;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final local = DateTime.tryParse(forecast.localTime);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${forecast.temperature}°C · ${forecast.condition}',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        Text('Độ ẩm ${forecast.humidity}% · Gió ${forecast.wind} km/h'),
        if (local != null)
          Text(
            'Dự báo lúc ${TimeOfDay.fromDateTime(local).format(context)} · ${gardenDate(local)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        const Divider(),
        for (final day in forecast.days)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              '${day.date.split('-').reversed.join('/')} · '
              '${day.low ?? '–'}–${day.high ?? '–'}°C · '
              'Mưa ${day.rainChance == null ? 'chưa rõ' : '${day.rainChance}%'}',
            ),
          ),
        const SizedBox(height: 8),
        Text(forecast.careTip),
        Wrap(
          children: [
            TextButton(onPressed: onRefresh, child: const Text('Làm mới')),
            TextButton(
              onPressed: () async {
                try {
                  if (await launchUrl(
                    Uri.https('open-meteo.com'),
                    mode: LaunchMode.externalApplication,
                  )) {
                    return;
                  }
                } catch (_) {
                  // A device may have no external browser.
                }
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Không mở được trang nguồn.')),
                  );
                }
              },
              child: const Text('Nguồn Open-Meteo'),
            ),
          ],
        ),
      ],
    );
  }
}

class _WeatherLocationScreen extends StatefulWidget {
  const _WeatherLocationScreen({required this.initial});

  final String initial;

  @override
  State<_WeatherLocationScreen> createState() => _WeatherLocationScreenState();
}

class _WeatherLocationScreenState extends State<_WeatherLocationScreen> {
  late final _query = TextEditingController(text: widget.initial);
  bool _loading = false;
  String? _message;
  List<WeatherLocation> _results = [];

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    if (_loading) return;
    final query = _query.text.trim();
    if (query.length < 2) {
      setState(() => _message = 'Nhập tên một xã, huyện hoặc thành phố.');
      return;
    }
    setState(() {
      _loading = true;
      _results = [];
      _message = null;
    });
    FocusScope.of(context).unfocus();
    try {
      final places = await _weather.search(query);
      if (!mounted) return;
      setState(() {
        _results = places;
        if (places.isEmpty) _message = 'Chưa tìm thấy địa điểm. Thử nhập tên khu vực gần đó hoặc tọa độ.';
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _message =
              'Không tìm được địa điểm lúc này. Kiểm tra kết nối mạng.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Địa điểm dự báo')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _query,
            onSubmitted: (_) => _search(),
            keyboardType: TextInputType.streetAddress,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              labelText: 'Tên địa phương hoặc vĩ độ, kinh độ',
              helperText: 'Ví dụ Tây Sơn hoặc 13.95, 108.90',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: _loading ? null : _search,
            child: const Text('Tìm địa điểm'),
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_message case final message?)
            Padding(padding: const EdgeInsets.all(12), child: Text(message)),
          for (final place in _results)
            ListTile(
              leading: const Icon(Icons.location_on_outlined),
              title: Text(place.name),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).pop(place),
            ),
        ],
      ),
    );
  }
}
