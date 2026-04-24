import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/media_item.dart';
import '../services/storage_service.dart';
import 'package:path/path.dart' as path;
import 'dart:convert';

class GalleryProvider extends ChangeNotifier {
  final StorageService _storageService = StorageService();
  
  // Estado
  List<MediaItem> _allMedia = [];
  List<MediaItem> _vaultMedia = [];
  List<MediaItem> _trashMedia = [];
  int _gridColumns = 3;
  bool _showFolders = true;
  String _currentView = 'all'; // 'all', 'albums', 'favorites', 'vault', 'trash'
  List<MediaItem> _selectedItems = [];
  bool _isSelectionMode = false;
  final Set<String> _vaultHiddenOriginalPaths = {};
  final Map<String, String> _vaultOriginByVaultPath = {};
  final Set<String> _trashHiddenOriginalPaths = {};
  final Map<String, String> _trashOriginByTrashPath = {};
  final Set<String> _favoriteIds = {};

  // Getters
  List<MediaItem> get allMedia => _allMedia;
  List<MediaItem> get vaultMedia => _vaultMedia;
  List<MediaItem> get trashMedia => _trashMedia;
  int get gridColumns => _gridColumns;
  bool get showFolders => _showFolders;
  String get currentView => _currentView;
  List<MediaItem> get selectedItems => _selectedItems;
  bool get isSelectionMode => _isSelectionMode;

  // Media filtrado
  List<MediaItem> get images => _allMedia.where((item) => item.mediaType == MediaType.image).toList();
  List<MediaItem> get videos => _allMedia.where((item) => item.mediaType == MediaType.video).toList();
  List<MediaItem> get pdfs => _allMedia.where((item) => item.mediaType == MediaType.pdf).toList();
  List<MediaItem> get documents => _allMedia.where((item) => item.mediaType == MediaType.document).toList();
  List<MediaItem> get favorites => _allMedia.where((item) => item.isFavorite).toList();

  // Obtener álbumes (solo álbumes con archivos que existen en disco)
  List<String> get albums {
    final albumSet = <String>{};
    for (final item in _allMedia) {
      if (item.album != null && item.filePath.isNotEmpty) {
        // Solo incluir álbumes que tengan al menos un archivo existente
        if (File(item.filePath).existsSync()) {
          albumSet.add(item.album!);
        }
      }
    }
    return albumSet.toList()..sort();
  }

  List<MediaItem> getMediaByAlbum(String album) {
    return _allMedia.where((item) => item.album == album).toList();
  }

  // Cargar medios del dispositivo
  Future<void> loadMedia() async {
    try {
      final files = await _storageService.getMediaFilesFromDevice();
      _allMedia = [];

      for (final file in files) {
        if (!await file.exists()) continue;
        if (_vaultHiddenOriginalPaths.contains(file.path)) continue;
        if (_trashHiddenOriginalPaths.contains(file.path)) continue;
        try {
          final mediaItem = await _fileToMediaItem(file);
          // Aplicar estado de favorito persistido
          if (_favoriteIds.contains(mediaItem.id)) {
            _allMedia.add(mediaItem.copyWith(isFavorite: true));
          } else {
            _allMedia.add(mediaItem);
          }
        } catch (_) {}
      }

      // Ordenar por fecha (más reciente primero)
      _allMedia.sort((a, b) => b.dateCreated.compareTo(a.dateCreated));

      notifyListeners();
    } catch (e) {
      print('Error cargando medios: $e');
    }
  }

  // Cargar medios de la bóveda
  Future<void> loadVaultMedia() async {
    try {
      final files = await _storageService.getVaultFiles();
      _vaultMedia = [];

      for (final file in files) {
        if (!await file.exists()) continue;
        try {
          final mediaItem = await _fileToMediaItem(file);
          _vaultMedia.add(mediaItem.copyWith(isInVault: true));
        } catch (_) {}
      }

      notifyListeners();
    } catch (e) {
      print('Error cargando bóveda: $e');
    }
  }

