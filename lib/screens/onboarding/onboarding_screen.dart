import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/common/app_state.dart';
import '../../core/theme/app_colors.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _pages = [
    _PageData(
      title: 'Browse everything\nin one place',
      body: 'All your files, folders, documents and media — organized and easy to find, right on your device.',
    ),
    _PageData(
      title: 'Move, copy\nand share',
      body: 'Manage files effortlessly. Rename, organize across folders, and share in seconds.',
    ),
    _PageData(
      title: 'Private by design',
      body: 'No cloud. No account required. Your files stay on your device — always.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final illustrationH = size.height * 0.52;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 8, 8, 0),
                child: TextButton(
                  onPressed: _finish,
                  child: Text('Skip',
                      style: GoogleFonts.inter(
                          color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ),
              ),
            ),
            SizedBox(
              height: illustrationH,
              child: PageView.builder(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                itemCount: _pages.length,
                itemBuilder: (_, i) => _IllustrationPage(pageIndex: i),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _pages.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _page == i ? 22 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: _page == i
                        ? AppColors.forgeTeal
                        : Theme.of(context).colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 20, 32, 0),
                child: Column(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      child: Text(
                        _pages[_page].title,
                        key: ValueKey(_page),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: 28,
                          fontWeight: FontWeight.w600,
                          height: 1.25,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      child: Text(
                        _pages[_page].body,
                        key: ValueKey('b$_page'),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          height: 1.55,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 16, 32, 24),
              child: FilledButton(
                onPressed: _next,
                child: Text(
                  _page == _pages.length - 1 ? 'Get started' : 'Next',
                  style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600, fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _next() {
    if (_page < _pages.length - 1) {
      _controller.nextPage(
          duration: const Duration(milliseconds: 320), curve: Curves.easeInOut);
    } else {
      _finish();
    }
  }

  Future<void> _finish() async {
    await context.read<AppState>().completeOnboarding();
    if (mounted) context.go('/');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class _PageData {
  final String title;
  final String body;
  const _PageData({required this.title, required this.body});
}

class _IllustrationPage extends StatefulWidget {
  final int pageIndex;
  const _IllustrationPage({required this.pageIndex});

  @override
  State<_IllustrationPage> createState() => _IllustrationPageState();
}

class _IllustrationPageState extends State<_IllustrationPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (ctx, _) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return CustomPaint(
          painter: _painters[widget.pageIndex](
            progress: _anim.value,
            isDark: isDark,
          ),
        );
      },
    );
  }

  static final List<
      CustomPainter Function({
    required double progress,
    required bool isDark,
  })> _painters = [
    ({required progress, required isDark}) =>
        _FolderPainter(progress: progress, isDark: isDark),
    ({required progress, required isDark}) =>
        _MovePainter(progress: progress, isDark: isDark),
    ({required progress, required isDark}) =>
        _PrivacyPainter(progress: progress, isDark: isDark),
  ];
}

// Painter 1: Folder with files revealing inside
class _FolderPainter extends CustomPainter {
  final double progress;
  final bool isDark;
  const _FolderPainter({required this.progress, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    final fw = size.width * 0.5;
    final fh = fw * 0.72;
    final fl = cx - fw / 2;
    final ft = cy - fh / 2;

    final folderPaint = Paint()
      ..color = isDark ? const Color(0xFF134E4A) : AppColors.forgeTealLight
      ..style = PaintingStyle.fill;

    // Folder body
    final bodyRRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(fl, ft + fh * 0.14, fw, fh * 0.86),
      bottomLeft: const Radius.circular(10),
      bottomRight: const Radius.circular(10),
      topRight: const Radius.circular(10),
    );
    canvas.drawRRect(bodyRRect, folderPaint);

    // Folder tab
    final tabPaint = Paint()
      ..color = isDark ? AppColors.forgeTealDark : AppColors.forgeTeal
      ..style = PaintingStyle.fill;
    final tabPath = Path()
      ..moveTo(fl, ft + fh * 0.14)
      ..lineTo(fl, ft + fh * 0.04)
      ..quadraticBezierTo(fl, ft, fl + 8, ft)
      ..lineTo(fl + fw * 0.35, ft)
      ..quadraticBezierTo(fl + fw * 0.42, ft, fl + fw * 0.45, ft + fh * 0.14)
      ..close();
    canvas.drawPath(tabPath, tabPaint);

    // Files inside (animated reveal from bottom)
    final filePaint = Paint()
      ..color = isDark
          ? AppColors.forgeTealDarkMode.withValues(alpha: 0.6)
          : AppColors.forgeTeal.withValues(alpha: 0.5)
      ..style = PaintingStyle.fill;

    final fileCount = 3;
    for (int i = 0; i < fileCount; i++) {
      final fileW = fw * 0.28;
      final fileH = fileW * 1.3;
      final spacing = fw * 0.32;
      final fileX = fl + fw * 0.12 + i * spacing - fileW / 2;
      final baseY = ft + fh * 0.25;
      final animOffset = (1 - progress) * fh * 0.2 * (i + 1) / fileCount;
      final fileY = baseY + animOffset;

      final clippedTop = (ft + fh * 0.14).clamp(fileY, fileY + fileH);
      if (clippedTop >= fileY + fileH) continue;

      canvas.save();
      canvas.clipRect(Rect.fromLTWH(fl, ft + fh * 0.14, fw, fh * 0.86));
      final fileRRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(fileX, fileY, fileW, fileH),
        const Radius.circular(4),
      );
      canvas.drawRRect(fileRRect, filePaint);
      canvas.restore();

      // File lines
      final linePaint = Paint()
        ..color = isDark
            ? Colors.white.withValues(alpha: 0.3)
            : Colors.white.withValues(alpha: 0.7)
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(fl, ft + fh * 0.14, fw, fh * 0.86));
      for (int l = 0; l < 3; l++) {
        final ly = fileY + fileH * (0.3 + l * 0.2);
        final lw = fileW * (l == 2 ? 0.5 : 0.7);
        canvas.drawLine(
          Offset(fileX + (fileW - lw) / 2, ly),
          Offset(fileX + (fileW + lw) / 2, ly),
          linePaint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_FolderPainter old) => old.progress != progress;
}

// Painter 2: File moving between folders
class _MovePainter extends CustomPainter {
  final double progress;
  final bool isDark;
  const _MovePainter({required this.progress, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    final folderPaint = Paint()
      ..color = isDark ? const Color(0xFF134E4A) : AppColors.forgeTealLight
      ..style = PaintingStyle.fill;
    final accentPaint = Paint()
      ..color = isDark ? AppColors.forgeTealDark : AppColors.forgeTeal
      ..style = PaintingStyle.fill;

    // Left folder
    _drawFolder(canvas, cx - size.width * 0.26, cy + size.height * 0.06,
        size.width * 0.26, folderPaint, accentPaint);
    // Right folder
    _drawFolder(canvas, cx + size.width * 0.0, cy + size.height * 0.06,
        size.width * 0.26, folderPaint, accentPaint);

    // Animated file moving left → right
    final t = progress;
    final startX = cx - size.width * 0.22;
    final endX = cx + size.width * 0.08;
    final fileX = startX + (endX - startX) * t;
    final arcH = size.height * 0.12;
    final fileY = cy - arcH * math.sin(t * math.pi) - size.height * 0.02;

    final filePaint = Paint()
      ..color = isDark ? AppColors.forgeTealDarkMode : AppColors.forgeTeal
      ..style = PaintingStyle.fill;
    final fileW = size.width * 0.1;
    final fileH = fileW * 1.3;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(fileX, fileY), width: fileW, height: fileH),
        const Radius.circular(4),
      ),
      filePaint,
    );

    // Arrow trail
    final trailPaint = Paint()
      ..color = AppColors.forgeTeal.withValues(alpha: 0.3 * (1 - t))
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    if (t > 0.1) {
      canvas.drawLine(
        Offset(startX, cy),
        Offset(fileX - 8, fileY),
        trailPaint,
      );
    }
  }

  void _drawFolder(Canvas canvas, double x, double y, double fw,
      Paint body, Paint tab) {
    final fh = fw * 0.72;
    final bodyRRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(x, y + fh * 0.14, fw, fh * 0.86),
      bottomLeft: const Radius.circular(8),
      bottomRight: const Radius.circular(8),
      topRight: const Radius.circular(8),
    );
    canvas.drawRRect(bodyRRect, body);
    final tabPath = Path()
      ..moveTo(x, y + fh * 0.14)
      ..lineTo(x, y + fh * 0.04)
      ..quadraticBezierTo(x, y, x + 6, y)
      ..lineTo(x + fw * 0.35, y)
      ..quadraticBezierTo(x + fw * 0.42, y, x + fw * 0.45, y + fh * 0.14)
      ..close();
    canvas.drawPath(tabPath, tab);
  }

  @override
  bool shouldRepaint(_MovePainter old) => old.progress != progress;
}

// Painter 3: Privacy lock
class _PrivacyPainter extends CustomPainter {
  final double progress;
  final bool isDark;
  const _PrivacyPainter({required this.progress, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 - size.height * 0.04;

    final ringRadius = 54.0 + 6.0 * math.sin(progress * math.pi);
    final ringPaint = Paint()
      ..color = AppColors.forgeTeal.withValues(
          alpha: 0.15 + 0.1 * math.sin(progress * math.pi))
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(Offset(cx, cy), ringRadius, ringPaint);

    final circlePaint = Paint()
      ..color = isDark ? const Color(0xFF134E4A) : AppColors.forgeTealLight
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(cx, cy), 48, circlePaint);

    _drawLock(canvas, cx, cy);

    _drawBadge(canvas, cx - 72, cy - 44 + 4 * math.sin(progress * math.pi * 1.3), 'No cloud');
    _drawBadge(canvas, cx + 72, cy + 10 + 4 * math.sin(progress * math.pi * 0.9 + 1), 'Offline');
    _drawBadge(canvas, cx - 60, cy + 54 + 3 * math.sin(progress * math.pi * 1.1 + 2), 'Private');
  }

  void _drawLock(Canvas canvas, double cx, double cy) {
    final shacklePaint = Paint()
      ..color = AppColors.forgeTeal
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final shackleRect =
        Rect.fromCenter(center: Offset(cx, cy - 12), width: 22, height: 20);
    canvas.drawArc(shackleRect, math.pi, math.pi, false, shacklePaint);

    final bodyPaint = Paint()
      ..color = AppColors.forgeTeal
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy + 8), width: 32, height: 24),
        const Radius.circular(5),
      ),
      bodyPaint,
    );

    final holePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.9)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(cx, cy + 7), 4.5, holePaint);
    final kPath = Path()
      ..moveTo(cx - 2, cy + 10)
      ..lineTo(cx + 2, cy + 10)
      ..lineTo(cx + 2, cy + 15)
      ..lineTo(cx - 2, cy + 15)
      ..close();
    canvas.drawPath(kPath, holePaint);
  }

  void _drawBadge(Canvas canvas, double x, double y, String label) {
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    const pad = 8.0;
    final bw = tp.width + pad * 2;
    const bh = 22.0;

    final badgePaint = Paint()
      ..color = AppColors.forgeTeal
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, y), width: bw, height: bh),
        const Radius.circular(11),
      ),
      badgePaint,
    );
    tp.paint(canvas, Offset(x - tp.width / 2, y - tp.height / 2));
  }

  @override
  bool shouldRepaint(_PrivacyPainter old) => old.progress != progress;
}
