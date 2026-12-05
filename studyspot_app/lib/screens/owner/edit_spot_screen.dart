import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../location.dart';
import '../../models/models.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// Add a new spot (spot == null) or update one I own: availability, hours, location...
class EditSpotScreen extends StatefulWidget {
  const EditSpotScreen({super.key, this.spot});
  final Spot? spot;
  @override
  State<EditSpotScreen> createState() => _EditSpotScreenState();
}

class _EditSpotScreenState extends State<EditSpotScreen> {
  late final _name = TextEditingController(text: widget.spot?.name);
  late final _description = TextEditingController(
    text: widget.spot?.description,
  );
  late final _address = TextEditingController(text: widget.spot?.address);
  late final _city = TextEditingController(text: widget.spot?.city);
  late final _phone = TextEditingController(text: widget.spot?.phone);
  late final _email = TextEditingController(text: widget.spot?.email);
  late final _website = TextEditingController(text: widget.spot?.website);
  late final _hours = TextEditingController(text: widget.spot?.openingHours);
  late final _amenities = TextEditingController(
    text: widget.spot?.amenities.join(', '),
  );
  late final _seatsTotal = TextEditingController(
    text: widget.spot?.seatsTotal?.toString(),
  );
  late final _seatsFree = TextEditingController(
    text: widget.spot?.seatsAvailable?.toString(),
  );
  late String _type = widget.spot?.type.isNotEmpty == true
      ? widget.spot!.type
      : 'COWORKING';
  late String _status = widget.spot?.status.isNotEmpty == true
      ? widget.spot!.status
      : 'AUTO';
  late double? _lat = widget.spot?.lat;
  late double? _lng = widget.spot?.lng;
  bool _saving = false;
  String? _error;

  Future<void> _useMyLocation() async {
    final pos = await currentPosition();
    if (pos == null) {
      if (mounted) showMessage(context, 'Turn on location first', error: true);
      return;
    }
    setState(() {
      _lat = pos.latitude;
      _lng = pos.longitude;
    });
  }

  Future<void> _save() async {
    final body = {
      'name': _name.text.trim(),
      'type': _type,
      'description': _description.text.trim(),
      'address': _address.text.trim(),
      'city': _city.text.trim(),
      'phone': _phone.text.trim(),
      'email': _email.text.trim(),
      'website': _website.text.trim(),
      'openingHours': _hours.text.trim(),
      'amenities': _amenities.text
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList(),
      'status': _status,
      'seatsTotal': int.tryParse(_seatsTotal.text.trim()),
      'seatsAvailable': int.tryParse(_seatsFree.text.trim()),
      if (_lat != null) 'lat': _lat,
      if (_lng != null) 'lng': _lng,
    };
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (widget.spot == null) {
        await api.post('/spots', body);
      } else {
        await api.patch('/spots/${widget.spot!.id}', body);
      }
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            TitleBar(widget.spot == null ? 'Add a spot' : 'Edit spot'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                children: [
                  const FieldLabel('Right now'),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'AUTO', label: Text('Use hours')),
                      ButtonSegment(value: 'OPEN', label: Text('Open')),
                      ButtonSegment(value: 'CLOSED', label: Text('Closed')),
                    ],
                    selected: {_status},
                    onSelectionChanged: (s) =>
                        setState(() => _status = s.first),
                  ),
                  const FieldLabel('Seats (total / free now)'),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _seatsTotal,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(hintText: 'Total'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _seatsFree,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            hintText: 'Free now',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const FieldLabel('Name'),
                  TextField(controller: _name),
                  const FieldLabel('Type'),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final t in const [
                        ('COWORKING', 'Coworking'),
                        ('CAFE', 'Café'),
                        ('LIBRARY', 'Library'),
                      ])
                        ChoicePill(
                          label: t.$2,
                          selected: _type == t.$1,
                          onTap: () => setState(() => _type = t.$1),
                        ),
                    ],
                  ),
                  const FieldLabel('Opening hours'),
                  TextField(
                    controller: _hours,
                    decoration: const InputDecoration(
                      hintText: 'Mo-Fr 09:00-18:00; Sa 10:00-14:00',
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text(
                      'Use this format so the app can show "Open now".',
                      style: TextStyle(color: AppColors.muted, fontSize: 13),
                    ),
                  ),
                  const FieldLabel('Address and city'),
                  TextField(
                    controller: _address,
                    decoration: const InputDecoration(
                      hintText: 'Street and building',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _city,
                    decoration: const InputDecoration(hintText: 'City'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _useMyLocation,
                    icon: const Icon(Icons.my_location),
                    label: Text(
                      _lat == null
                          ? 'Use my current location for the map'
                          : 'Location set (${_lat!.toStringAsFixed(4)}, ${_lng!.toStringAsFixed(4)})',
                    ),
                  ),
                  const FieldLabel('Contact'),
                  TextField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(hintText: 'Phone'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(hintText: 'Email'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _website,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(hintText: 'Website'),
                  ),
                  const FieldLabel('Amenities (separated by commas)'),
                  TextField(
                    controller: _amenities,
                    decoration: const InputDecoration(
                      hintText: 'Wi-Fi, Air conditioning, Meeting rooms',
                    ),
                  ),
                  const FieldLabel('Description'),
                  TextField(controller: _description, maxLines: 4),
                  FieldError(_error),
                ],
              ),
            ),
            Container(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 14),
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Saving…' : 'Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
