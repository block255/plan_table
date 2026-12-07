import 'package:flutter/material.dart';

import '../models/plan_item.dart';
import 'items_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;

  void _jumpTo(ItemKind kind) {
    final int index = ItemKind.values.indexOf(kind);
    if (index >= 0 && index != _index) {
      setState(() => _index = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: <Widget>[
          ItemsPage(kind: ItemKind.shortTerm, onJumpToPage: _jumpTo),
          ItemsPage(kind: ItemKind.ddl, onJumpToPage: _jumpTo),
          ItemsPage(kind: ItemKind.longTerm, onJumpToPage: _jumpTo),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (int index) => setState(() => _index = index),
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.format_list_bulleted),
            selectedIcon: Icon(Icons.format_list_bulleted),
            label: '短期事项',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_outlined),
            selectedIcon: Icon(Icons.event),
            label: 'DDL',
          ),
          NavigationDestination(
            icon: Icon(Icons.eco_outlined),
            selectedIcon: Icon(Icons.eco),
            label: '长期计划',
          ),
        ],
      ),
    );
  }
}
