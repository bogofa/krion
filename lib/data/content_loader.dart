import 'dart:convert';
import 'package:flutter/services.dart';
import '../core/content.dart';

class ContentLibrary {
  final ContentManifest manifest;
  final Map<String, PromptItem> promptsById;

  const ContentLibrary({
    required this.manifest,
    required this.promptsById,
  });

  int dayIndexForDate(DateTime date) {
    final localDay = DateTime(date.year, date.month, date.day);
    final epochDay = DateTime(
      manifest.epoch.year,
      manifest.epoch.month,
      manifest.epoch.day,
    );
    final diff = localDay.difference(epochDay).inDays;
    if (diff < 0) return 0;
    return diff % manifest.daily.length;
  }

  List<PromptItem> resolveIds(List<String> ids) {
    final result = <PromptItem>[];
    for (final id in ids) {
      final item = promptsById[id];
      if (item != null) result.add(item);
    }
    return result;
  }

  List<PromptItem> dailyPromptsForIndex(int index) {
    final safeIndex = index.clamp(0, manifest.daily.length - 1);
    return resolveIds(manifest.daily[safeIndex]);
  }

  List<PromptItem> endlessPromptsForIndex(int index) {
    final safeIndex = index.clamp(0, manifest.endless.length - 1);
    return resolveIds(manifest.endless[safeIndex]);
  }

  List<PromptItem> themePromptsForIndex(String theme, int index) {
    final sets = manifest.themes[theme] ?? const [];
    if (sets.isEmpty) return const [];
    final safeIndex = index.clamp(0, sets.length - 1);
    return resolveIds(sets[safeIndex]);
  }

  static Future<ContentLibrary> load() async {
    final setsRaw = await rootBundle.loadString('assets/content/sets.json');
    final manifest =
        ContentManifest.fromJson(jsonDecode(setsRaw) as Map<String, dynamic>);

    final promptsById = <String, PromptItem>{};
    for (final file in manifest.files) {
      final raw =
          await rootBundle.loadString('assets/content/prompts/$file.json');
      final list = jsonDecode(raw) as List<dynamic>;
      for (final itemJson in list) {
        final item = PromptItem.fromJson(itemJson as Map<String, dynamic>);
        promptsById[item.id] = item;
      }
    }

    return ContentLibrary(manifest: manifest, promptsById: promptsById);
  }
}
