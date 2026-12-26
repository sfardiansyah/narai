import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/decoy/domain/decoy_validator.dart';
import 'package:narai/features/note/domain/face.dart';

void main() {
  const validator = DecoyValidator();

  test('keeps three normalized, de-duplicated candidates in order', () {
    final valid = validator.valid(
      face: Face.gloss,
      answer: 'kucing',
      candidates: const ['Anjing', 'anjing', ' Burung ', 'Ikan'],
    );

    expect(valid, ['Anjing', 'Burung', 'Ikan']);
  });

  test('drops the answer and a forbidden homophone', () {
    final valid = validator.valid(
      face: Face.kanji,
      answer: '猫',
      candidates: const ['猫', '描', '苗', '猶'],
      forbidden: const ['苗'],
    );

    expect(valid, ['描', '猶']);
  });

  test('a Reading Decoy must be kana of a comparable length', () {
    final valid = validator.valid(
      face: Face.reading,
      answer: 'ねこ',
      candidates: const ['猫', 'ねこだよ', 'ねご', 'ねか'],
    );

    expect(valid, ['ねご', 'ねか']);
  });

  test('a Reading Decoy stays in the answer script and cannot mix kana', () {
    expect(
      validator.valid(
        face: Face.reading,
        answer: 'パン',
        candidates: const ['ハン', 'バン', 'っパン', 'パンー', 'パン', 'アパン'],
      ),
      ['ハン', 'バン', 'パンー'],
    );
    expect(
      validator.valid(
        face: Face.reading,
        answer: 'ねこ',
        candidates: const ['ねご', 'ネコ', 'ねッこ', 'ねか'],
      ),
      ['ねご', 'ねか'],
    );
  });

  test('a Reading Decoy starts with small kana only when the answer does', () {
    List<String> valid(String answer, List<String> candidates) => validator
        .valid(face: Face.reading, answer: answer, candidates: candidates);

    expect(valid('やま', const ['ゃま', 'っやま', 'やまあ']), ['やまあ']);
    expect(valid('パン', const ['ッパン', 'ァン', 'バン']), ['バン']);
    expect(valid('きって', const ['きつて', 'ぎって']), ['きつて', 'ぎって']);
    expect(valid('って', const ['っで', 'った']), ['っで', 'った']);
  });

  test('a Reading Decoy never has an impossible kana sequence', () {
    const impossible = {
      'わたし': ['んたし'],
      'あまり': ['あっまり', 'あまっり'],
      'かんよ': ['かんょ', 'かんっよ'],
      'へや': ['へゃ'],
      'カメラ': ['カッメラ', 'カメッラ'],
      'アンテナ': ['アッンテナ', 'アンッテナ'],
      'ウーマン': ['ウーーマン', 'ウーッマン'],
      'シェフ': ['サェフ'],
    };
    for (final MapEntry(key: answer, value: candidates) in impossible.entries) {
      expect(
        validator.valid(
          face: Face.reading,
          answer: answer,
          candidates: candidates,
        ),
        isEmpty,
        reason: answer,
      );
    }
    const possible = {
      'カット': ['ガット', 'カッド'],
      'ファン': ['ブァン', 'プァン'],
      'きっぷ': ['ぎっぷ'],
      'きよう': ['きょう'],
    };
    for (final MapEntry(key: answer, value: candidates) in possible.entries) {
      expect(
        validator.valid(
          face: Face.reading,
          answer: answer,
          candidates: candidates,
        ),
        candidates,
        reason: answer,
      );
    }
  });

  test('a Gloss Decoy keeps the script and length band', () {
    final valid = validator.valid(
      face: Face.gloss,
      answer: 'kucing',
      candidates: const [
        '猫',
        'anjing',
        'kucing peliharaan',
        ' sangat panjang sekali melebihi batas',
      ],
    );

    expect(valid, ['anjing']);
  });

  test('an inflected form rejects an alternative answer', () {
    final valid = validator.valid(
      face: Face.gloss,
      answer: 'kucing',
      candidates: const ['kucingan', 'kucing rumahan', 'anjing'],
    );

    expect(valid, ['anjing']);
  });

  test('a Gloss Decoy may have as many senses as the answer', () {
    final valid = validator.valid(
      face: Face.gloss,
      answer: 'mengambil; membawa; menahan',
      candidates: const [
        'memakan; meminum',
        'memakan',
        'memakan; meminum; memasak',
        'mengambil; meminum',
        'meminum; membawa',
      ],
      limit: 5,
    );

    expect(valid, ['memakan; meminum', 'memakan', 'memakan; meminum; memasak']);
  });

  test('a Gloss Decoy cannot add senses beyond the answer', () {
    final valid = validator.valid(
      face: Face.gloss,
      answer: 'kucing',
      candidates: const ['anjing; burung', 'anjing', 'burung; ikan'],
      limit: 5,
    );

    expect(valid, ['anjing']);
  });

  test('a Gloss Decoy stays within 48 characters', () {
    final valid = validator.valid(
      face: Face.gloss,
      answer: 'a' * 100,
      candidates: ['x' * 48, 'y' * 49],
      limit: 5,
    );

    expect(valid, ['x' * 48]);
  });

  test('a Gloss Decoy may share a prefix or one word with the answer', () {
    const cases = {
      'jaminan (utang); agunan; penanggungan': [
        'pinjaman',
        'tabungan',
        'bunga (bank)',
        'tunjangan',
        'penangguhan',
      ],
      'santai; longgar (tidak ketat); perlahan': [
        'tegang; ketat (tidak longgar); cepat',
        'terburu-buru',
      ],
      'menunggu': ['mengganggu', 'meninggalkan', 'menuju'],
      'to go': ['to give', 'to get', 'to grow'],
      'kakak perempuan': ['adik perempuan', 'teman perempuan'],
    };
    for (final MapEntry(key: answer, value: candidates) in cases.entries) {
      expect(
        validator.valid(
          face: Face.gloss,
          answer: answer,
          candidates: candidates,
          limit: 5,
        ),
        candidates,
        reason: answer,
      );
    }
  });

  test('a Gloss Decoy cannot be an inflected or longer form of the answer', () {
    const cases = {
      'makan': ['memakan', 'makanan', 'makan siang'],
      'tulis': ['menulis', 'penulis', 'tulisan'],
      'jaminan': ['menjamin', 'penjaminan'],
      'santai': ['bersantai', 'dengan santai'],
      'berhasil': ['keberhasilan'],
      'isi': ['mengisi'],
      'memperbaiki': ['perbaikan', 'baik'],
      'to eat': ['eating', 'eat'],
    };
    for (final MapEntry(key: answer, value: candidates) in cases.entries) {
      final rejected = <RejectedDecoy>[];
      expect(
        validator.valid(
          face: Face.gloss,
          answer: answer,
          candidates: candidates,
          onRejected: rejected.add,
        ),
        isEmpty,
        reason: answer,
      );
      expect(rejected, [
        for (final item in candidates)
          (item: item, reason: DecoyRejection.overlap),
      ]);
    }
  });

  test('parenthetical context separates a shared base meaning', () {
    final valid = validator.valid(
      face: Face.gloss,
      answer: 'tenggelam (karena tidak bisa berenang)',
      candidates: const [
        'tenggelam (karena berat)',
        'tenggelam (karena tidak bisa berenang)',
        'tenggelam',
        'kucing (karena berat)',
        'terapung',
      ],
      limit: 5,
    );

    expect(valid, [
      'tenggelam (karena berat)',
      'kucing (karena berat)',
      'terapung',
    ]);
  });

  test('a kanji Decoy keeps okurigana but not Latin script', () {
    final valid = validator.valid(
      face: Face.kanji,
      answer: '食べる',
      candidates: const ['倉べる', 'taberu', '養べる', '飲べる'],
    );

    expect(valid, ['倉べる', '養べる', '飲べる']);
  });

  test('a kanji Decoy keeps trailing hiragana in place', () {
    final valid = validator.valid(
      face: Face.kanji,
      answer: '至る',
      candidates: const ['至る', '到る', '致る', '室る', '到', 'る至', '到ろ', '到るる'],
    );

    expect(valid, ['到る', '致る', '室る']);
  });

  test('a kanji Decoy keeps hiragana inside the word in place', () {
    final valid = validator.valid(
      face: Face.kanji,
      answer: '取り戻す',
      candidates: const [
        '取り戻す',
        '耳り戻す',
        '取り戾す',
        '取る戻す',
        '取戻りす',
        '取り戻',
        '取り戻しす',
        '最り戾す',
        '取リ戻ス',
      ],
    );

    expect(valid, ['耳り戻す', '取り戾す', '最り戾す']);
  });

  test(
    'a kanji Decoy keeps an iteration mark and surviving Latin in place',
    () {
      expect(
        validator.valid(
          face: Face.kanji,
          answer: '時々',
          candidates: const ['時々', '日々', '時時'],
        ),
        ['日々'],
      );
      expect(
        validator.valid(
          face: Face.kanji,
          answer: 'T字',
          candidates: const ['T字', 'T宇', 'U字', 'T宁'],
        ),
        ['T宇', 'T宁'],
      );
    },
  );
}
