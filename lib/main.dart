import 'package:flutter/material.dart';
import 'screens/apps_screen.dart';
import 'screens/home_screen.dart';
import 'screens/scan_screen.dart';
import 'screens/settings_screen.dart';
import 'services/scan_controller.dart';
import 'theme.dart';

void main() {
  runApp(const GardaApp());
}

class GardaApp extends StatelessWidget {
  const GardaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Garda Security',
      debugShowCheckedModeBanner: false,
      theme: GuardTheme.dark,
      home: const Shell(),
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  final ScanController controller = ScanController();
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(controller: controller, goToTab: (i) => setState(() => index = i)),
      ScanScreen(controller: controller),
      AppsScreen(controller: controller),
      SettingsScreen(controller: controller),
    ];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: index, children: pages)),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: GuardColors.card,
          border: Border(top: BorderSide(color: GuardColors.divider)),
        ),
        child: NavigationBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedIndex: index,
          onDestinationSelected: (i) => setState(() => index = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Beranda'),
            NavigationDestination(icon: Icon(Icons.shield_outlined), selectedIcon: Icon(Icons.shield_rounded), label: 'Pindai'),
            NavigationDestination(icon: Icon(Icons.apps_outlined), selectedIcon: Icon(Icons.apps_rounded), label: 'Aplikasi'),
            NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings_rounded), label: 'Pengaturan'),
          ],
        ),
      ),
    );
  }
}
