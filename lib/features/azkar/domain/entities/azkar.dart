import 'package:equatable/equatable.dart';

/// Which azkar set to show.
enum AzkarType { morning, evening }

/// The ayat a Quran passage inside a dhikr is: [sura], [firstAyah] to
/// [lastAyah].
class QuranPassageRef extends Equatable {
  final int sura;
  final int firstAyah;
  final int lastAyah;

  const QuranPassageRef({
    required this.sura,
    required this.firstAyah,
    required this.lastAyah,
  });

  @override
  List<Object?> get props => [sura, firstAyah, lastAyah];
}

/// A piece of a dhikr: the book's words, or a Quran passage in the Mushaf's
/// own (KFGQPC) text.
class ZikrPart extends Equatable {
  final String text;

  /// Set when [text] is a Quran passage.
  final QuranPassageRef? quran;

  const ZikrPart({required this.text, this.quran});

  bool get isQuran => quran != null;

  @override
  List<Object?> get props => [text, quran];
}

/// The book's explanation of a word in a dhikr.
class ZikrGloss extends Equatable {
  final String word;
  final String meaning;

  const ZikrGloss({required this.word, required this.meaning});

  @override
  List<Object?> get props => [word, meaning];
}

/// One remembrance, as the book gives it.
class Zikr extends Equatable {
  /// The book's number for it (Hisn al-Muslim numbers its azkar 1-267).
  final int number;

  final List<ZikrPart> parts;

  /// How many times to say it.
  final int count;

  /// The book's own instruction after it, such as "(ثلاثَ مرَّاتٍ)"; empty
  /// when it says nothing.
  final String instruction;

  /// Its virtue (فضل), where the book gives one; empty otherwise.
  final String virtue;

  /// Where it is narrated, as the book cites it.
  final List<String> references;

  /// The book's wording for the evening, where it differs (evening only).
  final List<String> eveningNotes;

  final List<ZikrGloss> glosses;

  const Zikr({
    this.number = 0,
    required this.parts,
    required this.count,
    this.instruction = '',
    this.virtue = '',
    this.references = const [],
    this.eveningNotes = const [],
    this.glosses = const [],
  });

  /// The whole dhikr as one text.
  String get text => parts.map((p) => p.text).join(' ');

  @override
  List<Object?> get props => [
    number,
    parts,
    count,
    instruction,
    virtue,
    references,
    eveningNotes,
    glosses,
  ];
}

/// The opening the book gives the chapter, with its note.
class AzkarPreface extends Equatable {
  final String text;
  final String note;

  const AzkarPreface({required this.text, required this.note});

  @override
  List<Object?> get props => [text, note];
}

/// Where a collection's text comes from, for the screen's credit line.
class AzkarSource extends Equatable {
  final String book;
  final String author;
  final String chapter;
  final String edition;

  const AzkarSource({
    required this.book,
    required this.author,
    required this.chapter,
    required this.edition,
  });

  @override
  List<Object?> get props => [book, author, chapter, edition];
}

/// A titled collection of azkar (morning or evening).
class AzkarCollection extends Equatable {
  final String title;
  final List<Zikr> azkar;
  final AzkarPreface? preface;
  final AzkarSource? source;

  const AzkarCollection({
    required this.title,
    required this.azkar,
    this.preface,
    this.source,
  });

  @override
  List<Object?> get props => [title, azkar, preface, source];
}
