import 'package:material_ui/material_ui.dart';

import '../session.dart';
import 'groups/find_group_screen.dart';
import 'materials/materials_screen.dart';
import 'owner/my_spots_screen.dart';
import 'profile/profile_screen.dart';
import 'spots/spots_screen.dart';

/// The bottom tabs. Students: Spots · Groups · Materials · Profile. Owners: My spots · All spots · Profile.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final owner = session.user!.isOwner;
    final pages = owner
        ? const [MySpotsScreen(), SpotsScreen(), ProfileScreen()]
        : const [SpotsScreen(), FindGroupScreen(), MaterialsScreen(), ProfileScreen()];
    final items = owner
        ? const [
            NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront), label: 'My spots'),
            NavigationDestination(icon: Icon(Icons.place_outlined), selectedIcon: Icon(Icons.place), label: 'All spots'),
            NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
          ]
        : const [
            NavigationDestination(icon: Icon(Icons.place_outlined), selectedIcon: Icon(Icons.place), label: 'Spots'),
            NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups), label: 'Groups'),
            NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: 'Materials'),
            NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
          ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: items,
      ),
    );
  }
}
