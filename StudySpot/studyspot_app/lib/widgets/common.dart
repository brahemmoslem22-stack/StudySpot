import 'package:material_ui/material_ui.dart';

import '../api/api.dart';
import '../theme.dart';

/// White rounded card with a light border, like in the design.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Small colored label: "Prépa MP", "Year 2", "Pending"...
class Pill extends StatelessWidget {
  const Pill(
    this.text, {
    super.key,
    this.background = AppColors.blueLight,
    this.foreground = AppColors.ink,
    this.bold = false,
  });
  final String text;
  final Color background;
  final Color foreground;
  final bool bold;

  factory Pill.specialty(String t) =>
      Pill(t, background: AppColors.blueLight, foreground: AppColors.ink);
  factory Pill.level(String t) =>
      Pill(t, background: AppColors.sunLight, foreground: AppColors.sunDark);
  factory Pill.match(int score) => Pill(
    '$score%',
    background: AppColors.teal,
    foreground: AppColors.ink,
    bold: true,
  );

  /// PENDING / ACCEPTED / DECLINED / CHECKING / APPROVED / REJECTED
  factory Pill.status(String status) {
    switch (status) {
      case 'ACCEPTED':
      case 'APPROVED':
        return Pill(
          status == 'ACCEPTED' ? 'Accepted' : 'Approved',
          background: AppColors.teal,
          bold: true,
        );
      case 'DECLINED':
      case 'REJECTED':
        return Pill(
          status == 'DECLINED' ? 'Declined' : 'Rejected',
          background: AppColors.coral,
          bold: true,
        );
      case 'CHECKING':
        return const Pill('Checking…', background: AppColors.sun, bold: true);
      default:
        return const Pill('Pending', background: AppColors.sun, bold: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: foreground,
          fontSize: 13,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
        ),
      ),
    );
  }
}

String initialsOf(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) {
    return parts.first
        .substring(0, parts.first.length >= 2 ? 2 : 1)
        .toUpperCase();
  }
  return (parts[0][0] + parts[1][0]).toUpperCase();
}

/// Rounded square (groups) or circle (people) with initials.
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar(
    this.name, {
    super.key,
    this.size = 64,
    this.circle = false,
    this.color,
  });
  final String name;
  final double size;
  final bool circle;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final bg = color ?? AppColors.forName(name);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(size * 0.28),
      ),
      child: Text(
        initialsOf(name),
        style: TextStyle(
          color: AppColors.onAvatar(bg),
          fontWeight: FontWeight.w700,
          fontSize: size * 0.32,
        ),
      ),
    );
  }
}

/// Pill-shaped choice used in filters and forms. Selected = dark ink.
class ChoicePill extends StatelessWidget {
  const ChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.round = false,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool round; // round = small circle (e.g. 4 / 8 / 12)

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.ink : AppColors.white,
      shape: round
          ? CircleBorder(
              side: BorderSide(
                color: selected ? AppColors.ink : AppColors.border,
              ),
            )
          : StadiumBorder(
              side: BorderSide(
                color: selected ? AppColors.ink : AppColors.border,
              ),
            ),
      child: InkWell(
        customBorder: round ? const CircleBorder() : const StadiumBorder(),
        onTap: onTap,
        child: Container(
          constraints: round
              ? const BoxConstraints.tightFor(width: 48, height: 48)
              : null,
          alignment: Alignment.center,
          padding: round
              ? EdgeInsets.zero
              : const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? AppColors.white : AppColors.ink,
              fontWeight: FontWeight.w500,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }
}

/// Bold label above a form field.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 8),
    child: Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
    ),
  );
}

/// Red error line with an icon, shown under a field.
class FieldError extends StatelessWidget {
  const FieldError(this.text, {super.key});
  final String? text;
  @override
  Widget build(BuildContext context) {
    if (text == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          const Icon(Icons.error_outline, size: 18, color: AppColors.errorText),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text!,
              style: const TextStyle(
                color: AppColors.errorText,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small square back button used at the top of screens.
class BackSquare extends StatelessWidget {
  const BackSquare({super.key, this.onDark = false});
  final bool onDark;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: onDark ? Colors.white.withValues(alpha: 0.18) : AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: onDark
            ? BorderSide.none
            : const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).maybePop(),
        child: SizedBox(
          width: 52,
          height: 52,
          child: Icon(
            Icons.chevron_left,
            color: onDark ? Colors.white : AppColors.ink,
          ),
        ),
      ),
    );
  }
}

/// Screen title row: [back] Title [action]
class TitleBar extends StatelessWidget {
  const TitleBar(this.title, {super.key, this.action, this.showBack = true});
  final String title;
  final Widget? action;
  final bool showBack;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Row(
        children: [
          if (showBack) const BackSquare() else const SizedBox(width: 52),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
          ),
          SizedBox(width: 52, child: action),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: AppColors.blue),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

/// Loads data with [load] and shows loading / error / content. Pull down to refresh.
class Loader<T> extends StatefulWidget {
  const Loader({super.key, required this.load, required this.builder});
  final Future<T> Function() load;
  final Widget Function(
    BuildContext context,
    T data,
    Future<void> Function() reload,
  )
  builder;

  @override
  State<Loader<T>> createState() => LoaderState<T>();
}

class LoaderState<T> extends State<Loader<T>> {
  late Future<T> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.load();
  }

  Future<void> reload() async {
    final f = widget.load();
    setState(() => _future = f);
    try {
      await f;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return EmptyState(
            icon: Icons.cloud_off,
            title: 'Could not load',
            message: snap.error.toString(),
            action: OutlinedButton(
              onPressed: reload,
              child: const Text('Try again'),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: reload,
          child: widget.builder(context, snap.data as T, reload),
        );
      },
    );
  }
}

void showMessage(BuildContext context, String text, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(text),
      backgroundColor: error ? AppColors.errorText : AppColors.ink,
    ),
  );
}

/// Runs an API call and shows its error in a snackbar. Returns true when it worked.
Future<bool> tryApi(BuildContext context, Future<void> Function() call) async {
  try {
    await call();
    return true;
  } on ApiException catch (e) {
    if (context.mounted) showMessage(context, e.message, error: true);
    return false;
  }
}

const weekDays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

/// "Mon & Thu, 6 PM – 8 PM"
String scheduleText(List<int> days, String start, String end) {
  final d = days.map((i) => weekDays[i]).toList();
  final dayText = d.length <= 2
      ? d.join(' & ')
      : '${d.sublist(0, d.length - 1).join(', ')} & ${d.last}';
  return '$dayText, ${timeText(start)} – ${timeText(end)}';
}

String timeText(String hhmm) {
  final parts = hhmm.split(':');
  if (parts.length != 2) return hhmm;
  final h = int.tryParse(parts[0]) ?? 0;
  final m = parts[1];
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return m == '00'
      ? '$h12 ${h < 12 ? 'AM' : 'PM'}'
      : '$h12:$m ${h < 12 ? 'AM' : 'PM'}';
}

/// "today, 5 PM", "tomorrow, 10 AM", "in 3 days"
String relativeDay(DateTime when) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(when.year, when.month, when.day);
  final diff = day.difference(today).inDays;
  final hh =
      '${when.hour.toString().padLeft(2, '0')}:${when.minute.toString().padLeft(2, '0')}';
  if (diff == 0) return 'today, ${timeText(hh)}';
  if (diff == 1) return 'tomorrow, ${timeText(hh)}';
  return 'in $diff days';
}

String fileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
}
