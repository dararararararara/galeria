import 'dart:io';
import 'package:flutter/material.dart';
import 'package:open_file/open_file.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import '../models/media_item.dart';

class DocumentViewerScreen extends StatefulWidget {
  final MediaItem mediaItem;

  const DocumentViewerScreen({super.key, required this.mediaItem});

  @override
  State<DocumentViewerScreen> createState() => _DocumentViewerScreenState();
}

class _DocumentViewerScreenState extends State<DocumentViewerScreen> {
  bool _isOpening = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.mediaItem.fileName),
        actions: [
          IconButton(
            icon: const Icon(Icons.open_in_new),
            onPressed: _openDocument,
            tooltip: 'Abrir con otra app',
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _getDocumentIcon(),
                size: 100,
                color: _getDocumentIconColor(),
              ),
              const SizedBox(height: 24),
              Text(
                widget.mediaItem.fileName,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                widget.mediaItem.formattedFileSize,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: _isOpening ? null : _openDocument,
                icon: _isOpening
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.open_in_browser),
                label: Text(_isOpening ? 'Abriendo...' : 'Abrir documento'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Se abrirá con la app predeterminada de tu dispositivo',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[500],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openDocument() async {
    setState(() => _isOpening = true);

    try {
      // Copiar archivo a directorio accesible
      final appDir = await getExternalStorageDirectory();
      if (appDir != null) {
        final sharedDir = Directory('${appDir.parent.parent.parent.parent.path}/Shared');
        if (!await sharedDir.exists()) {
          await sharedDir.create(recursive: true);
        }

        final fileName = path.basename(widget.mediaItem.filePath);
        final newPath = '${sharedDir.path}/$fileName';
        
        final sourceFile = File(widget.mediaItem.filePath);
        if (await sourceFile.exists()) {
          await sourceFile.copy(newPath);
          
          final result = await OpenFile.open(newPath);
          if (result.type != ResultType.done) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('No se pudo abrir el archivo: ${result.message}')),
              );
            }
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al abrir: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isOpening = false);
      }
    }
  }

  IconData _getDocumentIcon() {
    switch (widget.mediaItem.extension) {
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

  Color _getDocumentIconColor() {
    switch (widget.mediaItem.extension) {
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
}
