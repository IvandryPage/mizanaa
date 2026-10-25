// Memperbaiki: "The class 'IconData' can't be extended outside of its library
// because it's a final class" pada material_design_icons_flutter 7.0.7296.
//
// Script ini menyalin package dari pub cache ke packages/material_design_icons_flutter
// lalu mengganti `_MdiIconData(0x...)` menjadi `IconData(0x..., fontFamily, fontPackage)`.
//
// Jalankan SEBELUM `flutter pub get` (cukup butuh Dart, tanpa dependency):
//   dart tool/vendor_mdi.dart
//
// Jika pub cache tidak di lokasi default, set PUB_CACHE, mis. (PowerShell):
//   $env:PUB_CACHE="E:\PubCache"; dart tool/vendor_mdi.dart
import 'dart:io';

const _pkg = 'material_design_icons_flutter';

void main() {
  final cache = Platform.environment['PUB_CACHE'] ??
      (Platform.isWindows
          ? '${Platform.environment['LOCALAPPDATA']}\\Pub\\Cache'
          : '${Platform.environment['HOME']}/.pub-cache');
  final hosted = Directory('$cache${Platform.pathSeparator}hosted'
      '${Platform.pathSeparator}pub.dev');
  if (!hosted.existsSync()) {
    stderr.writeln('Pub cache tidak ditemukan di: ${hosted.path}\n'
        'Set env PUB_CACHE ke folder pub cache Anda.');
    exit(1);
  }

  final candidates = hosted
      .listSync()
      .whereType<Directory>()
      .where((d) => d.uri.pathSegments
          .where((s) => s.isNotEmpty)
          .last
          .startsWith('$_pkg-'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  if (candidates.isEmpty) {
    stderr.writeln('$_pkg belum ada di pub cache. Ubah sementara pubspec ke '
        '"$_pkg: ^7.0.7296", jalankan `flutter pub get`, lalu ulangi script ini.');
    exit(1);
  }
  final src = candidates.last;
  final dst = Directory('packages/$_pkg');
  if (dst.existsSync()) dst.deleteSync(recursive: true);
  _copy(src, dst);

  final mapFile = File('${dst.path}/lib/icon_map.dart');
  var text = mapFile.readAsStringSync();

  // Ambil fontFamily/fontPackage dari definisi class lama (fallback ke default).
  final family = RegExp(r"fontFamily:\s*'([^']+)'").firstMatch(text)?.group(1) ??
      'Material Design Icons';
  final package =
      RegExp(r"fontPackage:\s*'([^']+)'").firstMatch(text)?.group(1) ?? _pkg;

  // Hapus definisi `class _MdiIconData extends IconData { ... }`.
  final classRe = RegExp(
      r'class _MdiIconData extends IconData\s*\{.*?\n\}', dotAll: true);
  if (!classRe.hasMatch(text)) {
    stderr.writeln('Definisi _MdiIconData tidak ditemukan; format package berbeda.');
    exit(1);
  }
  text = text.replaceFirst(classRe, '');

  // Ganti semua pemakaian konstruktor.
  final useRe = RegExp(r'(?:const\s+)?_MdiIconData\(\s*(0x[0-9A-Fa-f]+)\s*\)');
  final count = useRe.allMatches(text).length;
  text = text.replaceAllMapped(
      useRe,
      (m) => "IconData(${m[1]}, fontFamily: '$family', fontPackage: '$package')");

  if (text.contains('_MdiIconData')) {
    stderr.writeln('Masih ada referensi _MdiIconData yang belum tergantikan.');
    exit(1);
  }
  mapFile.writeAsStringSync(text);
  stdout.writeln('OK: patch $count ikon dari ${src.path}\n'
      'font: "$family", package: "$package"\n'
      'Output: ${dst.path}. Sekarang jalankan: flutter clean && flutter pub get');
}

void _copy(Directory from, Directory to) {
  to.createSync(recursive: true);
  for (final e in from.listSync(recursive: false)) {
    final name = e.uri.pathSegments.where((s) => s.isNotEmpty).last;
    if (name == '.dart_tool' || name == '.git') continue;
    if (e is Directory) {
      _copy(e, Directory('${to.path}/$name'));
    } else if (e is File) {
      e.copySync('${to.path}/$name');
    }
  }
}
