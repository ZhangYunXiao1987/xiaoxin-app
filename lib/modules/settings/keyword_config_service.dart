/// XiaoXin APP - 热词配置管理
/// 管理 sherpa-onnx KWS 使用的 keywords.txt
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../utils/logger.dart';

class KeywordValidationResult {
  final List<String> errors;

  const KeywordValidationResult(this.errors);

  bool get isValid => errors.isEmpty;
}

class KeywordConfigService {
  static final KeywordConfigService instance = KeywordConfigService._();
  KeywordConfigService._();

  static const String defaultAssetPath = 'assets/models/keywords.txt';
  static const String _customKeywordsKey = 'custom_keywords_enabled';
  static const String _modelsDirName = 'sherpa_models';
  static const String _keywordsFileName = 'keywords.txt';

  static String normalizeKeywordsText(String text) {
    final lines = text
        .replaceAll('\r\n', '\n')
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    return lines.isEmpty ? '' : '${lines.join('\n')}\n';
  }

  static KeywordValidationResult validateKeywordsText(String text) {
    final lines = text.replaceAll('\r\n', '\n').split('\n');
    final errors = <String>[];
    var keywordCount = 0;

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;

      keywordCount++;
      final atIndex = line.indexOf('@');
      if (atIndex < 0) {
        errors.add('第 ${i + 1} 行缺少 @中文热词');
        continue;
      }
      if (line.substring(atIndex + 1).trim().isEmpty) {
        errors.add('第 ${i + 1} 行 @ 后缺少中文热词');
      }
      if (line.substring(0, atIndex).trim().isEmpty) {
        errors.add('第 ${i + 1} 行 @ 前缺少拼音序列');
      }
    }

    if (keywordCount == 0) {
      errors.add('至少保留一个热词');
    }
    return KeywordValidationResult(errors);
  }

  Future<String> get keywordsFilePath async {
    final dir = await _modelsDirectory();
    return '${dir.path}${Platform.pathSeparator}$_keywordsFileName';
  }

  Future<String> loadEditableKeywordsText() async {
    final file = File(await keywordsFilePath);
    if (await file.exists()) {
      return normalizeKeywordsText(await file.readAsString());
    }
    return loadDefaultKeywordsText();
  }

  Future<String> loadDefaultKeywordsText() async {
    final text = await rootBundle.loadString(defaultAssetPath);
    return normalizeKeywordsText(text);
  }

  Future<bool> hasCustomKeywords() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_customKeywordsKey) ?? false;
  }

  Future<void> saveCustomKeywordsText(String text) async {
    final validation = validateKeywordsText(text);
    if (!validation.isValid) {
      throw FormatException(validation.errors.join('\n'));
    }

    await _writeKeywordsFile(normalizeKeywordsText(text));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_customKeywordsKey, true);
    AppLogger.i('Custom keywords saved');
  }

  Future<String> resetToDefaultKeywords() async {
    final text = await loadDefaultKeywordsText();
    await _writeKeywordsFile(text);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_customKeywordsKey, false);
    AppLogger.i('Keywords reset to defaults');
    return text;
  }

  Future<String> ensureRuntimeKeywordsFile() async {
    final file = File(await keywordsFilePath);
    final custom = await hasCustomKeywords();

    if (custom && await file.exists()) {
      AppLogger.d('Using custom keywords file: ${file.path}');
      return file.path;
    }

    final text = await loadDefaultKeywordsText();
    await _writeKeywordsFile(text);

    if (custom) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_customKeywordsKey, false);
      AppLogger.w(
        'Custom keywords flag exists but file is missing; default keywords restored',
      );
    } else {
      AppLogger.d('Default keywords refreshed: ${file.path}');
    }

    return file.path;
  }

  Future<Directory> _modelsDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    return Directory('${appDir.path}${Platform.pathSeparator}$_modelsDirName');
  }

  Future<void> _writeKeywordsFile(String text) async {
    final file = File(await keywordsFilePath);
    await file.parent.create(recursive: true);
    await file.writeAsString(text);
  }
}
