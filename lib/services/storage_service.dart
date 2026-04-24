import 'dart:io';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  // Directorios para la bóveda privada
  Future<Directory> get _appDirectory async {
    return await getApplicationDocumentsDirectory();
  }

  Future<Directory> get _vaultDirectory async {
    final appDir = await _appDirectory;
    final vaultDir = Directory('${appDir.path}/.vault');
    if (!await vaultDir.exists()) {
      await vaultDir.create(recursive: true);
    }
    return vaultDir;
  }

  Future<Directory> get _trashDirectory async {
    final appDir = await _appDirectory;
    final trashDir = Directory('${appDir.path}/.trash');
    if (!await trashDir.exists()) {
      await trashDir.create(recursive: true);
    }
    return trashDir;
  }

  // Solicitar permisos de almacenamiento
  Future<bool> requestStoragePermission() async {
    if (Platform.isAndroid) {
      // Android 13+ usa permisos diferentes
      if (await Permission.photos.isGranted) {
        return true;
      }
      
      final status = await Permission.photos.request();
      if (status.isGranted) return true;

      // Si falla, intentar con storage
      final storageStatus = await Permission.storage.request();
      return storageStatus.isGranted;
    }
    return true;
  }

  Future<bool> requestVaultPermission() async {
    return await requestStoragePermission();
  }

  // Obtener todos los archivos de medios del dispositivo
  Future<List<File>> getMediaFilesFromDevice() async {
    final hasPermission = await requestStoragePermission();
    if (!hasPermission) {
      throw Exception('Permiso de almacenamiento denegado');
    }

    final mediaFiles = <File>[];
    final directories = await _getMediaDirectories();

    for (final directory in directories) {
      if (await directory.exists()) {
        await _scanDirectory(directory, mediaFiles);
      }
    }

    return mediaFiles;
  }

  Future<List<Directory>> _getMediaDirectories() async {
    final directories = <Directory>[];
    
    // Directorios comunes de Android
    if (Platform.isAndroid) {
      final externalStorage = Directory('/storage/emulated/0');
      if (await externalStorage.exists()) {
        directories.add(Directory('${externalStorage.path}/DCIM'));
        directories.add(Directory('${externalStorage.path}/Pictures'));
        directories.add(Directory('${externalStorage.path}/Download'));
        
        // Buscar carpetas de WhatsApp
        final whatsappDir = Directory('${externalStorage.path}/Android/media/com.whatsapp/WhatsApp/Media');
        if (await whatsappDir.exists()) {
          directories.add(Directory('${whatsappDir.path}/WhatsApp Images'));
          directories.add(Directory('${whatsappDir.path}/WhatsApp Video'));
        }
      }
    }

    return directories;
  }

  Future<void> _scanDirectory(Directory directory, List<File> mediaFiles) async {
    try {
      final entities = await directory.list(recursive: false).toList();
      
      for (final entity in entities) {
        if (entity is File) {
          final extension = entity.path.toLowerCase().split('.').last;
          if (['jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp'].contains(extension)) {
            mediaFiles.add(entity);
          } else if (['mp4', 'avi', 'mkv', 'mov', 'wmv', 'flv'].contains(extension)) {
            mediaFiles.add(entity);
          } else if (['pdf'].contains(extension)) {
            mediaFiles.add(entity);
          } else if (['doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt', 'rtf', 'csv', 'odt'].contains(extension)) {
            mediaFiles.add(entity);
          }
        } else if (entity is Directory) {
          await _scanDirectory(entity, mediaFiles);
        }
      }
    } catch (e) {
      print('Error escaneando directorio: $e');
    }
  }

  // Mover archivo a la bóveda
  Future<String> moveFileToVault(File file) async {
    final vaultDir = await _vaultDirectory;
    final fileName = file.path.split('/').last;
    final newPath = '${vaultDir.path}/$fileName';
    
    await file.copy(newPath);
    try {
      await file.delete();
    } catch (_) {}
    
    return newPath;
  }

  // Mover archivo desde la bóveda
  Future<String> moveFileFromVault(String filePath, String destinationPath) async {
    final file = File(filePath);
    if (await file.exists()) {
      await file.copy(destinationPath);
      await file.delete();
      return destinationPath;
    }
    throw Exception('Archivo no encontrado en la bóveda');
  }

  // Mover archivo a la papelera
  Future<String> moveFileToTrash(File file) async {
    final trashDir = await _trashDirectory;
    final fileName = file.path.split('/').last;
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final newPath = '${trashDir.path}/${timestamp}_$fileName';
    
    await file.copy(newPath);
    try {
      await file.delete();
    } catch (_) {}
    
    return newPath;
  }

  // Restaurar archivo desde la papelera
  Future<String> restoreFileFromTrash(String filePath, String destinationPath) async {
    final file = File(filePath);
    if (await file.exists()) {
      await file.copy(destinationPath);
      await file.delete();
      return destinationPath;
    }
    throw Exception('Archivo no encontrado en la papelera');
  }

  // Eliminar archivo permanentemente
  Future<void> deleteFilePermanently(String filePath) async {
    final file = File(filePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  // Notificar al MediaStore de Android que un archivo fue eliminado
  // Esto evita que otras apps sigan viendo el archivo en caché
  Future<void> notifyMediaStoreDeleted(String filePath) async {
    if (Platform.isAndroid) {
      try {
        // Usar el MediaStore para escanear el archivo como eliminado
        final process = await Process.run(
          'am',
          ['broadcast', '-a', 'android.intent.action.MEDIA_SCANNER_SCAN_FILE', '-d', 'file://$filePath'],
        );
        // Ignorar resultado, es best-effort
      } catch (_) {}
    }
  }

  // Obtener archivos de la papelera
  Future<List<File>> getTrashFiles() async {
    final trashDir = await _trashDirectory;
    if (await trashDir.exists()) {
      final files = await trashDir
          .list()
          .where((entity) => entity is File)
          .cast<File>()
          .toList();

      final now = DateTime.now();
      final keep = <File>[];

      for (final file in files) {
        final baseName = file.uri.pathSegments.isNotEmpty
            ? file.uri.pathSegments.last
            : file.path.split('/').last;
        final underscoreIndex = baseName.indexOf('_');

        DateTime? createdAt;
        if (underscoreIndex > 0) {
          final ts = int.tryParse(baseName.substring(0, underscoreIndex));
          if (ts != null) {
            createdAt = DateTime.fromMillisecondsSinceEpoch(ts);
          }
        }

        createdAt ??= (await file.stat()).modified;

        if (now.difference(createdAt).inDays >= 3) {
          try {
            await file.delete();
          } catch (_) {}
          continue;
        }

        keep.add(file);
      }

      return keep;
    }
    return [];
  }

  // Obtener archivos de la bóveda
  Future<List<File>> getVaultFiles() async {
    final vaultDir = await _vaultDirectory;
    if (await vaultDir.exists()) {
      return await vaultDir.list().where((entity) => entity is File).cast<File>().toList();
    }
    return [];
  }

  // Vaciar papelera
  Future<void> emptyTrash() async {
    final trashDir = await _trashDirectory;
    if (await trashDir.exists()) {
      await trashDir.delete(recursive: true);
      await _trashDirectory; // Recrear directorio vacío
    }
  }

  // Verificar si existe la bóveda
  Future<bool> vaultExists() async {
    final vaultDir = await _vaultDirectory;
    return await vaultDir.exists();
  }
}