  // Cargar medios de la papelera
  Future<void> loadTrashMedia() async {
    try {
      final files = await _storageService.getTrashFiles();
      _trashMedia = [];

      for (final file in files) {
        if (!await file.exists()) continue;
        try {
          final mediaItem = await _fileToMediaItem(file);
          _trashMedia.add(mediaItem.copyWith(isDeleted: true));
        } catch (_) {}
      }

      notifyListeners();
    } catch (e) {
      print('Error cargando papelera: $e');
    }
  }

  // Convertir File a MediaItem
  Future<MediaItem> _fileToMediaItem(File file) async {
    final stat = await file.stat();
    final extension = path.extension(file.path).toLowerCase();
    
    MediaType mediaType;
    if (['.jpg', '.jpeg', '.png', '.gif', '.webp', '.bmp'].contains(extension)) {
      mediaType = MediaType.image;
    } else if (['.mp4', '.avi', '.mkv', '.mov', '.wmv', '.flv'].contains(extension)) {
      mediaType = MediaType.video;
    } else if (extension == '.pdf') {
      mediaType = MediaType.pdf;
    } else if (['.doc', '.docx', '.xls', '.xlsx', '.ppt', '.pptx', '.txt', '.rtf', '.csv', '.odt'].contains(extension)) {
      mediaType = MediaType.document;
    } else {
      mediaType = MediaType.image; // Por defecto
    }

    // Obtener nombre del álbum (carpeta padre)
    final album = path.basename(path.dirname(file.path));

    return MediaItem(
      id: file.path.hashCode.toString(),
      filePath: file.path,
      fileName: path.basename(file.path),
      mediaType: mediaType,
      dateCreated: stat.changed,
      dateModified: stat.modified,
      fileSize: stat.size,
      album: album,
    );
  }

  // Cambiar número de columnas
  void setGridColumns(int columns) {
    _gridColumns = columns;
    _savePreferences();
    notifyListeners();
  }

  // Cambiar vista actual
  void setCurrentView(String view) {
    _currentView = view;
    notifyListeners();
  }

  // Alternar modo selección
  void toggleSelectionMode() {
    _isSelectionMode = !_isSelectionMode;
    if (!_isSelectionMode) {
      _selectedItems = [];
    }
    notifyListeners();
  }

  // Seleccionar/deseleccionar item
  void toggleSelection(MediaItem item) {
    if (_selectedItems.contains(item)) {
      _selectedItems.remove(item);
    } else {
      _selectedItems.add(item);
    }
    notifyListeners();
  }

  // Limpiar selección
  void clearSelection() {
    _selectedItems = [];
    _isSelectionMode = false;
    notifyListeners();
  }

  // Mover a favoritos
  Future<void> toggleFavorite(MediaItem item) async {
    final index = _allMedia.indexWhere((m) => m.id == item.id);
    if (index != -1) {
      final newFavorite = !_allMedia[index].isFavorite;
      _allMedia[index] = _allMedia[index].copyWith(isFavorite: newFavorite);
      if (newFavorite) {
        _favoriteIds.add(item.id);
      } else {
        _favoriteIds.remove(item.id);
      }
      await _savePreferences();
      notifyListeners();
    }
  }

  // Mover a la bóveda
  Future<void> moveToVault(List<MediaItem> items) async {
    for (final item in items) {
      final file = File(item.filePath);
      if (await file.exists()) {
        final newPath = await _storageService.moveFileToVault(file);
        _vaultHiddenOriginalPaths.add(item.filePath);
        _vaultOriginByVaultPath[newPath] = item.filePath;
        _allMedia.removeWhere((m) => m.id == item.id);
        _vaultMedia.insert(
          0,
          item.copyWith(
            filePath: newPath,
            isInVault: true,
          ),
        );
      }
    }
    await _saveVaultState();
    clearSelection();
    notifyListeners();
  }

