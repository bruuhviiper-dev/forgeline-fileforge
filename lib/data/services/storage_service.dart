import 'dart:io';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/material.dart' show IconData;

class RootLocation {
  final String name;
  final String path;
  final IconData icon;
  const RootLocation({required this.name, required this.path, required this.icon});
}

class StorageService {
  static const String internalRoot = '/storage/emulated/0';

  static List<RootLocation> get rootLocations => const [
        RootLocation(name: 'Downloads',  path: '/storage/emulated/0/Download',  icon: LucideIcons.download),
        RootLocation(name: 'Documents',  path: '/storage/emulated/0/Documents', icon: LucideIcons.fileText),
        RootLocation(name: 'Pictures',   path: '/storage/emulated/0/Pictures',  icon: LucideIcons.image),
        RootLocation(name: 'DCIM',       path: '/storage/emulated/0/DCIM',      icon: LucideIcons.camera),
        RootLocation(name: 'Music',      path: '/storage/emulated/0/Music',     icon: LucideIcons.music),
        RootLocation(name: 'Movies',     path: '/storage/emulated/0/Movies',    icon: LucideIcons.video),
        RootLocation(name: 'All files',  path: '/storage/emulated/0',           icon: LucideIcons.hardDrive),
      ];

  static Future<bool> hasPermission() async {
    if (!Platform.isAndroid) return true;
    if (await Permission.manageExternalStorage.isGranted) return true;
    return await Permission.storage.isGranted;
  }

  static Future<bool> requestPermission() async {
    if (!Platform.isAndroid) return true;
    var status = await Permission.manageExternalStorage.request();
    if (status.isGranted) return true;
    status = await Permission.storage.request();
    return status.isGranted;
  }

  static Future<bool> openSettings() async {
    return openAppSettings();
  }

  static IconData iconForExtension(String ext) {
    return switch (ext) {
      'pdf'                                        => LucideIcons.fileText,
      'doc' || 'docx' || 'odt'                    => LucideIcons.fileText,
      'xls' || 'xlsx' || 'csv' || 'ods'           => LucideIcons.table2,
      'ppt' || 'pptx' || 'odp'                    => LucideIcons.presentation,
      'jpg' || 'jpeg' || 'png' || 'gif' || 'webp' ||
      'bmp' || 'svg' || 'heic' || 'heif'          => LucideIcons.image,
      'mp4' || 'mov' || 'avi' || 'mkv' || 'webm' ||
      'flv' || 'm4v'                              => LucideIcons.video,
      'mp3' || 'flac' || 'aac' || 'ogg' || 'wav' ||
      'm4a' || 'opus'                             => LucideIcons.music,
      'zip' || 'tar' || 'gz' || 'rar' || '7z'     => LucideIcons.archiveRestore,
      'apk'                                        => LucideIcons.package,
      'txt' || 'md' || 'log'                       => LucideIcons.alignLeft,
      'json' || 'xml' || 'yaml' || 'yml'           => LucideIcons.braces,
      'dart' || 'kt' || 'java' || 'py' || 'js' ||
      'ts' || 'cpp' || 'c' || 'h' || 'swift'      => LucideIcons.code,
      _                                            => LucideIcons.file,
    };
  }

  static bool isImage(String ext) =>
      const {'jpg', 'jpeg', 'png', 'gif', 'webp', 'bmp', 'heic', 'heif'}.contains(ext);
}
