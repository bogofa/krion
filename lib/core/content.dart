import 'tiers.dart';

class AnswerEntry {
  final String display;
  final List<String> aliases;
  final Tier tier;

  const AnswerEntry({
    required this.display,
    required this.aliases,
    required this.tier,
  });
}

class PromptItem {
  final String id;
  final String theme;
  final String text;
  final AnswerEntry gem;
  final String fact;
  final Map<Tier, List<AnswerEntry>> tiers;

  const PromptItem({
    required this.id,
    required this.theme,
    required this.text,
    required this.gem,
    required this.fact,
    required this.tiers,
  });

  List<AnswerEntry> get allEntries {
    final list = <AnswerEntry>[gem];
    for (final entries in tiers.values) {
      list.addAll(entries);
    }
    return list;
  }

  factory PromptItem.fromJson(Map<String, dynamic> json) {
    final gemRaw = json['gem'] as String? ?? '';
    final gemAliases = gemRaw
        .split('|')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final gemEntry = AnswerEntry(
      display: gemAliases.isNotEmpty ? gemAliases.first : gemRaw,
      aliases: gemAliases,
      tier: Tier.gem,
    );

    final rawTiers = json['tiers'] as Map<String, dynamic>? ?? {};
    final parsedTiers = <Tier, List<AnswerEntry>>{};

    for (final entry in rawTiers.entries) {
      final tier = Tier.fromKey(entry.key);
      if (tier == null) continue;
      final value = entry.value as String? ?? '';
      final items = value
          .split(';')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .map((group) {
            final aliases = group
                .split('|')
                .map((a) => a.trim())
                .where((a) => a.isNotEmpty)
                .toList();
            return AnswerEntry(
              display: aliases.first,
              aliases: aliases,
              tier: tier,
            );
          })
          .toList();
      parsedTiers[tier] = items;
    }

    return PromptItem(
      id: json['id'] as String,
      theme: json['theme'] as String? ?? 'general',
      text: json['text'] as String,
      gem: gemEntry,
      fact: json['fact'] as String? ?? '',
      tiers: parsedTiers,
    );
  }
}

class ContentManifest {
  final DateTime epoch;
  final List<String> files;
  final List<List<String>> daily;
  final List<List<String>> endless;
  final Map<String, List<List<String>>> themes;

  const ContentManifest({
    required this.epoch,
    required this.files,
    required this.daily,
    required this.endless,
    required this.themes,
  });

  factory ContentManifest.fromJson(Map<String, dynamic> json) {
    final epochStr = json['epoch'] as String? ?? '2026-10-11';
    final epoch = DateTime.parse(epochStr);
    final files = (json['files'] as List<dynamic>).cast<String>();
    final daily = (json['daily'] as List<dynamic>)
        .map((e) => (e as List<dynamic>).cast<String>())
        .toList();
    final endless = (json['endless'] as List<dynamic>)
        .map((e) => (e as List<dynamic>).cast<String>())
        .toList();
    final rawThemes = json['themes'] as Map<String, dynamic>? ?? {};
    final themes = <String, List<List<String>>>{};
    for (final entry in rawThemes.entries) {
      themes[entry.key] = (entry.value as List<dynamic>)
          .map((e) => (e as List<dynamic>).cast<String>())
          .toList();
    }
    return ContentManifest(
      epoch: epoch,
      files: files,
      daily: daily,
      endless: endless,
      themes: themes,
    );
  }
}
