import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../data/models/file_item.dart';
import '../../../data/services/storage_service.dart';

class FileTile extends StatelessWidget {
  final FileItem item;
  final bool selected;
  final bool isSelecting;
  final bool isCut;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onMenuTap;

  const FileTile({
    super.key,
    required this.item,
    required this.selected,
    required this.isSelecting,
    this.isCut = false,
    required this.onTap,
    required this.onLongPress,
    required this.onMenuTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Opacity(
      opacity: isCut ? 0.4 : 1.0,
      child: ListTile(
      selected: selected,
      selectedTileColor: colorScheme.primaryContainer.withValues(alpha: 0.3),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: _LeadingIcon(item: item, selected: selected, isSelecting: isSelecting),
      title: Text(
        item.name,
        style: GoogleFonts.inter(
          fontWeight: FontWeight.w500,
          fontSize: 14,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: _buildSubtitle(theme),
      trailing: isSelecting
          ? null
          : IconButton(
              icon: const Icon(LucideIcons.ellipsis, size: 18),
              tooltip: 'More options',
              onPressed: onMenuTap,
              color: colorScheme.onSurfaceVariant,
            ),
      onTap: onTap,
      onLongPress: onLongPress,
      ),
    );
  }

  Widget? _buildSubtitle(ThemeData theme) {
    if (item.isDirectory) return null;
    final parts = <String>[item.formattedSize];
    return Text(
      parts.join(' · '),
      style: GoogleFonts.inter(
        fontSize: 12,
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _LeadingIcon extends StatelessWidget {
  final FileItem item;
  final bool selected;
  final bool isSelecting;

  const _LeadingIcon({
    required this.item,
    required this.selected,
    required this.isSelecting,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (isSelecting) {
      return Semantics(
        checked: selected,
        label: selected ? 'Selected' : 'Not selected',
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: selected
                ? colorScheme.primary
                : colorScheme.surfaceContainerHighest,
            shape: BoxShape.circle,
          ),
          child: Icon(
            selected ? LucideIcons.check : LucideIcons.circle,
            size: 20,
            color: selected ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    final bgColor = item.isDirectory
        ? colorScheme.primaryContainer
        : colorScheme.surfaceContainerHighest;
    final iconColor = item.isDirectory
        ? colorScheme.onPrimaryContainer
        : colorScheme.onSurfaceVariant;
    final icon = item.isDirectory
        ? LucideIcons.folder
        : StorageService.iconForExtension(item.extension);

    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, size: 20, color: iconColor),
    );
  }
}
