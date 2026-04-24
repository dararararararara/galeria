import 'dart:io';
import 'package:flutter/material.dart';
import 'package:photo_view/photo_view.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/media_item.dart';
import '../providers/gallery_provider.dart';

class PhotoViewerScreen extends StatefulWidget {
  final MediaItem mediaItem;
  final List<MediaItem> Function(GalleryProvider provider)? itemsBuilder;

  const PhotoViewerScreen({
    super.key,
    required this.mediaItem,
    this.itemsBuilder,
  });

  @override
  State<PhotoViewerScreen> createState() => _PhotoViewerScreenState();
}

class _PhotoViewerScreenState extends State<PhotoViewerScreen> {
  late PageController _pageController;
  int _currentIndex = 0;
  List<MediaItem> _images = [];
  String? _currentImageId;

  @override
  void initState() {
    super.initState();
    _loadImages();
    _pageController = PageController(initialPage: _currentIndex);
  }

  void _loadImages() {
    final provider = context.read<GalleryProvider>();
    _images = (widget.itemsBuilder?.call(provider)) ?? provider.images;
    _currentIndex = _images.indexWhere((img) => img.id == widget.mediaItem.id);
    if (_currentIndex == -1) _currentIndex = 0;
    if (_images.isNotEmpty) {
      _currentImageId = _images[_currentIndex].id;
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GalleryProvider>();
    _images = (widget.itemsBuilder?.call(provider)) ?? provider.images;
    if (_images.isEmpty) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Icon(
            Icons.broken_image,
            color: Colors.white,
            size: 50,
          ),
        ),
      );
    }

    if (_currentImageId != null) {
      final idx = _images.indexWhere((img) => img.id == _currentImageId);
      if (idx != -1 && idx != _currentIndex) {
        _currentIndex = idx;
      }
    }

    if (_currentIndex < 0) _currentIndex = 0;
    if (_currentIndex >= _images.length) _currentIndex = _images.length - 1;

    final currentImage = _images[_currentIndex];

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () async {
              final path = currentImage.filePath;
              await SharePlus.instance.share(
                ShareParams(files: [XFile(path)]),
              );
            },
          ),
          IconButton(
            icon: Icon(
              currentImage.isFavorite
                  ? Icons.favorite
                  : Icons.favorite_border,
            ),
            onPressed: () {
              context.read<GalleryProvider>().toggleFavorite(currentImage);
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'favorite',
                child: Row(
                  children: [
                    Icon(Icons.favorite),
                    SizedBox(width: 8),
                    Text('Agregar a favoritos'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'vault',
                child: Row(
                  children: [
                    Icon(Icons.lock),
                    SizedBox(width: 8),
                    Text('Mover a bóveda'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'trash',
                child: Row(
                  children: [
                    Icon(Icons.delete),
                    SizedBox(width: 8),
                    Text('Mover a papelera'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'details',
                child: Row(
                  children: [
                    const Icon(Icons.info),
                    const SizedBox(width: 8),
                    Text('Detalles'),
                  ],
                ),
              ),
            ],
            onSelected: (value) {
              _handleAction(value);
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() {
                _currentIndex = index;
                _currentImageId = _images[index].id;
              });
            },
            itemCount: _images.length,
            itemBuilder: (context, index) {
              final image = _images[index];
              return PhotoView(
                imageProvider: FileImage(File(image.filePath)),
                minScale: PhotoViewComputedScale.contained,
                maxScale: PhotoViewComputedScale.covered * 2,
                heroAttributes: PhotoViewHeroAttributes(tag: image.id),
                loadingBuilder: (context, event) {
                  return Center(
                    child: CircularProgressIndicator(
                      value: event == null
                          ? null
                          : event.cumulativeBytesLoaded /
                              (event.expectedTotalBytes ?? 1),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return const Center(
                    child: Icon(
                      Icons.broken_image,
                      color: Colors.white,
                      size: 50,
                    ),
                  );
                },
              );
            },
          ),
          // Información de la imagen
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withOpacity(0.7),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Column(
                children: [
                  Text(
                    currentImage.fileName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${currentImage.formattedFileSize} • ${_formatDate(currentImage.dateCreated)}',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _handleAction(String action) async {
    final provider = context.read<GalleryProvider>();
    final currentImage = _images.isNotEmpty ? _images[_currentIndex] : widget.mediaItem;
    
    switch (action) {
      case 'favorite':
        provider.toggleFavorite(currentImage);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Agregado a favoritos')),
        );
        break;
      case 'vault':
        await provider.moveToVault([currentImage]);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Movido a la bóveda')),
        );
        Navigator.pop(context);
        break;
      case 'trash':
        await provider.moveToTrash([currentImage]);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Movido a la papelera')),
        );
        Navigator.pop(context);
        break;
      case 'details':
        _showDetails();
        break;
    }
  }

  void _showDetails() {
    final currentImage = _images.isNotEmpty ? _images[_currentIndex] : widget.mediaItem;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Detalles del archivo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailRow('Nombre', currentImage.fileName),
            _detailRow('Tamaño', currentImage.formattedFileSize),
            _detailRow('Tipo', currentImage.mediaType.toString().split('.').last),
            _detailRow('Creado', _formatDate(currentImage.dateCreated)),
            _detailRow('Modificado', _formatDate(currentImage.dateModified)),
            _detailRow('Álbum', currentImage.album ?? 'N/A'),
            _detailRow('Dimensiones', '${currentImage.width ?? 'N/A'} x ${currentImage.height ?? 'N/A'}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }
}
