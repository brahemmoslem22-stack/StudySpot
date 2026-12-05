import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../models/models.dart';
import '../../widgets/common.dart';
import '../spots/spot_details_screen.dart';
import '../spots/spots_screen.dart';
import 'edit_spot_screen.dart';

/// Owner home: the spots I manage.
class MySpotsScreen extends StatefulWidget {
  const MySpotsScreen({super.key});
  @override
  State<MySpotsScreen> createState() => _MySpotsScreenState();
}

class _MySpotsScreenState extends State<MySpotsScreen> {
  final _loader = GlobalKey<LoaderState<List<Spot>>>();

  Future<List<Spot>> _load() async =>
      ((await api.get('/spots/mine'))['spots'] as List)
          .map((s) => Spot.fromJson(s))
          .toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const EditSpotScreen()));
          _loader.currentState?.reload();
        },
        icon: const Icon(Icons.add),
        label: const Text('Add a spot'),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Text(
                'My spots',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
              ),
            ),
            Expanded(
              child: Loader<List<Spot>>(
                key: _loader,
                load: _load,
                builder: (context, spots, reload) {
                  if (spots.isEmpty) {
                    return ListView(
                      children: const [
                        SizedBox(height: 60),
                        EmptyState(
                          icon: Icons.storefront,
                          title: 'No spot yet',
                          message: 'Open "All spots", find your coworking space or café and tap "This is my spot". We send a code to the email or phone listed for it.\n\nNot in the list? Add it with the button below.',
                        ),
                      ],
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
                    itemCount: spots.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (_, i) => SpotCard(
                      spot: spots[i],
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                SpotDetailsScreen(spotId: spots[i].id),
                          ),
                        );
                        reload();
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
