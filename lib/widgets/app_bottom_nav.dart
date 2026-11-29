import 'package:flutter/material.dart';

enum AppTab {
  home('Trang chủ', Icons.home_outlined),
  library('Cẩm nang', Icons.menu_book_outlined),
  history('Nhật ký', Icons.edit_note),
  assistant('Trợ lý', Icons.chat_outlined);

  const AppTab(this.label, this.icon);

  final String label;
  final IconData icon;
}

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.current,
    required this.onSelect,
  });

  final AppTab current;
  final ValueChanged<AppTab> onSelect;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: current.index,
      onDestinationSelected: (index) => onSelect(AppTab.values[index]),
      destinations: [
        for (final tab in AppTab.values)
          NavigationDestination(icon: Icon(tab.icon), label: tab.label),
      ],
    );
  }
}
