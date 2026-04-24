import 'package:path/path.dart' as path;

enum MediaType { image, video, pdf, document }

class MediaItem {
  final String id;
  final String filePath;
  final String fileName;
  final MediaType mediaType;
  final DateTime dateCreated;
  final DateTime dateModified;
  final int fileSize;
  final String? album;
  final bool isFavorite;
  final bool isInVault;
  final bool isDeleted;
  final DateTime? deleteDate; // Para papelera
  final int? width;
  final int? height;
  final String? thumbnailPath;

  MediaItem({
    required this.id,
    required this.filePath,
    required this.fileName,
    required this.mediaType,
    required this.dateCreated,
    required this.dateModified,
    required this.fileSize,
    this.album,
    this.isFavorite = false,
    this.isInVault = false,
    this.isDeleted = false,
    this.deleteDate,
    this.width,
    this.height,
    this.thumbnailPath,
  });

  String get extension => path.extension(filePath).toLowerCase();

  String get formattedFileSize {
    if (fileSize < 1024) {
      return '$fileSize B';
    } else if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(1)} KB';
    } else {
      return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
  }

  MediaItem copyWith({
    String? id,
    String? filePath,
    String? fileName,
    MediaType? mediaType,
    DateTime? dateCreated,
    DateTime? dateModified,
    int? fileSize,
    String? album,
    bool? isFavorite,
    bool? isInVault,
    bool? isDeleted,
    DateTime? deleteDate,
    int? width,
    int? height,
    String? thumbnailPath,
  }) {
    return MediaItem(
      id: id ?? this.id,
      filePath: filePath ?? this.filePath,
      fileName: fileName ?? this.fileName,
      mediaType: mediaType ?? this.mediaType,
      dateCreated: dateCreated ?? this.dateCreated,
      dateModified: dateModified ?? this.dateModified,
      fileSize: fileSize ?? this.fileSize,
      album: album ?? this.album,
      isFavorite: isFavorite ?? this.isFavorite,
      isInVault: isInVault ?? this.isInVault,
      isDeleted: isDeleted ?? this.isDeleted,
      deleteDate: deleteDate ?? this.deleteDate,
      width: width ?? this.width,
      height: height ?? this.height,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'filePath': filePath,
      'fileName': fileName,
      'mediaType': mediaType.index,
      'dateCreated': dateCreated.toIso8601String(),
      'dateModified': dateModified.toIso8601String(),
      'fileSize': fileSize,
      'album': album,
      'isFavorite': isFavorite,
      'isInVault': isInVault,
      'isDeleted': isDeleted,
      'deleteDate': deleteDate?.toIso8601String(),
      'width': width,
      'height': height,
      'thumbnailPath': thumbnailPath,
    };
  }

  factory MediaItem.fromMap(Map<String, dynamic> map) {
    return MediaItem(
      id: map['id'] as String,
      filePath: map['filePath'] as String,
      fileName: map['fileName'] as String,
      mediaType: MediaType.values[map['mediaType'] as int],
      dateCreated: DateTime.parse(map['dateCreated'] as String),
      dateModified: DateTime.parse(map['dateModified'] as String),
      fileSize: map['fileSize'] as int,
      album: map['album'] as String?,
      isFavorite: map['isFavorite'] as bool? ?? false,
      isInVault: map['isInVault'] as bool? ?? false,
      isDeleted: map['isDeleted'] as bool? ?? false,
      deleteDate: map['deleteDate'] != null 
          ? DateTime.parse(map['deleteDate'] as String) 
          : null,
      width: map['width'] as int?,
      height: map['height'] as int?,
      thumbnailPath: map['thumbnailPath'] as String?,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MediaItem && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
