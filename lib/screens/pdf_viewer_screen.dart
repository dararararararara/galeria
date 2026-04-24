import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';
import 'package:provider/provider.dart';
import '../models/media_item.dart';
import '../providers/gallery_provider.dart';

class PdfViewerScreen extends StatefulWidget {
  final MediaItem mediaItem;

  const PdfViewerScreen({super.key, required this.mediaItem});

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  PdfController? _pdfController;
  int _currentPage = 1;
  int _totalPages = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializePdf();
  }

  Future<void> _initializePdf() async {
    try {
      _pdfController = PdfController(
        document: PdfDocument.openFile(widget.mediaItem.filePath),
      );

      final doc = await _pdfController!.document;
      setState(() {
        _totalPages = doc.pagesCount;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cargar PDF: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _pdfController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.mediaItem.fileName),
        actions: [
          // Mostrar página actual
          if (!_isLoading && _totalPages > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: Text(
                  '$_currentPage/$_totalPages',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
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
            ],
            onSelected: (value) => _handleAction(value),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _pdfController != null
              ? PdfView(
                  controller: _pdfController!,
                  onPageChanged: (page) {
                    setState(() {
                      _currentPage = page;
                    });
                  },
                )
              : const Center(
                  child: Text('No se pudo cargar el PDF'),
                ),
    );
  }

  void _handleAction(String action) {
    final provider = context.read<GalleryProvider>();
    
    switch (action) {
      case 'favorite':
        provider.toggleFavorite(widget.mediaItem);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Agregado a favoritos')),
        );
        break;
      case 'vault':
        provider.moveToVault([widget.mediaItem]);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Movido a la bóveda')),
        );
        Navigator.pop(context);
        break;
      case 'trash':
        provider.moveToTrash([widget.mediaItem]);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Movido a la papelera')),
        );
        Navigator.pop(context);
        break;
    }
  }
}
