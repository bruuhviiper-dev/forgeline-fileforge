import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class BreadcrumbBar extends StatelessWidget {
  final List<String> pathStack;
  final void Function(int index) onSegmentTap;

  const BreadcrumbBar({
    super.key,
    required this.pathStack,
    required this.onSegmentTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final segments = _buildSegments(pathStack);
    if (segments.isEmpty) return const SizedBox.shrink();

    return Container(
      height: 48,
      color: colorScheme.surface,
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  for (int i = 0; i < segments.length; i++) ...[
                    if (i > 0)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(
                          LucideIcons.chevronRight,
                          size: 14,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    Semantics(
                      label: i < segments.length - 1
                          ? 'Navigate to ${segments[i]}'
                          : 'Current folder: ${segments[i]}',
                      button: i < segments.length - 1,
                      child: InkWell(
                        onTap: i < segments.length - 1
                            ? () => onSegmentTap(i)
                            : null,
                        borderRadius: BorderRadius.circular(4),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 12),
                          child: Text(
                            segments[i],
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: i == segments.length - 1
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: i == segments.length - 1
                                  ? colorScheme.onSurface
                                  : colorScheme.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<String> _buildSegments(List<String> stack) {
    return stack.map((path) {
      if (path == '/storage/emulated/0') return 'Internal Storage';
      return path.split('/').last;
    }).toList();
  }
}
