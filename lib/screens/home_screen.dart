import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/gallery_provider.dart';
import '../models/media_item.dart';
import '../widgets/gallery_grid.dart';
import 'photo_viewer_screen.dart';
import 'video_player_screen.dart';
import 'pdf_viewer_screen.dart';
import 'document_viewer_screen.dart';
import 'vault_security_screen.dart';
import 'package:share_plus/share_plus.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  bool _isPinterestView = false;
  bool _isVaultUnlocked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GalleryProvider>().init();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (mounted) {
        setState(() {
          _isVaultUnlocked = false;
        });
        context.read<GalleryProvider>().clearSelection();
      }
      return;
    }

    if (state == AppLifecycleState.resumed) {
      if (mounted) {
        final provider = context.read<GalleryProvider>();
        provider.pruneMissingEntries();
        provider.loadTrashMedia();
        provider.loadVaultMedia();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Consumer<GalleryProvider>(
          builder: (context, provider, child) {
            switch (provider.currentView) {
              case 'all':
                return const Text('Todas las fotos');
              case 'albums':
                return const Text('Álbumes');
              case 'favorites':
                return const Text('Favoritos');
              case 'vault':
                return const Text('Bóveda');
              case 'trash':
                return const Text('Papelera');
              default:
                return const Text('Galería');
            }
          },
        ),
        actions: [
          // Botón de selección múltiple
          Consumer<GalleryProvider>(
            builder: (context, provider, child) {
              if (provider.isSelectionMode) {
                return Row(
                  children: [
                    Text('${provider.selectedItems.length}'),
                    IconButton(
                      icon: const Icon(Icons.share),
                      onPressed: provider.selectedItems.isNotEmpty
                          ? () => _shareItems(provider.selectedItems)
                          : null,
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete),
                      onPressed: provider.selectedItems.isNotEmpty
                          ? () => _showDeleteOptions(context)
                          : null,
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => provider.clearSelection(),
                    ),
                  ],
                );
              }
              return const SizedBox.shrink();
            },
          ),
          // Toggle Pinterest View
          IconButton(
            icon: Icon(_isPinterestView ? Icons.dashboard : Icons.view_comfy),
            tooltip: _isPinterestView ? 'Vista normal' : 'Vista Pinterest',
            onPressed: () {
              setState(() {
                _isPinterestView = !_isPinterestView;
              });
            },
          ),
          // Cambiar columnas
          PopupMenuButton<int>(
            icon: const Icon(Icons.grid_view),
            itemBuilder: (context) => [
              const PopupMenuItem(value: 2, child: Text('2 columnas')),
              const PopupMenuItem(value: 3, child: Text('3 columnas')),
              const PopupMenuItem(value: 4, child: Text('4 columnas')),
              const PopupMenuItem(value: 5, child: Text('5 columnas')),
              const PopupMenuItem(value: 6, child: Text('6 columnas')),
            ],
            onSelected: (columns) {
              context.read<GalleryProvider>().setGridColumns(columns);
            },
          ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          final provider = context.read<GalleryProvider>();
          provider.clearSelection();
          if (_currentIndex == 3 && index != 3) {
            setState(() {
              _isVaultUnlocked = false;
            });
          }

          setState(() => _currentIndex = index);
          switch (index) {
            case 0:
              provider.setCurrentView('all');
              provider.pruneMissingEntries();
              break;
            case 1:
              provider.setCurrentView('albums');
              provider.pruneMissingEntries();
              break;
            case 2:
              provider.setCurrentView('favorites');
              provider.pruneMissingEntries();
              break;
            case 3:
              provider.setCurrentView('vault');
              provider.pruneMissingEntries();
              provider.loadVaultMedia();
              break;
            case 4:
              provider.setCurrentView('trash');
              provider.pruneMissingEntries();
              provider.loadTrashMedia();
              break;
          }
        },
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.photo),
            label: 'Todas',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.folder),
            label: 'Álbumes',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.favorite),
            label: 'Favoritos',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.lock),
            label: 'Bóveda',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.delete),
            label: 'Papelera',
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    return Consumer<GalleryProvider>(
      builder: (context, provider, child) {
        return IndexedStack(
          index: _currentIndex,
          children: [
            provider.images.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.photo_library_outlined, size: 80, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'No hay medios disponibles',
                          style: TextStyle(fontSize: 18, color: Colors.grey),
                        ),
                      ],
                    ),
                  )
                : GalleryGrid(
                    mediaItems: provider.images,
                    columns: provider.gridColumns,
                    onItemTap: (item) {
                      if (provider.isSelectionMode) {
                        provider.toggleSelection(item);
                        return;
                      }
                      _openMedia(context, item);
                    },
                    onItemLongPress: (item) {
                      if (!provider.isSelectionMode) {
                        provider.toggleSelectionMode();
                      }
                      provider.toggleSelection(item);
                    },
                    selectedItems: provider.selectedItems,
                    isSelectionMode: provider.isSelectionMode,
                    isPinterestView: _isPinterestView,
                    storageKey: const PageStorageKey<String>('all_grid'),
                  ),
            _buildAlbumsView(provider),
            GalleryGrid(
              mediaItems: provider.favorites,
              columns: provider.gridColumns,
              onItemTap: (item) {
                if (provider.isSelectionMode) {
                  provider.toggleSelection(item);
                  return;
                }
                _openMedia(context, item);
              },
              onItemLongPress: (item) {
                if (!provider.isSelectionMode) {
                  provider.toggleSelectionMode();
                }
                provider.toggleSelection(item);
              },
              selectedItems: provider.selectedItems,
              isSelectionMode: provider.isSelectionMode,
              isPinterestView: _isPinterestView,
              storageKey: const PageStorageKey<String>('favorites_grid'),
            ),
            !_isVaultUnlocked
                ? VaultSecurityScreen(
                    onAuthenticated: () {
                      setState(() {
                        _isVaultUnlocked = true;
                      });
                    },
                  )
                : GalleryGrid(
                    mediaItems: provider.vaultMedia,
                    columns: provider.gridColumns,
                    onItemTap: (item) {
                      if (provider.isSelectionMode) {
                        provider.toggleSelection(item);
                        return;
                      }
                      _openMedia(context, item);
                    },
                    onItemLongPress: (item) {
                      if (!provider.isSelectionMode) {
                        provider.toggleSelectionMode();
                      }
                      provider.toggleSelection(item);
                    },
                    selectedItems: provider.selectedItems,
                    isSelectionMode: provider.isSelectionMode,
                    isPinterestView: _isPinterestView,
                    storageKey: const PageStorageKey<String>('vault_grid'),
                  ),
            GalleryGrid(
              mediaItems: provider.trashMedia,
              columns: provider.gridColumns,
              onItemTap: (item) {
                if (provider.isSelectionMode) {
                  provider.toggleSelection(item);
                  return;
                }
                _openMedia(context, item);
              },
              onItemLongPress: (item) {
                if (!provider.isSelectionMode) {
                  provider.toggleSelectionMode();
                }
                provider.toggleSelection(item);
              },
              selectedItems: provider.selectedItems,
              isSelectionMode: provider.isSelectionMode,
              isPinterestView: _isPinterestView,
              storageKey: const PageStorageKey<String>('trash_grid'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAlbumsView(GalleryProvider provider) {
    // provider.albums ya filtra álbumes sin archivos válidos
    // Aquí solo filtramos álbumes que tienen al menos una imagen
    final albumsWithImages = provider.albums.where((album) {
      return provider
          .getMediaByAlbum(album)
          .any((item) => item.mediaType == MediaType.image);
    }).toList();

    if (albumsWithImages.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.folder_outlined,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No hay álbumes disponibles',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: albumsWithImages.length,
      itemBuilder: (context, index) {
        final album = albumsWithImages[index];
        final albumMedia = provider
            .getMediaByAlbum(album)
            .where((item) => 
              item.mediaType == MediaType.image && 
              item.filePath.isNotEmpty && 
              File(item.filePath).existsSync()
            )
            .toList();
        final coverImage = albumMedia.isNotEmpty ? albumMedia.first : null;

        return ListTile(
          leading: coverImage != null
              ? SizedBox(
                  width: 50,
                  height: 50,
                  child: Image.file(
                    coverImage.filePath.isNotEmpty ? 
                      File(coverImage.filePath) : 
                      File(''),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: 50,
                        height: 50,
                        color: Colors.grey[300],
                        child: const Icon(Icons.folder),
                      );
                    },
                  ),
                )
              : const Icon(Icons.folder, size: 50),
          title: Text(album),
          subtitle: Text('${albumMedia.length} archivos'),
          trailing: PopupMenuButton<String>(
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'delete_folder',
                child: Row(
                  children: [
                    Icon(Icons.delete, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Eliminar carpeta', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
            onSelected: (value) async {
              if (value != 'delete_folder') return;
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Eliminar carpeta'),
                  content: Text('¿Mover ${albumMedia.length} archivo(s) a la papelera?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancelar'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                      child: const Text('Eliminar'),
                    ),
                  ],
                ),
              );

              if (confirmed != true) return;
              try {
                await provider.moveToTrash(albumMedia);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Carpeta movida a la papelera')),
                );
              } catch (_) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('No se pudo mover la carpeta a la papelera')),
                );
              }
            },
          ),
          onTap: () => _openAlbum(context, album, provider),
        );
      },
    );
  }

  void _openMedia(BuildContext context, MediaItem item, {String? album}) {
    final provider = context.read<GalleryProvider>();
    switch (item.mediaType) {
      case MediaType.image:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PhotoViewerScreen(
              mediaItem: item,
              itemsBuilder: (p) {
                if (album != null) {
                  return p
                      .getMediaByAlbum(album)
                      .where((m) => m.mediaType == MediaType.image)
                      .toList();
                }

                switch (provider.currentView) {
                  case 'trash':
                    return p.trashMedia
                        .where((m) => m.mediaType == MediaType.image)
                        .toList();
                  case 'vault':
                    return p.vaultMedia
                        .where((m) => m.mediaType == MediaType.image)
                        .toList();
                  case 'favorites':
                    return p.favorites
                        .where((m) => m.mediaType == MediaType.image)
                        .toList();
                  default:
                    return p.images;
                }
              },
            ),
          ),
        );
        break;
      case MediaType.video:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => VideoPlayerScreen(mediaItem: item),
          ),
        );
        break;
      case MediaType.pdf:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PdfViewerScreen(mediaItem: item),
          ),
        );
        break;
      case MediaType.document:
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => DocumentViewerScreen(mediaItem: item),
          ),
        );
        break;
    }
  }

  void _openAlbum(BuildContext context, String album, GalleryProvider provider) {
    final albumMedia = provider.getMediaByAlbum(album)
        .where((item) => 
          item.filePath.isNotEmpty && 
          File(item.filePath).existsSync()
        )
        .toList();
    
    showModalBottomSheet(
      context: context,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        builder: (context, scrollController) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    album,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: GridView.builder(
                controller: scrollController,
                padding: const EdgeInsets.all(2),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: provider.gridColumns,
                  crossAxisSpacing: 2,
                  mainAxisSpacing: 2,
                  childAspectRatio: 1,
                ),
                itemCount: albumMedia.length,
                itemBuilder: (context, index) {
                  final item = albumMedia[index];
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
                      final cacheWidth = (constraints.maxWidth * devicePixelRatio).round();
                      final cacheHeight = (constraints.maxHeight * devicePixelRatio).round();
                      return GestureDetector(
                        onTap: () => _openMedia(context, item, album: album),
                        child: Image.file(
                          File(item.filePath),
                          fit: BoxFit.cover,
                          cacheWidth: cacheWidth,
                          cacheHeight: cacheHeight,
                          filterQuality: FilterQuality.low,
                          gaplessPlayback: true,
                          errorBuilder: (context, error, stackTrace) {
                            return const SizedBox.shrink();
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteOptions(BuildContext context) {
    final provider = context.read<GalleryProvider>();
    final view = provider.currentView;
    final count = provider.selectedItems.length;

    // Determinar qué opciones mostrar según la vista
    final showMoveToTrash = view != 'trash' && view != 'vault';
    final showRestoreFromVault = view == 'vault';
    final showRestoreFromTrash = view == 'trash';
    final showDeletePermanently = view == 'trash';

    String title;
    String content;

    if (view == 'vault') {
      title = 'Archivos de la bóveda';
      content = '¿Qué deseas hacer con $count archivo(s) de la bóveda?';
    } else if (view == 'trash') {
      title = 'Archivos de la papelera';
      content = '¿Qué deseas hacer con $count archivo(s) de la papelera?';
    } else {
      title = 'Eliminar archivos';
      content = '¿Qué deseas hacer con $count archivo(s) seleccionado(s)?';
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          // Compartir (siempre disponible si hay selección)
          if (count > 0)
            TextButton(
              onPressed: () {
                _shareItems(provider.selectedItems);
                Navigator.pop(context);
              },
              child: const Text('Compartir'),
            ),
          // Cancelar (siempre disponible)
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          // Mover a papelera (solo en vistas normales: Todas, Álbumes, Favoritos)
          if (showMoveToTrash)
            TextButton(
              onPressed: () async {
                final items = provider.selectedItems.toList();
                await provider.moveToTrash(items);
                if (!context.mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Movido a la papelera')),
                );
              },
              child: const Text('Mover a papelera'),
            ),
          // Restaurar desde bóveda (solo en bóveda)
          if (showRestoreFromVault)
            TextButton(
              onPressed: () async {
                final items = provider.selectedItems.toList();
                await provider.restoreFromVault(items);
                if (!context.mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Archivos restaurados a la galería')),
                );
              },
              child: const Text('Restaurar a galería'),
            ),
          // Restaurar desde papelera (solo en papelera)
          if (showRestoreFromTrash)
            TextButton(
              onPressed: () async {
                final items = provider.selectedItems.toList();
                await provider.restoreFromTrash(items);
                if (!context.mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Archivos restaurados a la galería')),
                );
              },
              child: const Text('Restaurar a galería'),
            ),
          // Eliminar permanentemente (solo en papelera)
          if (showDeletePermanently)
            TextButton(
              onPressed: () async {
                await provider.deletePermanently(provider.selectedItems.toList());
                if (!context.mounted) return;
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Eliminado permanentemente')),
                );
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Eliminar permanentemente'),
            ),
        ],
      ),
    );
  }

  Future<void> _shareItems(List<MediaItem> items) async {
    final files = items.where((item) => item.filePath.isNotEmpty).map((i) => XFile(i.filePath)).toList();
    if (files.isEmpty) return;
    await SharePlus.instance.share(ShareParams(files: files));
  }
}
