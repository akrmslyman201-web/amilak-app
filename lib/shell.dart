import 'package:flutter/material.dart';

import 'become_worker.dart';
import 'customer.dart';
import 'main.dart' show kBg;
import 'settings_tab.dart';
import 'worker.dart';
import 'worker_location.dart';
import 'worker_requests.dart';

class WorkerShell extends StatefulWidget {
  final String name;
  const WorkerShell({super.key, required this.name});

  @override
  State<WorkerShell> createState() => _WorkerShellState();
}

class _WorkerShellState extends State<WorkerShell> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: tab,
        children: [
          WorkerHome(name: widget.name),
          CustomerHome(name: widget.name),
          const WorkerRequestsTab(),
          const WorkerLocationTab(),
          SettingsTab(name: widget.name),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        backgroundColor: kBg,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.badge_outlined), label: 'حسابي'),
          NavigationDestination(icon: Icon(Icons.search), label: 'تصفح'),
          NavigationDestination(
              icon: Icon(Icons.inbox_outlined), label: 'الطلبات'),
          NavigationDestination(
              icon: Icon(Icons.my_location_outlined), label: 'موقعي'),
          NavigationDestination(
              icon: Icon(Icons.settings_outlined), label: 'الإعدادات'),
        ],
      ),
    );
  }
}

class CustomerShell extends StatefulWidget {
  final String name;
  const CustomerShell({super.key, required this.name});

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  int tab = 0;
  bool becameWorker = false;

  @override
  Widget build(BuildContext context) {
    if (becameWorker) return WorkerShell(name: widget.name);
    return Scaffold(
      body: IndexedStack(
        index: tab,
        children: [
          CustomerHome(name: widget.name),
          BecomeWorkerPage(onDone: () => setState(() => becameWorker = true)),
          SettingsTab(name: widget.name),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        backgroundColor: kBg,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.search), label: 'تصفح'),
          NavigationDestination(
              icon: Icon(Icons.handyman_outlined), label: 'كن حرفياً'),
          NavigationDestination(
              icon: Icon(Icons.settings_outlined), label: 'الإعدادات'),
        ],
      ),
    );
  }
}