  // Restaurar desde la bóveda a la galería (usa path original si existe)
  Future<void> restoreFromVault(List<MediaItem> items) async {
    for (final item in items) {
      final vaultFile = File(item.filePath);
      if (!await vaultFile.exists()) continue;

      // Intentar usar el path original, si no usar DCIM como fallback
      final origin = _vaultOriginByVaultPath[item.filePath];
      String destinationPath;
      if (origin != null) {
        // Usar el directorio del path original
        destinationPath = origin;
        _vaultOriginByVaultPath.remove(item.filePath);
        _vaultHiddenOriginalPaths.remove(origin);
      } else {
        // Fallback: DCIM
        destinationPath = '/storage/emulated/0/DCIM/${item.fileName}';
      }

      try {
        await _storageService.moveFileFromVault(item.filePath, destinationPath);
        _vaultMedia.removeWhere((m) => m.id == item.id);
        final restoredItem = item.copyWith(
          filePath: destinationPath,
          isInVault: false,
        );
        _allMedia.insert(0, restoredItem);
      } catch (_) {}
    }
    await _saveVaultState();
    clearSelection();
    notifyListeners();
  }

  // Restaurar desde la papelera a la galería (usa path original si existe)
  Future<void> restoreFromTrash(List<MediaItem> items) async {
    for (final item in items) {
      final trashFile = File(item.filePath);
      if (!await trashFile.exists()) continue;

      // Intentar usar el path original, si no usar DCIM como fallback
      final origin = _trashOriginByTrashPath[item.filePath];
      String destinationPath;
      if (origin != null) {
        destinationPath = origin;
        _trashOriginByTrashPath.remove(item.filePath);
        _trashHiddenOriginalPaths.remove(origin);
      } else {
        // Fallback: DCIM
        destinationPath = '/storage/emulated/0/DCIM/${item.fileName}';
      }

      try {
        await _storageService.restoreFileFromTrash(item.filePath, destinationPath);
        _trashMedia.removeWhere((m) => m.id == item.id);
        final restoredItem = item.copyWith(
          filePath: destinationPath,
          isDeleted: false,
        );
        _allMedia.insert(0, restoredItem);
      } catch (_) {}
    }
    await _saveTrashState();
    clearSelection();
    notifyListeners();
  }

  // Mover a la papelera
  Future<void> moveToTrash(List<MediaItem> items) async {
    for (final item in items) {
      final file = File(item.filePath);
      if (await file.exists()) {
        try {
          final newPath = await _storageService.moveFileToTrash(file);
          _trashHiddenOriginalPaths.add(item.filePath);
          _trashOriginByTrashPath[newPath] = item.filePath;
          _allMedia.removeWhere((m) => m.id == item.id);
          _trashMedia.insert(
            0,
            item.copyWith(
              filePath: newPath,
              isDeleted: true,
            ),
          );
        } catch (_) {}
      }
    }
    await _saveTrashState();
    clearSelection();
    notifyListeners();
  }

  // Eliminar permanentemente
  Future<void> deletePermanently(List<MediaItem> items) async {
    for (final item in items) {
      try {
        await _storageService.deleteFilePermanently(item.filePath);
        // Notificar al MediaStore para que otras apps no sigan viendo el archivo
        await _storageService.notifyMediaStoreDeleted(item.filePath);
      } catch (_) {}
      _trashOriginByTrashPath.remove(item.filePath);
      _trashMedia.removeWhere((m) => m.id == item.id);
    }
    await _saveTrashState();
    clearSelection();
    notifyListeners();
  }

  // Vaciar papelera
  Future<void> emptyTrash() async {
    final itemsCopy = _trashMedia.toList();
    for (final item in itemsCopy) {
      try {
        await _storageService.deleteFilePermanently(item.filePath);
        await _storageService.notifyMediaStoreDeleted(item.filePath);
      } catch (_) {}
      _trashOriginByTrashPath.remove(item.filePath);
    }
    await _storageService.emptyTrash();
    _trashMedia = [];
    _trashHiddenOriginalPaths.clear();
    _trashOriginByTrashPath.clear();
    await _saveTrashState();
    notifyListeners();
  }

  // Cargar preferencias
  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    _gridColumns = prefs.getInt('gridColumns') ?? 3;
    _showFolders = prefs.getBool('showFolders') ?? true;

    final favIds = prefs.getStringList('favoriteIds') ?? const <String>[];
    _favoriteIds
      ..clear()
      ..addAll(favIds);

