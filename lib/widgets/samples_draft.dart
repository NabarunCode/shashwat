// DRAFT SAMPLES ONLY (11 Dec 2026). Not for merge: renders proposals for
// the daily reminder, the share card and the wheel motion so Nabarun can
// pick before anything is built for real. Off unless a sample test sets
// [showDraftSamples].
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

bool showDraftSamples = false;

String _lang(BuildContext context) =>
    Localizations.localeOf(context).languageCode;

const _reminderText = {
  'en': (
    label: 'Daily reminder',
    title: 'Remind me once a day',
    hint: "Today's verse arrives as a notification.",
    time: 'Time',
    at: '7:30 AM',
    rule:
        'If you skip 3 days, it comes every other day. After 7 days, it stops.',
  ),
  'bn': (
    label: 'রোজের রিমাইন্ডার',
    title: 'দিনে একবার মনে করিয়ে দিন',
    hint: 'আজকের শ্লোক নোটিফিকেশনে আসবে।',
    time: 'সময়',
    at: 'সকাল ৭:৩০',
    rule: '৩ দিন না খুললে একদিন অন্তর আসবে, ৭ দিন পরে থেমে যাবে।',
  ),
};

/// Settings section: one switch, one time row, one plain line on back-off.
class ReminderSettingsDraft extends StatelessWidget {
  const ReminderSettingsDraft({super.key});

  @override
  Widget build(BuildContext context) {
    final t = _reminderText[_lang(context)] ?? _reminderText['en']!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t.label, style: TextStyle(fontSize: 15, color: Palette.muted)),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(t.title),
          subtitle: Text(t.hint, style: TextStyle(color: Palette.muted)),
          value: true,
          onChanged: (_) {},
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          minTileHeight: 56,
          leading: Icon(Icons.schedule, color: Palette.teal),
          title: Text(t.time, style: const TextStyle(fontSize: 16)),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                t.at,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Palette.teal,
                ),
              ),
              Icon(Icons.chevron_right, color: Palette.teal),
            ],
          ),
          onTap: () {},
        ),
        Text(
          t.rule,
          style: TextStyle(fontSize: 14, height: 1.35, color: Palette.muted),
        ),
      ],
    );
  }
}

/// Share icon beside the star, same size and colour as the star.
class ShareVerseButtonDraft extends StatelessWidget {
  const ShareVerseButtonDraft({super.key, this.size = 30});
  final double size;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: _lang(context) == 'bn' ? 'শেয়ার করুন' : 'Share',
    onPressed: () {},
    icon: Icon(Icons.share_outlined, size: size - 4, color: Palette.muted),
  );
}

/// The picture that goes to WhatsApp: 1080 x 1350 (4:5) at pixel ratio 2.
class ShareCardDraft extends StatelessWidget {
  const ShareCardDraft({
    super.key,
    required this.number,
    required this.meaning,
    required this.sanskrit,
    required this.picture,
    required this.footer,
    required this.sub,
    required this.logo,
  });
  final String number, meaning, sanskrit, picture, footer, sub;
  final Widget logo;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 540,
    child: ColoredBox(
      color: const Color(0xFF071C1F),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 28, 28, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: 2,
                child: Image.asset(picture, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              number,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: Color(0xFFF5A83A),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              meaning,
              style: const TextStyle(
                fontSize: 27,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: Color(0xFFFFFFFF),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              sanskrit,
              style: const TextStyle(
                fontFamily: 'Gotu',
                fontSize: 16,
                height: 1.6,
                color: Color(0xFFC9DCDB),
              ),
            ),
            const SizedBox(height: 24),
            Container(height: 1, color: const Color(0xFF2F5C62)),
            const SizedBox(height: 12),
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox.square(dimension: 30, child: logo),
                ),
                const SizedBox(width: 8),
                Text(
                  footer,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF63C6CB),
                  ),
                ),
                const Spacer(),
                Text(
                  sub,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF9DB5B5),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

/// A mock of the Android notification shade (Android draws the real one).
class NotificationMockDraft extends StatelessWidget {
  const NotificationMockDraft({
    super.key,
    required this.title,
    required this.body,
    required this.action,
    required this.logo,
  });
  final String title, body, action;
  final Widget logo;

  @override
  Widget build(BuildContext context) => Container(
    width: 390,
    padding: const EdgeInsets.fromLTRB(12, 18, 12, 18),
    color: const Color(0xFF1B1F22),
    child: Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF2B3134),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipOval(child: SizedBox.square(dimension: 28, child: logo)),
              const SizedBox(width: 10),
              const Text(
                'Shashwat · 7:30',
                style: TextStyle(fontSize: 13, color: Color(0xFFB9C2C4)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFFF1F4F4),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              height: 1.35,
              color: Color(0xFFD5DCDD),
            ),
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: () {},
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 36),
              alignment: Alignment.centerLeft,
              foregroundColor: const Color(0xFF8FD3D7),
            ),
            child: Text(action),
          ),
        ],
      ),
    ),
  );
}

/// The wheel with one spoke drawing itself (t 0 to 1): the spoke grows out
/// from the hub in saffron, then the outer ring gives one soft glow.
class WheelDrawDraft extends StatelessWidget {
  const WheelDrawDraft({
    super.key,
    required this.finished,
    required this.drawing,
    required this.t,
    this.size = 240,
  });
  final Set<int> finished;
  final int drawing;
  final double t;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _DrawPainter(finished, drawing, t),
  );
}

class _DrawPainter extends CustomPainter {
  _DrawPainter(this.finished, this.drawing, this.t);
  final Set<int> finished;
  final int drawing;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    const c = Offset(50, 50);
    final grow = Curves.easeInOutCubic.transform((t / 0.65).clamp(0.0, 1.0));
    final glow = t < 0.6 ? 0.0 : math.sin(((t - 0.6) / 0.4) * math.pi);
    final p = Paint()..style = PaintingStyle.stroke;
    canvas.drawCircle(
      c,
      46,
      p
        ..color = Color.lerp(Palette.saffron, const Color(0xFFFFD58A), glow)!
        ..strokeWidth = 4 + 2 * glow,
    );
    canvas.drawCircle(
      c,
      40,
      p
        ..color = Palette.teal
        ..strokeWidth = 1.5,
    );
    p
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 18; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / 18;
      final dir = Offset(math.cos(a), math.sin(a));
      final ch = i + 1;
      p.color = Palette.line;
      canvas.drawLine(c + dir * 12, c + dir * 38, p);
      if (finished.contains(ch)) {
        p.color = Palette.saffron;
        canvas.drawLine(c + dir * 12, c + dir * 38, p);
      } else if (ch == drawing) {
        // Starts as the teal part already read; saffron fills out over it.
        p.color = Palette.teal;
        canvas.drawLine(c + dir * 14, c + dir * (14 + 24 * 0.6), p);
        if (grow > 0) {
          p.color = Palette.saffron;
          canvas.drawLine(c + dir * 12, c + dir * (12 + 26 * grow), p);
        }
      }
    }
    canvas.drawCircle(c, 11, Paint()..color = Palette.ground);
    canvas.drawCircle(
      c,
      11,
      p
        ..color = Palette.teal
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(_DrawPainter old) => old.t != t;
}
