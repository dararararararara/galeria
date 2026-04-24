import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../models/media_item.dart';
import 'package:path/path.dart' as path;

class CollageMakerScreen extends StatefulWidget {
  final List<MediaItem> initialImages;

  const CollageMakerScreen({super.key, this.initialImages = const []});

  @override
  State<CollageMakerScreen> createState() => _CollageMakerScreenState();
}

class _CollageMakerScreenState extends State<CollageMakerScreen> {
  final GlobalKey _collageKey = GlobalKey();
  List<MediaItem> _selectedImages = [];
  int _gridColumns = 2;
  final int _gridRows = 2;
  double _spacing = 4.0;
  double _borderRadius = 0.0;
  bool _isCreating = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _selectedImages = List.from(widget.initialImages);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Crear Collage'),
        actions: [
          if (_selectedImages.isNotEmpty)
            IconButton(
              icon: _isCreating
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              onPressed: _isCreating ? null : _saveCollage,
              tooltip: 'Guardar collage',
            ),
        ],
      ),
      body: Column(
        children: [
          // Preview del collage
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: RepaintBoundary(
                  key: _collageKey,
                  child: Container(
                    color: Colors.white,
                    padding: EdgeInsets.all(_spacing),
                    child: _buildCollageGrid(),
                  ),
                ),
              ),
            ),
          ),
          // Controles
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Layout
                Row(
                  children: [
                    const Text('Columnas:', style: TextStyle(fontWeight: FontWeight.bold)),
                    const Spacer(),
                    ...[2, 3, 4].map((cols) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text('$cols'),
                            selected: _gridColumns == cols,
                            onSelected: (selected) {
                              if (selected) setState(() => _gridColumns = cols);
                            },
                          ),
                        )),
                  ],
                ),
                const SizedBox(height: 12),
                // Espaciado
                Row(
                  children: [
                    const Text('Espaciado:', style: TextStyle(fontWeight: FontWeight.bold)),
                    const Spacer(),
                    Expanded(
                      child: Slider(
                        value: _spacing,
                        min: 0,
                        max: 20,
                        divisions: 20,
                        label: _spacing.round().toString(),
                        onChanged: (value) => setState(() => _spacing = value),
                      ),
                    ),
                  ],
                ),
                // Bordes redondeados
                Row(
                  children: [
                    const Text('Bordes:', style: TextStyle(fontWeight: FontWeight.bold)),
                    const Spacer(),
                    Expanded(
                      child: Slider(
                        value: _borderRadius,
                        min: 0,
                        max: 50,
                        divisions: 10,
                        label: _borderRadius.round().toString(),
                        onChanged: (value) => setState(() => _borderRadius = value),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Botón agregar fotos
                ElevatedButton.icon(
                  onPressed: _selectMoreImages,
                  icon: const Icon(Icons.add_photo_alternate),
                  label: const Text('Agregar más fotos'),
                ),
                const SizedBox(height: 8),
                Text(
                  '${_selectedImages.length} fotos seleccionadas',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCollageGrid() {
    if (_selectedImages.isEmpty) {
      return Container(
        width: 300,
        height: 300,
        color: Colors.grey[200],
        child: const Center(
          child: Text(
            'Agrega fotos para crear el collage',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return SizedBox(
      width: 300,
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: _gridColumns,
          crossAxisSpacing: _spacing,
          mainAxisSpacing: _spacing,
          childAspectRatio: 1,
        ),
        itemCount: _selectedImages.length,
        itemBuilder: (context, index) {
          final image = _selectedImages[index];
          return ClipRRect(
            borderRadius: BorderRadius.circular(_borderRadius),
            child: Image.file(
              File(image.filePath),
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: Colors.grey[300],
                  child: const Icon(Icons.image),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _selectMoreImages() async {
    final List<XFile> images = await _picker.pickMultiImage();
    
    if (images.isNotEmpty) {
      setState(() {
        for (var xFile in images) {
          _selectedImages.add(MediaItem(
            id: xFile.path.hashCode.toString(),
            filePath: xFile.path,
            fileName: path.basename(xFile.path),
            mediaType: MediaType.image,
            dateCreated: DateTime.now(),
            dateModified: DateTime.now(),
            fileSize: 0, // No conocemos el tamaño sin leerlo, pero para el collage basta la ruta
          ));
        }
      });
    }
  }

  Future<void> _saveCollage() async {
    setState(() => _isCreating = true);

    try {
      RenderRepaintBoundary boundary =
          _collageKey.currentContext!.findRenderObject() as RenderRepaintBoundary;

      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      Uint8List pngBytes = byteData!.buffer.asUint8List();

      final directory = await getExternalStorageDirectory();
      final downloadsDir = Directory('${directory?.parent.parent.parent.parent.path}/Download');
      if (!await downloadsDir.exists()) {
        await downloadsDir.create(recursive: true);
      }

      final fileName = 'collage_${DateTime.now().millisecondsSinceEpoch}.png';
      final filePath = '${downloadsDir.path}/$fileName';
      
      final file = File(filePath);
      await file.writeAsBytes(pngBytes);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Collage guardado: $fileName'),
            action: SnackBarAction(
              label: 'OK',
              onPressed: () {},
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCreating = false);
      }
    }
  }
}
