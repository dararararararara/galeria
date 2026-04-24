import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/gallery_provider.dart';
import '../models/media_item.dart';
import '../widgets/gallery_grid.dart';

class TrashScreen extends StatefulWidget {
  const TrashScreen({super.key});

  @override
  State<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends State<TrashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GalleryProvider>().loadTrashMedia();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Papelera'),
        actions: [
          Consumer<GalleryProvider>(
            builder: (context, provider, child) {
              if (provider.trashMedia.isNotEmpty) {
                return PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert),
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'empty_trash',
                      child: Row(
                        children: [
                          Icon(Icons.delete_forever, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Vaciar papelera'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'restore_all',
                      child: Row(
                        children: [
                          Icon(Icons.restore),
                          SizedBox(width: 8),
                          Text('Restaurar todo'),
                        ],
                      ),
                    ),
                  ],
                  onSelected: (value) => _handleAction(value, provider),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: Consumer<GalleryProvider>(
        builder: (context, provider, child) {
          if (provider.trashMedia.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.delete_outline,
                    size: 100,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'La papelera está vacía',
                    style: TextStyle(
                      fontSize: 20,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Los archivos eliminados aparecerán aquí',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[500],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              // Banner informativo
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                color: Colors.orange.withOpacity(0.1),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: Colors.orange),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Papelera de reciclaje',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Los archivos se eliminan permanentemente después de 3 días',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Grid de archivos en papelera
              Expanded(
                child: GalleryGrid(
                  mediaItems: provider.trashMedia,
                  columns: provider.gridColumns,
                  onItemTap: (item) => _showTrashItemOptions(context, item, provider),
                  onItemLongPress: (item) {
                    if (!provider.isSelectionMode) {
                      provider.toggleSelectionMode();
                    }
                    provider.toggleSelection(item);
                  },
                  selectedItems: provider.selectedItems,
                  isSelectionMode: provider.isSelectionMode,
                ),
              ),
              // Barra de acciones en modo selección
              if (provider.isSelectionMode && provider.selectedItems.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 4,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Text(
                        '${provider.selectedItems.length} seleccionado(s)',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.restore, color: Colors.white),
                        onPressed: () => _restoreSelected(provider),
                        tooltip: 'Restaurar',
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_forever, color: Colors.white),
                        onPressed: () => _deletePermanentlySelected(provider),
                        tooltip: 'Eliminar permanentemente',
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => provider.clearSelection(),
                        tooltip: 'Cancelar selección',
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  void _showTrashItemOptions(BuildContext context, MediaItem item, GalleryProvider provider) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.restore),
              title: const Text('Restaurar'),
              onTap: () {
                Navigator.pop(context);
                _restoreItem(item, provider);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_forever, color: Colors.red),
              title: const Text('Eliminar permanentemente',
                  style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _deleteItemPermanently(item, provider);
              },
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Ver detalles'),
              onTap: () {
                Navigator.pop(context);
                _showItemDetails(item);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _restoreItem(MediaItem item, GalleryProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restaurar archivo'),
        content: const Text('Se restaurará el archivo a su ubicación original.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              provider.restoreFromTrash([item]);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Archivo restaurado')),
              );
            },
            child: const Text('Restaurar'),
          ),
        ],
      ),
    );
  }

  void _deleteItemPermanently(MediaItem item, GalleryProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar permanentemente'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.warning,
              color: Colors.red,
              size: 50,
            ),
            const SizedBox(height: 16),
            const Text(
              'Esta acción no se puede deshacer',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              '"${item.fileName}" se eliminará permanentemente',
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              provider.deletePermanently([item]);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Archivo eliminado permanentemente')),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  void _restoreSelected(GalleryProvider provider) {
    if (provider.selectedItems.isEmpty) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restaurar archivos'),
        content: Text(
          'Se restaurarán ${provider.selectedItems.length} archivos a su ubicación original.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              provider.restoreFromTrash(provider.selectedItems.toList());
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${provider.selectedItems.length} archivos restaurados'),
                ),
              );
            },
            child: const Text('Restaurar'),
          ),
        ],
      ),
    );
  }

  void _deletePermanentlySelected(GalleryProvider provider) {
    if (provider.selectedItems.isEmpty) return;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar permanentemente'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.warning,
              color: Colors.red,
              size: 50,
            ),
            const SizedBox(height: 16),
            const Text(
              'Esta acción no se puede deshacer',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              '${provider.selectedItems.length} archivo(s) se eliminarán permanentemente',
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              final count = provider.selectedItems.length;
              provider.deletePermanently(provider.selectedItems.toList());
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('$count archivos eliminados permanentemente')),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  void _showItemDetails(MediaItem item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Detalles del archivo'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailRow('Nombre', item.fileName),
            _detailRow('Tamaño', item.formattedFileSize),
            _detailRow('Tipo', item.mediaType.toString().split('.').last),
            _detailRow(
              'Eliminado',
              item.deleteDate != null
                  ? DateFormat('dd/MM/yyyy HH:mm').format(item.deleteDate!)
                  : 'N/A',
            ),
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

  void _handleAction(String value, GalleryProvider provider) {
    switch (value) {
      case 'empty_trash':
        _showEmptyTrashDialog(provider);
        break;
      case 'restore_all':
        _showRestoreAllDialog(provider);
        break;
    }
  }

  void _showEmptyTrashDialog(GalleryProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Vaciar papelera'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.warning,
              color: Colors.red,
              size: 50,
            ),
            const SizedBox(height: 16),
            const Text(
              '¿Estás seguro de que deseas vaciar la papelera?',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              '${provider.trashMedia.length} archivo(s) se eliminarán permanentemente',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              provider.emptyTrash();
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Papelera vaciada')),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Vaciar'),
          ),
        ],
      ),
    );
  }

  void _showRestoreAllDialog(GalleryProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restaurar todo'),
        content: Text(
          'Se restaurarán ${provider.trashMedia.length} archivos a su ubicación original.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () {
              provider.restoreFromTrash(provider.trashMedia);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${provider.trashMedia.length} archivos restaurados'),
                ),
              );
            },
            child: const Text('Restaurar todo'),
          ),
        ],
      ),
    );
  }
}