    final hidden = prefs.getStringList('vaultHiddenPaths') ?? const <String>[];
    _vaultHiddenOriginalPaths
      ..clear()
      ..addAll(hidden);

    final originMapRaw = prefs.getString('vaultOriginMap');
    _vaultOriginByVaultPath.clear();
    if (originMapRaw != null && originMapRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(originMapRaw);
        if (decoded is Map) {
          for (final entry in decoded.entries) {
            final key = entry.key;
            final value = entry.value;
            if (key is String && value is String) {
              _vaultOriginByVaultPath[key] = value;
            }
          }
        }
      } catch (_) {}
    }

    final trashHidden =
        prefs.getStringList('trashHiddenPaths') ?? const <String>[];
    _trashHiddenOriginalPaths
      ..clear()
      ..addAll(trashHidden);

    final trashOriginRaw = prefs.getString('trashOriginMap');
    _trashOriginByTrashPath.clear();
    if (trashOriginRaw != null && trashOriginRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(trashOriginRaw);
        if (decoded is Map) {
          for (final entry in decoded.entries) {
            final key = entry.key;
            final value = entry.value;
            if (key is String && value is String) {
              _trashOriginByTrashPath[key] = value;
            }
          }
        }
      } catch (_) {}
    }
  }

  // Guardar preferencias
  Future<void> _savePreferences() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setInt('gridColumns', _gridColumns);
    prefs.setBool('showFolders', _showFolders);
    await prefs.setStringList('favoriteIds', _favoriteIds.toList());
  }

  Future<void> _saveVaultState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'vaultHiddenPaths',
      _vaultHiddenOriginalPaths.toList(),
    );
    await prefs.setString('vaultOriginMap', jsonEncode(_vaultOriginByVaultPath));
  }

  Future<void> _saveTrashState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'trashHiddenPaths',
      _trashHiddenOriginalPaths.toList(),
    );
    await prefs.setString('trashOriginMap', jsonEncode(_trashOriginByTrashPath));
  }

  Future<void> pruneMissingEntries() async {
    final removedAll = <String>{};
    final keptAll = <MediaItem>[];
    for (final item in _allMedia) {
      if (item.filePath.isEmpty) continue;
      if (_vaultHiddenOriginalPaths.contains(item.filePath)) {
        removedAll.add(item.id);
        continue;
      }
      if (_trashHiddenOriginalPaths.contains(item.filePath)) {
        removedAll.add(item.id);
        continue;
      }
      if (await File(item.filePath).exists()) {
        keptAll.add(item);
      } else {
        print('[GalleryProvider] Removing missing file: ${item.filePath}');
        removedAll.add(item.id);
      }
    }
    _allMedia = keptAll;

    // Limpiar IDs de favoritos huérfanos
    _favoriteIds.removeWhere((id) => removedAll.contains(id));

    final vaultBefore = _vaultMedia.length;
    _vaultMedia = await _pruneList(_vaultMedia);
    print('[GalleryProvider] Vault pruned: $vaultBefore -> ${_vaultMedia.length} items');

    final trashBefore = _trashMedia.length;
    _trashMedia = await _pruneList(_trashMedia);
    print('[GalleryProvider] Trash pruned: $trashBefore -> ${_trashMedia.length} items');

    if (removedAll.isNotEmpty && _selectedItems.isNotEmpty) {
      _selectedItems.removeWhere((i) => removedAll.contains(i.id));
      if (_selectedItems.isEmpty) {
        _isSelectionMode = false;
      }
    }

    if (removedAll.isNotEmpty) {
      print('[GalleryProvider] Total removed missing entries: ${removedAll.length}');
    }

    notifyListeners();
  }

  Future<List<MediaItem>> _pruneList(List<MediaItem> items) async {
    final kept = <MediaItem>[];
    for (final item in items) {
      if (item.filePath.isEmpty) continue;
      if (await File(item.filePath).exists()) {
        kept.add(item);
      }
    }
    return kept;
  }

  // Inicializar
  Future<void> init() async {
    await _loadPreferences();
    await loadMedia();
    await loadVaultMedia();
    await loadTrashMedia();
  }
}
