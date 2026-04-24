import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import '../models/media_item.dart';

class GalleryGrid extends StatefulWidget {
  final List<MediaItem> mediaItems;
  final int columns;
  final Function(MediaItem) onItemTap;
  final Function(MediaItem) onItemLongPress;
  final List<MediaItem> selectedItems;
  final bool isSelectionMode;
  final bool isPinterestView;
  final Key? storageKey;

  const GalleryGrid({
    super.key,
    required this.mediaItems,
    required this.columns,
    required this.onItemTap,
    required this.onItemLongPress,
    this.selectedItems = const [],
    this.isSelectionMode = false,
    this.isPinterestView = false,
    this.storageKey,
  });

  @override
  State<GalleryGrid> createState() => _GalleryGridState();
}

class _GalleryGridState extends State<GalleryGrid> {
  final Set<String> _invalidItemIds = {};

  void _markItemInvalid(String id) {
    if (!_invalidItemIds.contains(id)) {
      setState(() {
        _invalidItemIds.add(id);
      });
    }
  }

  List<MediaItem> get _visibleItems {
    return widget.mediaItems.where((item) {
      if (_invalidItemIds.contains(item.id)) return false;
      if (item.filePath.isEmpty) return false;
      if (!File(item.filePath).existsSync()) return false;
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final visibleItems = kIsWeb ? widget.mediaItems : _visibleItems;

    if (visibleItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.photo_library_outlined,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No hay medios disponibles',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    if (widget.isPinterestView) {
      return MasonryGridView.builder(
        key: widget.storageKey,
        padding: const EdgeInsets.all(2),
        gridDelegate: SliverSimpleGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: widget.columns,
        ),
        mainAxisSpacing: 2,
        crossAxisSpacing: 2,
        itemCount: visibleItems.length,
        itemBuilder: (context, index) => _buildGridItem(context, visibleItems[index], _markItemInvalid),
      );
    }

    return GridView.builder(
      key: widget.storageKey,
      padding: const EdgeInsets.all(2),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: widget.columns,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
        childAspectRatio: 1,
      ),
      itemCount: visibleItems.length,
      itemBuilder: (context, index) => _buildGridItem(context, visibleItems[index], _markItemInvalid),
    );
  }

  Widget _buildGridItem(BuildContext context, MediaItem item, Function(String) onInvalid) {
    final isSelected = widget.selectedItems.contains(item);

    return KeyedSubtree(
      key: ValueKey(item.id),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
          final maxWidth = constraints.maxWidth.isFinite ? constraints.maxWidth : 0.0;
          final maxHeight = constraints.maxHeight.isFinite ? constraints.maxHeight : 0.0;

          final cacheWidth = maxWidth > 0 ? (maxWidth * devicePixelRatio).round() : null;
          final cacheHeight = maxHeight > 0 ? (maxHeight * devicePixelRatio).round() : null;

          return GestureDetector(
            onTap: () => widget.onItemTap(item),
            onLongPress: () => widget.onItemLongPress(item),
            child: Stack(
              fit: widget.isPinterestView ? StackFit.loose : StackFit.expand,
              children: [
                _buildThumbnail(
                  item,
                  onInvalid: onInvalid,
                  cacheWidth: cacheWidth,
                  cacheHeight: widget.isPinterestView ? cacheHeight : cacheWidth,
                ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: _buildTypeIndicator(item),
                ),
                if (widget.isSelectionMode)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.blue.withOpacity(0.3)
                            : Colors.black.withOpacity(0.2),
                      ),
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: isSelected ? Colors.blue : Colors.white.withOpacity(0.5),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected ? Colors.blue : Colors.white,
                                width: 2,
                              ),
                            ),
                            child: isSelected
                                ? const Icon(
                                    Icons.check,
                                    size: 16,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildThumbnail(
    MediaItem item, {
    required Function(String) onInvalid,
    required int? cacheWidth,
    required int? cacheHeight,
  }) {
    // Verificar si es web
    if (kIsWeb) {
      return Container(
        color: Colors.grey[300],
        child: const Icon(Icons.web, size: 40, color: Colors.grey),
      );
    }

    // Solo funciona en móvil
    try {
      final file = File(item.filePath);

      // Verificación adicional: si el archivo no existe, no renderizar
      if (!file.existsSync()) {
        WidgetsBinding.instance.addPostFrameCallback((_) => onInvalid(item.id));
        return const SizedBox.shrink();
      }

      switch (item.mediaType) {
        case MediaType.image:
          return Image.file(
            file,
            fit: BoxFit.cover,
            cacheWidth: cacheWidth,
            cacheHeight: cacheHeight,
            filterQuality: FilterQuality.low,
            gaplessPlayback: true,
            errorBuilder: (context, error, stackTrace) {
              WidgetsBinding.instance.addPostFrameCallback((_) => onInvalid(item.id));
              return const SizedBox.shrink();
            },
          );
        case MediaType.video:
          return Stack(
            fit: StackFit.expand,
            children: [
              Image.file(
                file,
                fit: BoxFit.cover,
                cacheWidth: cacheWidth,
                cacheHeight: cacheHeight,
                filterQuality: FilterQuality.low,
                gaplessPlayback: true,
                errorBuilder: (context, error, stackTrace) {
                  WidgetsBinding.instance.addPostFrameCallback((_) => onInvalid(item.id));
                  return const SizedBox.shrink();
                },
              ),
              const Center(
                child: Icon(
                  Icons.play_circle_outline,
                  color: Colors.white,
                  size: 40,
                ),
              ),
            ],
          );
        case MediaType.pdf:
          return Container(
            color: Colors.grey[300],
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.picture_as_pdf,
                  size: 40,
                  color: Colors.red,
                ),
              ],
            ),
          );
        case MediaType.document:
          return Container(
            color: Colors.grey[300],
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _getDocumentIcon(item),
                  size: 40,
                  color: _getDocumentIconColor(item),
                ),
                const SizedBox(height: 4),
                Text(
                  item.extension.toUpperCase(),
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                  maxLines: 1,
                ),
              ],
            ),
          );
      }
    } catch (e) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onInvalid(item.id));
      return const SizedBox.shrink();
    }
  }

  IconData _getDocumentIcon(MediaItem item) {
    switch (item.extension) {
      case '.doc':
      case '.docx':
        return Icons.description;
      case '.xls':
      case '.xlsx':
      case '.csv':
        return Icons.table_chart;
      case '.ppt':
      case '.pptx':
        return Icons.slideshow;
      case '.txt':
        return Icons.notes;
      default:
        return Icons.insert_drive_file;
    }
  }

  Color _getDocumentIconColor(MediaItem item) {
    switch (item.extension) {
      case '.doc':
      case '.docx':
        return Colors.blue;
      case '.xls':
      case '.xlsx':
      case '.csv':
        return Colors.green;
      case '.ppt':
      case '.pptx':
        return Colors.orange;
      case '.txt':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  Widget _buildTypeIndicator(MediaItem item) {
    switch (item.mediaType) {
      case MediaType.video:
        return Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.6),
            borderRadius: BorderRadius.circular(4),
          ),
          child: const Icon(
            Icons.videocam,
            size: 16,
            color: Colors.white,
          ),
        );
      case MediaType.pdf:
        return Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.6),
            borderRadius: BorderRadius.circular(4),
          ),
          child: const Icon(
            Icons.picture_as_pdf,
            size: 16,
            color: Colors.white,
          ),
        );
      case MediaType.document:
        return Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.6),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Icon(
            _getDocumentIcon(item),
            size: 16,
            color: Colors.white,
          ),
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
