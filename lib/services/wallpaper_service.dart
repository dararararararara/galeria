import 'dart:io';
import 'package:wallpaper_manager_flutter/wallpaper_manager_flutter.dart';

class WallpaperService {
  static final WallpaperService _instance = WallpaperService._internal();
  factory WallpaperService() => _instance;
  WallpaperService._internal();

  final WallpaperManagerFlutter _wallpaperManager = WallpaperManagerFlutter();

  /// Establecer imagen como wallpaper del home
  Future<bool> setHomeWallpaper(String imagePath) async {
    try {
      final file = File(imagePath);
      if (!await file.exists()) {
        return false;
      }

      return await _wallpaperManager.setWallpaper(
        file,
        WallpaperManagerFlutter.homeScreen,
      );
    } catch (e) {
      print('Error setting home wallpaper: $e');
      return false;
    }
  }

  /// Establecer imagen como wallpaper del lock screen
  Future<bool> setLockWallpaper(String imagePath) async {
    try {
      final file = File(imagePath);
      if (!await file.exists()) {
        return false;
      }

      return await _wallpaperManager.setWallpaper(
        file,
        WallpaperManagerFlutter.lockScreen,
      );
    } catch (e) {
      print('Error setting lock wallpaper: $e');
      return false;
    }
  }

  /// Establecer imagen como wallpaper en ambas pantallas
  Future<bool> setBothWallpaper(String imagePath) async {
    try {
      final file = File(imagePath);
      if (!await file.exists()) {
        return false;
      }

      return await _wallpaperManager.setWallpaper(
        file,
        WallpaperManagerFlutter.bothScreens,
      );
    } catch (e) {
      print('Error setting both wallpapers: $e');
      return false;
    }
  }
}
