import 'package:material_ui/material_ui.dart';

import '../session.dart';
import 'friends/friends_screen.dart';
import 'groups/find_group_screen.dart';
import 'materials/materials_screen.dart';
import 'owner/my_spots_screen.dart';
import 'profile/profile_screen.dart';
import 'spots/spots_screen.dart';

/// The bottom tabs. Students: Spots · Groups · Friends · Materials · Profile. Owners: My spots · All spots · Profile.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  int _friendsOpened = 0; // new key each time the Friends tab is opened, so it shows fresh requests

  @override
  Widget build(BuildContext context) {
    final owner = session.user!.isOwner;
    final pages = owner
        ? const [MySpotsScreen(), SpotsScreen(), ProfileScreen()]
        : <Widget>[
            const SpotsScreen(),
            const FindGroupScreen(),
            FriendsScreen(key: ValueKey(_friendsOpened), asTab: true),
            const MaterialsScreen(),
            const ProfileScreen(),
          ];
    final items = owner
        ? const [
            NavigationDestination(
              icon: Icon(Icons.storefront_outlined),
              selectedIcon: Icon(Icons.storefront),
              label: 'My spots',
            ),
            NavigationDestination(
              icon: Icon(Icons.place_outlined),
              selectedIcon: Icon(Icons.place),
              label: 'All spots',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ]
        : const [
            NavigationDestination(
              icon: Icon(Icons.place_outlined),
              selectedIcon: Icon(Icons.place),
              label: 'Spots',
            ),
            NavigationDestination(
              icon: Icon(Icons.groups_outlined),
              selectedIcon: Icon(Icons.groups),
              label: 'Groups',
            ),
            NavigationDestination(
              icon: Icon(Icons.people_outline),
              selectedIcon: Icon(Icons.people),
              label: 'Friends',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book),
              label: 'Materials',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() {
          if (!owner && i == 2 && _index != 2) _friendsOpened++;
          _index = i;
        }),
        destinations: items,
      ),
    );
  }
}
