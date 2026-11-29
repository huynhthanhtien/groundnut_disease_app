import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/yolo_model_service.dart';
import '../widgets/app_bottom_nav.dart';
import 'assistant_screen.dart';
import 'handbook_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'scan_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  AppTab _tab = AppTab.home;

  @override
  void initState() {
    super.initState();
    YoloModelService.instance.warmUp().catchError((Object e) {
      debugPrint('Model warm-up failed: $e');
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _restorePickedPhoto());
  }

  Future<void> _restorePickedPhoto() async {
    try {
      // Android may terminate the app while its system camera is open.
      final data = await ImagePicker().retrieveLostData();
      final photo = data.files?.firstOrNull;
      if (photo == null || !mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ScanScreen(recoveredImage: photo),
        ),
      );
    } catch (error) {
      debugPrint('Could not restore photo picker result: $error');
    }
  }

  void _select(AppTab tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab.index,
        children: [
          HomeScreen(onSelect: _select),
          const HandbookScreen(),
          const HistoryScreen(),
          const AssistantScreen(),
        ],
      ),
      bottomNavigationBar: AppBottomNav(current: _tab, onSelect: _select),
    );
  }
}
