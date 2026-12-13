import '../../domain/entities/azkar.dart';

List<String> _strings(Object? json) =>
    [for (final s in (json as List?) ?? const []) s as String];

/// "2:255-255" (sura:first-last).
QuranPassageRef? _quranRef(Object? json) {
  if (json == null) return null;
  final m = RegExp(r'^(\d+):(\d+)-(\d+)$').firstMatch(json as String);
  if (m == null) throw FormatException('Bad Quran reference: $json');
  return QuranPassageRef(
    sura: int.parse(m[1]!),
    firstAyah: int.parse(m[2]!),
    lastAyah: int.parse(m[3]!),
  );
}

class ZikrModel extends Zikr {
  const ZikrModel({
    super.number,
    required super.parts,
    required super.count,
    super.instruction,
    super.virtue,
    super.references,
    super.eveningNotes,
    super.glosses,
  });

  factory ZikrModel.fromJson(Map<String, dynamic> json) {
    return ZikrModel(
      number: (json['number'] as num?)?.toInt() ?? 0,
      parts: [
        for (final p in json['parts'] as List)
          ZikrPart(
            text: (p as Map)['text'] as String,
            quran: _quranRef(p['quran']),
          ),
      ],
      count: (json['count'] as num?)?.toInt() ?? 1,
      instruction: (json['instruction'] as String?) ?? '',
      virtue: (json['virtue'] as String?) ?? '',
      references: _strings(json['references']),
      eveningNotes: _strings(json['eveningNotes']),
      glosses: [
        for (final g in (json['glosses'] as List?) ?? const [])
          ZikrGloss(
            word: (g as Map)['word'] as String,
            meaning: g['meaning'] as String,
          ),
      ],
    );
  }
}

class AzkarCollectionModel extends AzkarCollection {
  const AzkarCollectionModel({
    required super.title,
    required super.azkar,
    super.preface,
    super.source,
  });

  factory AzkarCollectionModel.fromJson(Map<String, dynamic> json) {
    final preface = json['preface'] as Map<String, dynamic>?;
    final source = json['source'] as Map<String, dynamic>?;
    return AzkarCollectionModel(
      title: (json['title'] as String?) ?? '',
      azkar: [
        for (final e in json['azkar'] as List)
          ZikrModel.fromJson((e as Map).cast<String, dynamic>()),
      ],
      preface: preface == null
          ? null
          : AzkarPreface(
              text: preface['text'] as String,
              note: preface['note'] as String,
            ),
      source: source == null
          ? null
          : AzkarSource(
              book: source['book'] as String,
              author: source['author'] as String,
              chapter: source['chapter'] as String,
              edition: source['edition'] as String,
            ),
    );
  }
}
