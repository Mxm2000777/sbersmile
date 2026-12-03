import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract final class ProfileAvatars {
  static const maxFileBytes = 20 * 1024 * 1024;
  static const _avatarSize = 160;

  static const _maxUploadBytes = 11 * 1024;
  static String keyFor(String profileId) => 'profile_avatar_v1:demo:$profileId';

  static Future<Uint8List?> read(String key) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final encoded = preferences.getString(key);
      return encoded == null ? null : base64Decode(encoded);
    } catch (_) {
      return null;
    }
  }

  static Future<void> save(String key, Uint8List? bytes) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = bytes == null
        ? await preferences.remove(key)
        : await preferences.setString(key, base64Encode(bytes));
    if (!saved) throw StateError('Could not write the profile photo');
  }

  static Future<Uint8List> thumbnail(
    Uint8List bytes, {
    bool forUpload = false,
  }) async {
    if (bytes.length > maxFileBytes) {
      throw const FormatException('Выберите фото размером до 20 МБ.');
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    ui.Image? source;
    try {
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      if (descriptor.width * descriptor.height > 64 * 1024 * 1024) {
        throw const FormatException('Выберите фото с меньшим разрешением.');
      }
      final width = descriptor.width;
      final height = descriptor.height;
      codec = await descriptor.instantiateCodec(
        targetWidth: width >= height ? math.min(width, _avatarSize * 2) : null,
        targetHeight: height > width ? math.min(height, _avatarSize * 2) : null,
      );
      source = (await codec.getNextFrame()).image;
      for (final size in [_avatarSize, 112, 80, 52]) {
        final png = await _crop(source, size);
        if (!forUpload || png.length <= _maxUploadBytes) return png;
      }
      throw const FormatException('Не удалось уменьшить фото для загрузки.');
    } finally {
      source?.dispose();
      codec?.dispose();
      descriptor?.dispose();
      buffer.dispose();
    }
  }

  static Future<Uint8List> _crop(ui.Image source, int size) async {
    final recorder = ui.PictureRecorder();
    paintImage(
      canvas: ui.Canvas(recorder),
      rect: Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
      image: source,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.medium,
    );
    final picture = recorder.endRecording();
    ui.Image? result;
    try {
      result = await picture.toImage(size, size);
      final png = await result.toByteData(format: ui.ImageByteFormat.png);
      if (png == null) throw StateError('Could not encode the profile photo');
      return png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
    } finally {
      result?.dispose();
      picture.dispose();
    }
  }
}
