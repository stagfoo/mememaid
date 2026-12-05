import 'dart:io';

import 'package:flutter/material.dart';

import '../model/sort_plan.dart';

/// The grid of destination folders. Each tile is a [DragTarget] for an image
/// dragged off the filmstrip, and shows what's already queued for it.
class FolderGrid extends StatelessWidget {
  const FolderGrid({
    super.key,
    required this.folders,
    this.favorites = const [],
    this.rootName,
    required this.plan,
    required this.onDrop,
    required this.onOpen,
    required this.onAssignFocused,
    required this.onCreate,
  });

  /// Subfolders of the folder being sorted.
  final List<FolderEntry> folders;

  /// Favourite folders, shown first whichever folder is open. They can live
  /// anywhere on the device. A favourite that is also a subfolder belongs here
  /// and not in [folders], so it is never on screen twice.
  final List<FolderEntry> favorites;

  /// The folder being sorted, for the heading over [folders]. Headings only
  /// appear when there are favourites to tell apart from it.
  final String? rootName;

  final SortPlan plan;
  final void Function(ImageEntry image, FolderEntry folder) onDrop;

  /// Long-pressing a tile opens its sheet: the queue, so images can be taken
  /// back out (the only way to undo a misdrop you've scrolled past), and the
  /// favourite toggle.
  ///
  /// Was the tap, until tapping became the way to file the focused image. Of
  /// the two, filing is the one done hundreds of times in a sitting and opening
  /// a queue is the one done when something has gone wrong, so filing gets the
  /// cheaper gesture.
  final ValueChanged<FolderEntry> onOpen;

  /// Files the focused image into this folder. Null when nothing is focused —
  /// an empty strip, or every image already filed — and the tile then has no
  /// tap at all rather than a tap that silently does nothing.
  final void Function(FolderEntry folder)? onAssignFocused;

  final VoidCallback onCreate;

  /// Tiles stay about thumb-sized however wide the screen is: three across on
  /// a phone, and more columns rather than bigger tiles on a tablet.
  static SliverGridDelegate _delegate(double width) =>
      SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: width >= 600 ? 168 : 150,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.92,
      );

  Widget _tile(FolderEntry folder, {required bool favorite}) => _FolderTile(
    folder: folder,
    favorite: favorite,
    queued: plan.imagesFor(folder.path),
    onDrop: (image) => onDrop(image, folder),
    onTap: onAssignFocused == null ? null : () => onAssignFocused!(folder),
    onLongPress: () => onOpen(folder),
  );

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final delegate = _delegate(constraints.maxWidth);
        final headings = favorites.isNotEmpty;
        return CustomScrollView(
          slivers: [
            if (headings) ...[
              const _Heading(icon: Icons.star_rounded, label: 'Favourites'),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverGrid.builder(
                  gridDelegate: delegate,
                  itemCount: favorites.length,
                  itemBuilder: (context, i) =>
                      _tile(favorites[i], favorite: true),
                ),
              ),
              _Heading(
                icon: Icons.folder_outlined,
                label: rootName == null ? 'Here' : 'In $rootName',
              ),
            ],
            SliverPadding(
              padding: EdgeInsets.fromLTRB(16, headings ? 0 : 4, 16, 12),
              sliver: SliverGrid.builder(
                gridDelegate: delegate,
                itemCount: folders.length + 1,
                itemBuilder: (context, index) {
                  if (index == folders.length) {
                    return _NewFolderTile(onTap: onCreate);
                  }
                  return _tile(folders[index], favorite: false);
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 8),
        child: Row(
          children: [
            Icon(icon, size: 14, color: Colors.white38),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  letterSpacing: 0.4,
                  fontWeight: FontWeight.w600,
                  color: Colors.white38,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FolderTile extends StatelessWidget {
  const _FolderTile({
    required this.folder,
    required this.favorite,
    required this.queued,
    required this.onDrop,
    required this.onTap,
    required this.onLongPress,
  });

  final FolderEntry folder;
  final bool favorite;
  final List<String> queued;
  final ValueChanged<ImageEntry> onDrop;

  /// Null when there is nothing focused to file.
  final VoidCallback? onTap;

  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return DragTarget<ImageEntry>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) => onDrop(details.data),
      builder: (context, candidates, _) {
        final hovering = candidates.isNotEmpty;
        return AnimatedScale(
          scale: hovering ? 1.06 : 1.0,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: hovering
                  ? scheme.primary.withValues(alpha: 0.18)
                  : const Color(0xFF171B1E),
              border: Border.all(
                color: hovering
                    ? scheme.primary
                    : (queued.isNotEmpty
                          ? scheme.primary.withValues(alpha: 0.5)
                          : Colors.white10),
                width: hovering ? 2.5 : 1.5,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                onLongPress: onLongPress,
                child: Stack(
                  children: [
                    if (favorite)
                      const Positioned(
                        top: 6,
                        right: 6,
                        child: Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: Color(0xFFFFC857),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: queued.isEmpty
                                ? Icon(
                                    Icons.folder_outlined,
                                    size: 34,
                                    color: hovering
                                        ? scheme.primary
                                        : Colors.white24,
                                  )
                                : _QueuedStack(paths: queued),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            folder.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            queued.isEmpty
                                ? '${folder.imageCount}'
                                : '${folder.imageCount} +${queued.length}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              color: queued.isEmpty
                                  ? Colors.white38
                                  : scheme.primary,
                              fontWeight: queued.isEmpty
                                  ? FontWeight.normal
                                  : FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A fanned stack of the last few images queued for a folder, so a tile that's
/// been dropped on reads as full at a glance.
class _QueuedStack extends StatelessWidget {
  const _QueuedStack({required this.paths});

  final List<String> paths;

  @override
  Widget build(BuildContext context) {
    final shown = paths.length <= 3 ? paths : paths.sublist(paths.length - 3);
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.biggest.shortestSide * 0.88;
        return Stack(
          alignment: Alignment.center,
          children: [
            for (var i = 0; i < shown.length; i++)
              Transform.rotate(
                angle: (i - (shown.length - 1) / 2) * 0.16,
                child: Container(
                  width: side,
                  height: side,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.white24),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.file(
                    File(shown[i]),
                    fit: BoxFit.cover,
                    cacheWidth: 160,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) =>
                        const ColoredBox(color: Color(0xFF22282B)),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _NewFolderTile extends StatelessWidget {
  const _NewFolderTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12, style: BorderStyle.solid),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: const Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.create_new_folder_outlined,
                size: 28,
                color: Colors.white38,
              ),
              SizedBox(height: 6),
              Text(
                'New folder',
                style: TextStyle(fontSize: 11, color: Colors.white38),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
