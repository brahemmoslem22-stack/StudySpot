import 'package:material_ui/material_ui.dart';

import '../../api/api.dart';
import '../../models/models.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

/// Step 1: choose where to receive the code. Step 2: type the code.
class ClaimSpotScreen extends StatefulWidget {
  const ClaimSpotScreen({super.key, required this.spot});
  final Spot spot;
  @override
  State<ClaimSpotScreen> createState() => _ClaimSpotScreenState();
}

class _ClaimSpotScreenState extends State<ClaimSpotScreen> {
  final _code = TextEditingController();
  String? _sentTo;
  bool _loading = false;
  String? _error;

  Future<void> _send(ClaimChannel c) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await api.post('/spots/${widget.spot.id}/claim', {
        'channel': c.channel,
      });
      setState(() => _sentTo = res['destination'] as String);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _verify() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await api.post('/spots/${widget.spot.id}/claim/verify', {
        'code': _code.text.trim(),
      });
      if (!mounted) return;
      showMessage(
        context,
        '${widget.spot.name} is now yours. You can update it any time.',
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          children: [
            const TitleBar('Claim your spot'),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    widget.spot.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'To prove this is your business, we send a 6-digit code to the contact we found for it online. Only the real owner can read it.',
                    style: TextStyle(color: AppColors.muted, height: 1.4),
                  ),
                  const SizedBox(height: 20),
                  if (_sentTo == null)
                    for (final c in widget.spot.claimChannels)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: AppCard(
                          onTap: _loading ? null : () => _send(c),
                          child: Row(
                            children: [
                              Icon(
                                c.channel == 'EMAIL'
                                    ? Icons.mail_outline
                                    : Icons.sms_outlined,
                                color: AppColors.blue,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      c.channel == 'EMAIL'
                                          ? 'Send by email'
                                          : 'Send by SMS',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      c.destination,
                                      style: const TextStyle(
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
                        ),
                      )
                  else ...[
                    Text(
                      'We sent a code to $_sentTo.',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const FieldLabel('Code'),
                    TextField(
                      controller: _code,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      style: const TextStyle(
                        fontSize: 24,
                        letterSpacing: 8,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: const InputDecoration(
                        hintText: '000000',
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _loading ? null : _verify,
                      child: const Text('Confirm'),
                    ),
                    TextButton(
                      onPressed: _loading
                          ? null
                          : () => setState(() => _sentTo = null),
                      child: const Text('Send a new code'),
                    ),
                  ],
                  FieldError(_error),
                  const SizedBox(height: 20),
                  const Text(
                    'No access to this email or phone? The spot stays unclaimed. You can still add your business as a new spot.',
                    style: TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
