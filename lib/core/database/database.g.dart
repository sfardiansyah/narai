// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $DecksTable extends Decks with TableInfo<$DecksTable, DeckRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DecksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _glossLangMeta = const VerificationMeta(
    'glossLang',
  );
  @override
  late final GeneratedColumn<String> glossLang = GeneratedColumn<String>(
    'meaning_lang',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _enabledDirectionsMeta = const VerificationMeta(
    'enabledDirections',
  );
  @override
  late final GeneratedColumn<String> enabledDirections =
      GeneratedColumn<String>(
        'enabled_directions',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    glossLang,
    enabledDirections,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'decks';
  @override
  VerificationContext validateIntegrity(
    Insertable<DeckRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('meaning_lang')) {
      context.handle(
        _glossLangMeta,
        glossLang.isAcceptableOrUnknown(data['meaning_lang']!, _glossLangMeta),
      );
    } else if (isInserting) {
      context.missing(_glossLangMeta);
    }
    if (data.containsKey('enabled_directions')) {
      context.handle(
        _enabledDirectionsMeta,
        enabledDirections.isAcceptableOrUnknown(
          data['enabled_directions']!,
          _enabledDirectionsMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DeckRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeckRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      glossLang: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}meaning_lang'],
      )!,
      enabledDirections: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}enabled_directions'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $DecksTable createAlias(String alias) {
    return $DecksTable(attachedDatabase, alias);
  }
}

class DeckRow extends DataClass implements Insertable<DeckRow> {
  final int id;
  final String name;
  final String glossLang;
  final String enabledDirections;
  final DateTime createdAt;
  const DeckRow({
    required this.id,
    required this.name,
    required this.glossLang,
    required this.enabledDirections,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['meaning_lang'] = Variable<String>(glossLang);
    map['enabled_directions'] = Variable<String>(enabledDirections);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  DecksCompanion toCompanion(bool nullToAbsent) {
    return DecksCompanion(
      id: Value(id),
      name: Value(name),
      glossLang: Value(glossLang),
      enabledDirections: Value(enabledDirections),
      createdAt: Value(createdAt),
    );
  }

  factory DeckRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DeckRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      glossLang: serializer.fromJson<String>(json['glossLang']),
      enabledDirections: serializer.fromJson<String>(json['enabledDirections']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'glossLang': serializer.toJson<String>(glossLang),
      'enabledDirections': serializer.toJson<String>(enabledDirections),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  DeckRow copyWith({
    int? id,
    String? name,
    String? glossLang,
    String? enabledDirections,
    DateTime? createdAt,
  }) => DeckRow(
    id: id ?? this.id,
    name: name ?? this.name,
    glossLang: glossLang ?? this.glossLang,
    enabledDirections: enabledDirections ?? this.enabledDirections,
    createdAt: createdAt ?? this.createdAt,
  );
  DeckRow copyWithCompanion(DecksCompanion data) {
    return DeckRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      glossLang: data.glossLang.present ? data.glossLang.value : this.glossLang,
      enabledDirections: data.enabledDirections.present
          ? data.enabledDirections.value
          : this.enabledDirections,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DeckRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('glossLang: $glossLang, ')
          ..write('enabledDirections: $enabledDirections, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, glossLang, enabledDirections, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DeckRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.glossLang == this.glossLang &&
          other.enabledDirections == this.enabledDirections &&
          other.createdAt == this.createdAt);
}

class DecksCompanion extends UpdateCompanion<DeckRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> glossLang;
  final Value<String> enabledDirections;
  final Value<DateTime> createdAt;
  const DecksCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.glossLang = const Value.absent(),
    this.enabledDirections = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  DecksCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String glossLang,
    this.enabledDirections = const Value.absent(),
    required DateTime createdAt,
  }) : name = Value(name),
       glossLang = Value(glossLang),
       createdAt = Value(createdAt);
  static Insertable<DeckRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? glossLang,
    Expression<String>? enabledDirections,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (glossLang != null) 'meaning_lang': glossLang,
      if (enabledDirections != null) 'enabled_directions': enabledDirections,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  DecksCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? glossLang,
    Value<String>? enabledDirections,
    Value<DateTime>? createdAt,
  }) {
    return DecksCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      glossLang: glossLang ?? this.glossLang,
      enabledDirections: enabledDirections ?? this.enabledDirections,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (glossLang.present) {
      map['meaning_lang'] = Variable<String>(glossLang.value);
    }
    if (enabledDirections.present) {
      map['enabled_directions'] = Variable<String>(enabledDirections.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DecksCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('glossLang: $glossLang, ')
          ..write('enabledDirections: $enabledDirections, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $EntriesTable extends Entries with TableInfo<$EntriesTable, EntryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _deckIdMeta = const VerificationMeta('deckId');
  @override
  late final GeneratedColumn<int> deckId = GeneratedColumn<int>(
    'deck_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES decks (id)',
    ),
  );
  static const VerificationMeta _writingMeta = const VerificationMeta(
    'writing',
  );
  @override
  late final GeneratedColumn<String> writing = GeneratedColumn<String>(
    'writing',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kanjiMeta = const VerificationMeta('kanji');
  @override
  late final GeneratedColumn<String> kanji = GeneratedColumn<String>(
    'kanji',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kanjiEnabledMeta = const VerificationMeta(
    'kanjiEnabled',
  );
  @override
  late final GeneratedColumn<bool> kanjiEnabled = GeneratedColumn<bool>(
    'kanji_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("kanji_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _readingMeta = const VerificationMeta(
    'reading',
  );
  @override
  late final GeneratedColumn<String> reading = GeneratedColumn<String>(
    'reading',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _glossMeta = const VerificationMeta('gloss');
  @override
  late final GeneratedColumn<String> gloss = GeneratedColumn<String>(
    'gloss',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _posMeta = const VerificationMeta('pos');
  @override
  late final GeneratedColumn<String> pos = GeneratedColumn<String>(
    'pos',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _exampleJaMeta = const VerificationMeta(
    'exampleJa',
  );
  @override
  late final GeneratedColumn<String> exampleJa = GeneratedColumn<String>(
    'example_ja',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _exampleTrMeta = const VerificationMeta(
    'exampleTr',
  );
  @override
  late final GeneratedColumn<String> exampleTr = GeneratedColumn<String>(
    'example_tr',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    deckId,
    writing,
    kanji,
    kanjiEnabled,
    reading,
    gloss,
    pos,
    exampleJa,
    exampleTr,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<EntryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('deck_id')) {
      context.handle(
        _deckIdMeta,
        deckId.isAcceptableOrUnknown(data['deck_id']!, _deckIdMeta),
      );
    }
    if (data.containsKey('writing')) {
      context.handle(
        _writingMeta,
        writing.isAcceptableOrUnknown(data['writing']!, _writingMeta),
      );
    } else if (isInserting) {
      context.missing(_writingMeta);
    }
    if (data.containsKey('kanji')) {
      context.handle(
        _kanjiMeta,
        kanji.isAcceptableOrUnknown(data['kanji']!, _kanjiMeta),
      );
    } else if (isInserting) {
      context.missing(_kanjiMeta);
    }
    if (data.containsKey('kanji_enabled')) {
      context.handle(
        _kanjiEnabledMeta,
        kanjiEnabled.isAcceptableOrUnknown(
          data['kanji_enabled']!,
          _kanjiEnabledMeta,
        ),
      );
    }
    if (data.containsKey('reading')) {
      context.handle(
        _readingMeta,
        reading.isAcceptableOrUnknown(data['reading']!, _readingMeta),
      );
    } else if (isInserting) {
      context.missing(_readingMeta);
    }
    if (data.containsKey('gloss')) {
      context.handle(
        _glossMeta,
        gloss.isAcceptableOrUnknown(data['gloss']!, _glossMeta),
      );
    } else if (isInserting) {
      context.missing(_glossMeta);
    }
    if (data.containsKey('pos')) {
      context.handle(
        _posMeta,
        pos.isAcceptableOrUnknown(data['pos']!, _posMeta),
      );
    }
    if (data.containsKey('example_ja')) {
      context.handle(
        _exampleJaMeta,
        exampleJa.isAcceptableOrUnknown(data['example_ja']!, _exampleJaMeta),
      );
    }
    if (data.containsKey('example_tr')) {
      context.handle(
        _exampleTrMeta,
        exampleTr.isAcceptableOrUnknown(data['example_tr']!, _exampleTrMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EntryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EntryRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      deckId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deck_id'],
      ),
      writing: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}writing'],
      )!,
      kanji: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kanji'],
      )!,
      kanjiEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}kanji_enabled'],
      )!,
      reading: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reading'],
      )!,
      gloss: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}gloss'],
      )!,
      pos: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pos'],
      ),
      exampleJa: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}example_ja'],
      ),
      exampleTr: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}example_tr'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $EntriesTable createAlias(String alias) {
    return $EntriesTable(attachedDatabase, alias);
  }
}

class EntryRow extends DataClass implements Insertable<EntryRow> {
  final int id;
  final int? deckId;
  final String writing;
  final String kanji;
  final bool kanjiEnabled;
  final String reading;
  final String gloss;
  final String? pos;
  final String? exampleJa;
  final String? exampleTr;
  final DateTime createdAt;
  const EntryRow({
    required this.id,
    this.deckId,
    required this.writing,
    required this.kanji,
    required this.kanjiEnabled,
    required this.reading,
    required this.gloss,
    this.pos,
    this.exampleJa,
    this.exampleTr,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || deckId != null) {
      map['deck_id'] = Variable<int>(deckId);
    }
    map['writing'] = Variable<String>(writing);
    map['kanji'] = Variable<String>(kanji);
    map['kanji_enabled'] = Variable<bool>(kanjiEnabled);
    map['reading'] = Variable<String>(reading);
    map['gloss'] = Variable<String>(gloss);
    if (!nullToAbsent || pos != null) {
      map['pos'] = Variable<String>(pos);
    }
    if (!nullToAbsent || exampleJa != null) {
      map['example_ja'] = Variable<String>(exampleJa);
    }
    if (!nullToAbsent || exampleTr != null) {
      map['example_tr'] = Variable<String>(exampleTr);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  EntriesCompanion toCompanion(bool nullToAbsent) {
    return EntriesCompanion(
      id: Value(id),
      deckId: deckId == null && nullToAbsent
          ? const Value.absent()
          : Value(deckId),
      writing: Value(writing),
      kanji: Value(kanji),
      kanjiEnabled: Value(kanjiEnabled),
      reading: Value(reading),
      gloss: Value(gloss),
      pos: pos == null && nullToAbsent ? const Value.absent() : Value(pos),
      exampleJa: exampleJa == null && nullToAbsent
          ? const Value.absent()
          : Value(exampleJa),
      exampleTr: exampleTr == null && nullToAbsent
          ? const Value.absent()
          : Value(exampleTr),
      createdAt: Value(createdAt),
    );
  }

  factory EntryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EntryRow(
      id: serializer.fromJson<int>(json['id']),
      deckId: serializer.fromJson<int?>(json['deckId']),
      writing: serializer.fromJson<String>(json['writing']),
      kanji: serializer.fromJson<String>(json['kanji']),
      kanjiEnabled: serializer.fromJson<bool>(json['kanjiEnabled']),
      reading: serializer.fromJson<String>(json['reading']),
      gloss: serializer.fromJson<String>(json['gloss']),
      pos: serializer.fromJson<String?>(json['pos']),
      exampleJa: serializer.fromJson<String?>(json['exampleJa']),
      exampleTr: serializer.fromJson<String?>(json['exampleTr']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'deckId': serializer.toJson<int?>(deckId),
      'writing': serializer.toJson<String>(writing),
      'kanji': serializer.toJson<String>(kanji),
      'kanjiEnabled': serializer.toJson<bool>(kanjiEnabled),
      'reading': serializer.toJson<String>(reading),
      'gloss': serializer.toJson<String>(gloss),
      'pos': serializer.toJson<String?>(pos),
      'exampleJa': serializer.toJson<String?>(exampleJa),
      'exampleTr': serializer.toJson<String?>(exampleTr),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  EntryRow copyWith({
    int? id,
    Value<int?> deckId = const Value.absent(),
    String? writing,
    String? kanji,
    bool? kanjiEnabled,
    String? reading,
    String? gloss,
    Value<String?> pos = const Value.absent(),
    Value<String?> exampleJa = const Value.absent(),
    Value<String?> exampleTr = const Value.absent(),
    DateTime? createdAt,
  }) => EntryRow(
    id: id ?? this.id,
    deckId: deckId.present ? deckId.value : this.deckId,
    writing: writing ?? this.writing,
    kanji: kanji ?? this.kanji,
    kanjiEnabled: kanjiEnabled ?? this.kanjiEnabled,
    reading: reading ?? this.reading,
    gloss: gloss ?? this.gloss,
    pos: pos.present ? pos.value : this.pos,
    exampleJa: exampleJa.present ? exampleJa.value : this.exampleJa,
    exampleTr: exampleTr.present ? exampleTr.value : this.exampleTr,
    createdAt: createdAt ?? this.createdAt,
  );
  EntryRow copyWithCompanion(EntriesCompanion data) {
    return EntryRow(
      id: data.id.present ? data.id.value : this.id,
      deckId: data.deckId.present ? data.deckId.value : this.deckId,
      writing: data.writing.present ? data.writing.value : this.writing,
      kanji: data.kanji.present ? data.kanji.value : this.kanji,
      kanjiEnabled: data.kanjiEnabled.present
          ? data.kanjiEnabled.value
          : this.kanjiEnabled,
      reading: data.reading.present ? data.reading.value : this.reading,
      gloss: data.gloss.present ? data.gloss.value : this.gloss,
      pos: data.pos.present ? data.pos.value : this.pos,
      exampleJa: data.exampleJa.present ? data.exampleJa.value : this.exampleJa,
      exampleTr: data.exampleTr.present ? data.exampleTr.value : this.exampleTr,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EntryRow(')
          ..write('id: $id, ')
          ..write('deckId: $deckId, ')
          ..write('writing: $writing, ')
          ..write('kanji: $kanji, ')
          ..write('kanjiEnabled: $kanjiEnabled, ')
          ..write('reading: $reading, ')
          ..write('gloss: $gloss, ')
          ..write('pos: $pos, ')
          ..write('exampleJa: $exampleJa, ')
          ..write('exampleTr: $exampleTr, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    deckId,
    writing,
    kanji,
    kanjiEnabled,
    reading,
    gloss,
    pos,
    exampleJa,
    exampleTr,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EntryRow &&
          other.id == this.id &&
          other.deckId == this.deckId &&
          other.writing == this.writing &&
          other.kanji == this.kanji &&
          other.kanjiEnabled == this.kanjiEnabled &&
          other.reading == this.reading &&
          other.gloss == this.gloss &&
          other.pos == this.pos &&
          other.exampleJa == this.exampleJa &&
          other.exampleTr == this.exampleTr &&
          other.createdAt == this.createdAt);
}

class EntriesCompanion extends UpdateCompanion<EntryRow> {
  final Value<int> id;
  final Value<int?> deckId;
  final Value<String> writing;
  final Value<String> kanji;
  final Value<bool> kanjiEnabled;
  final Value<String> reading;
  final Value<String> gloss;
  final Value<String?> pos;
  final Value<String?> exampleJa;
  final Value<String?> exampleTr;
  final Value<DateTime> createdAt;
  const EntriesCompanion({
    this.id = const Value.absent(),
    this.deckId = const Value.absent(),
    this.writing = const Value.absent(),
    this.kanji = const Value.absent(),
    this.kanjiEnabled = const Value.absent(),
    this.reading = const Value.absent(),
    this.gloss = const Value.absent(),
    this.pos = const Value.absent(),
    this.exampleJa = const Value.absent(),
    this.exampleTr = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  EntriesCompanion.insert({
    this.id = const Value.absent(),
    this.deckId = const Value.absent(),
    required String writing,
    required String kanji,
    this.kanjiEnabled = const Value.absent(),
    required String reading,
    required String gloss,
    this.pos = const Value.absent(),
    this.exampleJa = const Value.absent(),
    this.exampleTr = const Value.absent(),
    required DateTime createdAt,
  }) : writing = Value(writing),
       kanji = Value(kanji),
       reading = Value(reading),
       gloss = Value(gloss),
       createdAt = Value(createdAt);
  static Insertable<EntryRow> custom({
    Expression<int>? id,
    Expression<int>? deckId,
    Expression<String>? writing,
    Expression<String>? kanji,
    Expression<bool>? kanjiEnabled,
    Expression<String>? reading,
    Expression<String>? gloss,
    Expression<String>? pos,
    Expression<String>? exampleJa,
    Expression<String>? exampleTr,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (deckId != null) 'deck_id': deckId,
      if (writing != null) 'writing': writing,
      if (kanji != null) 'kanji': kanji,
      if (kanjiEnabled != null) 'kanji_enabled': kanjiEnabled,
      if (reading != null) 'reading': reading,
      if (gloss != null) 'gloss': gloss,
      if (pos != null) 'pos': pos,
      if (exampleJa != null) 'example_ja': exampleJa,
      if (exampleTr != null) 'example_tr': exampleTr,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  EntriesCompanion copyWith({
    Value<int>? id,
    Value<int?>? deckId,
    Value<String>? writing,
    Value<String>? kanji,
    Value<bool>? kanjiEnabled,
    Value<String>? reading,
    Value<String>? gloss,
    Value<String?>? pos,
    Value<String?>? exampleJa,
    Value<String?>? exampleTr,
    Value<DateTime>? createdAt,
  }) {
    return EntriesCompanion(
      id: id ?? this.id,
      deckId: deckId ?? this.deckId,
      writing: writing ?? this.writing,
      kanji: kanji ?? this.kanji,
      kanjiEnabled: kanjiEnabled ?? this.kanjiEnabled,
      reading: reading ?? this.reading,
      gloss: gloss ?? this.gloss,
      pos: pos ?? this.pos,
      exampleJa: exampleJa ?? this.exampleJa,
      exampleTr: exampleTr ?? this.exampleTr,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (deckId.present) {
      map['deck_id'] = Variable<int>(deckId.value);
    }
    if (writing.present) {
      map['writing'] = Variable<String>(writing.value);
    }
    if (kanji.present) {
      map['kanji'] = Variable<String>(kanji.value);
    }
    if (kanjiEnabled.present) {
      map['kanji_enabled'] = Variable<bool>(kanjiEnabled.value);
    }
    if (reading.present) {
      map['reading'] = Variable<String>(reading.value);
    }
    if (gloss.present) {
      map['gloss'] = Variable<String>(gloss.value);
    }
    if (pos.present) {
      map['pos'] = Variable<String>(pos.value);
    }
    if (exampleJa.present) {
      map['example_ja'] = Variable<String>(exampleJa.value);
    }
    if (exampleTr.present) {
      map['example_tr'] = Variable<String>(exampleTr.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EntriesCompanion(')
          ..write('id: $id, ')
          ..write('deckId: $deckId, ')
          ..write('writing: $writing, ')
          ..write('kanji: $kanji, ')
          ..write('kanjiEnabled: $kanjiEnabled, ')
          ..write('reading: $reading, ')
          ..write('gloss: $gloss, ')
          ..write('pos: $pos, ')
          ..write('exampleJa: $exampleJa, ')
          ..write('exampleTr: $exampleTr, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $CardsTable extends Cards with TableInfo<$CardsTable, CardRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CardsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<int> entryId = GeneratedColumn<int>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES entries (id)',
    ),
  );
  static const VerificationMeta _promptFaceMeta = const VerificationMeta(
    'promptFace',
  );
  @override
  late final GeneratedColumn<String> promptFace = GeneratedColumn<String>(
    'prompt_face',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _answerFaceMeta = const VerificationMeta(
    'answerFace',
  );
  @override
  late final GeneratedColumn<String> answerFace = GeneratedColumn<String>(
    'answer_face',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dueMeta = const VerificationMeta('due');
  @override
  late final GeneratedColumn<DateTime> due = GeneratedColumn<DateTime>(
    'due',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _stabilityMeta = const VerificationMeta(
    'stability',
  );
  @override
  late final GeneratedColumn<double> stability = GeneratedColumn<double>(
    'stability',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _difficultyMeta = const VerificationMeta(
    'difficulty',
  );
  @override
  late final GeneratedColumn<double> difficulty = GeneratedColumn<double>(
    'difficulty',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _repsMeta = const VerificationMeta('reps');
  @override
  late final GeneratedColumn<int> reps = GeneratedColumn<int>(
    'reps',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _lapsesMeta = const VerificationMeta('lapses');
  @override
  late final GeneratedColumn<int> lapses = GeneratedColumn<int>(
    'lapses',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _stateMeta = const VerificationMeta('state');
  @override
  late final GeneratedColumn<String> state = GeneratedColumn<String>(
    'state',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('new'),
  );
  static const VerificationMeta _lastReviewMeta = const VerificationMeta(
    'lastReview',
  );
  @override
  late final GeneratedColumn<DateTime> lastReview = GeneratedColumn<DateTime>(
    'last_review',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _buriedUntilMeta = const VerificationMeta(
    'buriedUntil',
  );
  @override
  late final GeneratedColumn<DateTime> buriedUntil = GeneratedColumn<DateTime>(
    'buried_until',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unlockedMeta = const VerificationMeta(
    'unlocked',
  );
  @override
  late final GeneratedColumn<bool> unlocked = GeneratedColumn<bool>(
    'unlocked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("unlocked" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _suspendedMeta = const VerificationMeta(
    'suspended',
  );
  @override
  late final GeneratedColumn<bool> suspended = GeneratedColumn<bool>(
    'suspended',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("suspended" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _revisitPendingMeta = const VerificationMeta(
    'revisitPending',
  );
  @override
  late final GeneratedColumn<bool> revisitPending = GeneratedColumn<bool>(
    'revisit_pending',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("revisit_pending" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    entryId,
    promptFace,
    answerFace,
    due,
    stability,
    difficulty,
    reps,
    lapses,
    state,
    lastReview,
    buriedUntil,
    unlocked,
    suspended,
    revisitPending,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cards';
  @override
  VerificationContext validateIntegrity(
    Insertable<CardRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('prompt_face')) {
      context.handle(
        _promptFaceMeta,
        promptFace.isAcceptableOrUnknown(data['prompt_face']!, _promptFaceMeta),
      );
    } else if (isInserting) {
      context.missing(_promptFaceMeta);
    }
    if (data.containsKey('answer_face')) {
      context.handle(
        _answerFaceMeta,
        answerFace.isAcceptableOrUnknown(data['answer_face']!, _answerFaceMeta),
      );
    } else if (isInserting) {
      context.missing(_answerFaceMeta);
    }
    if (data.containsKey('due')) {
      context.handle(
        _dueMeta,
        due.isAcceptableOrUnknown(data['due']!, _dueMeta),
      );
    } else if (isInserting) {
      context.missing(_dueMeta);
    }
    if (data.containsKey('stability')) {
      context.handle(
        _stabilityMeta,
        stability.isAcceptableOrUnknown(data['stability']!, _stabilityMeta),
      );
    }
    if (data.containsKey('difficulty')) {
      context.handle(
        _difficultyMeta,
        difficulty.isAcceptableOrUnknown(data['difficulty']!, _difficultyMeta),
      );
    }
    if (data.containsKey('reps')) {
      context.handle(
        _repsMeta,
        reps.isAcceptableOrUnknown(data['reps']!, _repsMeta),
      );
    }
    if (data.containsKey('lapses')) {
      context.handle(
        _lapsesMeta,
        lapses.isAcceptableOrUnknown(data['lapses']!, _lapsesMeta),
      );
    }
    if (data.containsKey('state')) {
      context.handle(
        _stateMeta,
        state.isAcceptableOrUnknown(data['state']!, _stateMeta),
      );
    }
    if (data.containsKey('last_review')) {
      context.handle(
        _lastReviewMeta,
        lastReview.isAcceptableOrUnknown(data['last_review']!, _lastReviewMeta),
      );
    }
    if (data.containsKey('buried_until')) {
      context.handle(
        _buriedUntilMeta,
        buriedUntil.isAcceptableOrUnknown(
          data['buried_until']!,
          _buriedUntilMeta,
        ),
      );
    }
    if (data.containsKey('unlocked')) {
      context.handle(
        _unlockedMeta,
        unlocked.isAcceptableOrUnknown(data['unlocked']!, _unlockedMeta),
      );
    }
    if (data.containsKey('suspended')) {
      context.handle(
        _suspendedMeta,
        suspended.isAcceptableOrUnknown(data['suspended']!, _suspendedMeta),
      );
    }
    if (data.containsKey('revisit_pending')) {
      context.handle(
        _revisitPendingMeta,
        revisitPending.isAcceptableOrUnknown(
          data['revisit_pending']!,
          _revisitPendingMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CardRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CardRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}entry_id'],
      )!,
      promptFace: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prompt_face'],
      )!,
      answerFace: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}answer_face'],
      )!,
      due: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}due'],
      )!,
      stability: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}stability'],
      ),
      difficulty: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}difficulty'],
      ),
      reps: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}reps'],
      )!,
      lapses: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}lapses'],
      )!,
      state: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}state'],
      )!,
      lastReview: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_review'],
      ),
      buriedUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}buried_until'],
      ),
      unlocked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}unlocked'],
      )!,
      suspended: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}suspended'],
      )!,
      revisitPending: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}revisit_pending'],
      )!,
    );
  }

  @override
  $CardsTable createAlias(String alias) {
    return $CardsTable(attachedDatabase, alias);
  }
}

class CardRow extends DataClass implements Insertable<CardRow> {
  final int id;
  final int entryId;
  final String promptFace;
  final String answerFace;
  final DateTime due;
  final double? stability;
  final double? difficulty;
  final int reps;
  final int lapses;
  final String state;
  final DateTime? lastReview;
  final DateTime? buriedUntil;
  final bool unlocked;
  final bool suspended;
  final bool revisitPending;
  const CardRow({
    required this.id,
    required this.entryId,
    required this.promptFace,
    required this.answerFace,
    required this.due,
    this.stability,
    this.difficulty,
    required this.reps,
    required this.lapses,
    required this.state,
    this.lastReview,
    this.buriedUntil,
    required this.unlocked,
    required this.suspended,
    required this.revisitPending,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['entry_id'] = Variable<int>(entryId);
    map['prompt_face'] = Variable<String>(promptFace);
    map['answer_face'] = Variable<String>(answerFace);
    map['due'] = Variable<DateTime>(due);
    if (!nullToAbsent || stability != null) {
      map['stability'] = Variable<double>(stability);
    }
    if (!nullToAbsent || difficulty != null) {
      map['difficulty'] = Variable<double>(difficulty);
    }
    map['reps'] = Variable<int>(reps);
    map['lapses'] = Variable<int>(lapses);
    map['state'] = Variable<String>(state);
    if (!nullToAbsent || lastReview != null) {
      map['last_review'] = Variable<DateTime>(lastReview);
    }
    if (!nullToAbsent || buriedUntil != null) {
      map['buried_until'] = Variable<DateTime>(buriedUntil);
    }
    map['unlocked'] = Variable<bool>(unlocked);
    map['suspended'] = Variable<bool>(suspended);
    map['revisit_pending'] = Variable<bool>(revisitPending);
    return map;
  }

  CardsCompanion toCompanion(bool nullToAbsent) {
    return CardsCompanion(
      id: Value(id),
      entryId: Value(entryId),
      promptFace: Value(promptFace),
      answerFace: Value(answerFace),
      due: Value(due),
      stability: stability == null && nullToAbsent
          ? const Value.absent()
          : Value(stability),
      difficulty: difficulty == null && nullToAbsent
          ? const Value.absent()
          : Value(difficulty),
      reps: Value(reps),
      lapses: Value(lapses),
      state: Value(state),
      lastReview: lastReview == null && nullToAbsent
          ? const Value.absent()
          : Value(lastReview),
      buriedUntil: buriedUntil == null && nullToAbsent
          ? const Value.absent()
          : Value(buriedUntil),
      unlocked: Value(unlocked),
      suspended: Value(suspended),
      revisitPending: Value(revisitPending),
    );
  }

  factory CardRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CardRow(
      id: serializer.fromJson<int>(json['id']),
      entryId: serializer.fromJson<int>(json['entryId']),
      promptFace: serializer.fromJson<String>(json['promptFace']),
      answerFace: serializer.fromJson<String>(json['answerFace']),
      due: serializer.fromJson<DateTime>(json['due']),
      stability: serializer.fromJson<double?>(json['stability']),
      difficulty: serializer.fromJson<double?>(json['difficulty']),
      reps: serializer.fromJson<int>(json['reps']),
      lapses: serializer.fromJson<int>(json['lapses']),
      state: serializer.fromJson<String>(json['state']),
      lastReview: serializer.fromJson<DateTime?>(json['lastReview']),
      buriedUntil: serializer.fromJson<DateTime?>(json['buriedUntil']),
      unlocked: serializer.fromJson<bool>(json['unlocked']),
      suspended: serializer.fromJson<bool>(json['suspended']),
      revisitPending: serializer.fromJson<bool>(json['revisitPending']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'entryId': serializer.toJson<int>(entryId),
      'promptFace': serializer.toJson<String>(promptFace),
      'answerFace': serializer.toJson<String>(answerFace),
      'due': serializer.toJson<DateTime>(due),
      'stability': serializer.toJson<double?>(stability),
      'difficulty': serializer.toJson<double?>(difficulty),
      'reps': serializer.toJson<int>(reps),
      'lapses': serializer.toJson<int>(lapses),
      'state': serializer.toJson<String>(state),
      'lastReview': serializer.toJson<DateTime?>(lastReview),
      'buriedUntil': serializer.toJson<DateTime?>(buriedUntil),
      'unlocked': serializer.toJson<bool>(unlocked),
      'suspended': serializer.toJson<bool>(suspended),
      'revisitPending': serializer.toJson<bool>(revisitPending),
    };
  }

  CardRow copyWith({
    int? id,
    int? entryId,
    String? promptFace,
    String? answerFace,
    DateTime? due,
    Value<double?> stability = const Value.absent(),
    Value<double?> difficulty = const Value.absent(),
    int? reps,
    int? lapses,
    String? state,
    Value<DateTime?> lastReview = const Value.absent(),
    Value<DateTime?> buriedUntil = const Value.absent(),
    bool? unlocked,
    bool? suspended,
    bool? revisitPending,
  }) => CardRow(
    id: id ?? this.id,
    entryId: entryId ?? this.entryId,
    promptFace: promptFace ?? this.promptFace,
    answerFace: answerFace ?? this.answerFace,
    due: due ?? this.due,
    stability: stability.present ? stability.value : this.stability,
    difficulty: difficulty.present ? difficulty.value : this.difficulty,
    reps: reps ?? this.reps,
    lapses: lapses ?? this.lapses,
    state: state ?? this.state,
    lastReview: lastReview.present ? lastReview.value : this.lastReview,
    buriedUntil: buriedUntil.present ? buriedUntil.value : this.buriedUntil,
    unlocked: unlocked ?? this.unlocked,
    suspended: suspended ?? this.suspended,
    revisitPending: revisitPending ?? this.revisitPending,
  );
  CardRow copyWithCompanion(CardsCompanion data) {
    return CardRow(
      id: data.id.present ? data.id.value : this.id,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      promptFace: data.promptFace.present
          ? data.promptFace.value
          : this.promptFace,
      answerFace: data.answerFace.present
          ? data.answerFace.value
          : this.answerFace,
      due: data.due.present ? data.due.value : this.due,
      stability: data.stability.present ? data.stability.value : this.stability,
      difficulty: data.difficulty.present
          ? data.difficulty.value
          : this.difficulty,
      reps: data.reps.present ? data.reps.value : this.reps,
      lapses: data.lapses.present ? data.lapses.value : this.lapses,
      state: data.state.present ? data.state.value : this.state,
      lastReview: data.lastReview.present
          ? data.lastReview.value
          : this.lastReview,
      buriedUntil: data.buriedUntil.present
          ? data.buriedUntil.value
          : this.buriedUntil,
      unlocked: data.unlocked.present ? data.unlocked.value : this.unlocked,
      suspended: data.suspended.present ? data.suspended.value : this.suspended,
      revisitPending: data.revisitPending.present
          ? data.revisitPending.value
          : this.revisitPending,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CardRow(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('promptFace: $promptFace, ')
          ..write('answerFace: $answerFace, ')
          ..write('due: $due, ')
          ..write('stability: $stability, ')
          ..write('difficulty: $difficulty, ')
          ..write('reps: $reps, ')
          ..write('lapses: $lapses, ')
          ..write('state: $state, ')
          ..write('lastReview: $lastReview, ')
          ..write('buriedUntil: $buriedUntil, ')
          ..write('unlocked: $unlocked, ')
          ..write('suspended: $suspended, ')
          ..write('revisitPending: $revisitPending')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    entryId,
    promptFace,
    answerFace,
    due,
    stability,
    difficulty,
    reps,
    lapses,
    state,
    lastReview,
    buriedUntil,
    unlocked,
    suspended,
    revisitPending,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CardRow &&
          other.id == this.id &&
          other.entryId == this.entryId &&
          other.promptFace == this.promptFace &&
          other.answerFace == this.answerFace &&
          other.due == this.due &&
          other.stability == this.stability &&
          other.difficulty == this.difficulty &&
          other.reps == this.reps &&
          other.lapses == this.lapses &&
          other.state == this.state &&
          other.lastReview == this.lastReview &&
          other.buriedUntil == this.buriedUntil &&
          other.unlocked == this.unlocked &&
          other.suspended == this.suspended &&
          other.revisitPending == this.revisitPending);
}

class CardsCompanion extends UpdateCompanion<CardRow> {
  final Value<int> id;
  final Value<int> entryId;
  final Value<String> promptFace;
  final Value<String> answerFace;
  final Value<DateTime> due;
  final Value<double?> stability;
  final Value<double?> difficulty;
  final Value<int> reps;
  final Value<int> lapses;
  final Value<String> state;
  final Value<DateTime?> lastReview;
  final Value<DateTime?> buriedUntil;
  final Value<bool> unlocked;
  final Value<bool> suspended;
  final Value<bool> revisitPending;
  const CardsCompanion({
    this.id = const Value.absent(),
    this.entryId = const Value.absent(),
    this.promptFace = const Value.absent(),
    this.answerFace = const Value.absent(),
    this.due = const Value.absent(),
    this.stability = const Value.absent(),
    this.difficulty = const Value.absent(),
    this.reps = const Value.absent(),
    this.lapses = const Value.absent(),
    this.state = const Value.absent(),
    this.lastReview = const Value.absent(),
    this.buriedUntil = const Value.absent(),
    this.unlocked = const Value.absent(),
    this.suspended = const Value.absent(),
    this.revisitPending = const Value.absent(),
  });
  CardsCompanion.insert({
    this.id = const Value.absent(),
    required int entryId,
    required String promptFace,
    required String answerFace,
    required DateTime due,
    this.stability = const Value.absent(),
    this.difficulty = const Value.absent(),
    this.reps = const Value.absent(),
    this.lapses = const Value.absent(),
    this.state = const Value.absent(),
    this.lastReview = const Value.absent(),
    this.buriedUntil = const Value.absent(),
    this.unlocked = const Value.absent(),
    this.suspended = const Value.absent(),
    this.revisitPending = const Value.absent(),
  }) : entryId = Value(entryId),
       promptFace = Value(promptFace),
       answerFace = Value(answerFace),
       due = Value(due);
  static Insertable<CardRow> custom({
    Expression<int>? id,
    Expression<int>? entryId,
    Expression<String>? promptFace,
    Expression<String>? answerFace,
    Expression<DateTime>? due,
    Expression<double>? stability,
    Expression<double>? difficulty,
    Expression<int>? reps,
    Expression<int>? lapses,
    Expression<String>? state,
    Expression<DateTime>? lastReview,
    Expression<DateTime>? buriedUntil,
    Expression<bool>? unlocked,
    Expression<bool>? suspended,
    Expression<bool>? revisitPending,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entryId != null) 'entry_id': entryId,
      if (promptFace != null) 'prompt_face': promptFace,
      if (answerFace != null) 'answer_face': answerFace,
      if (due != null) 'due': due,
      if (stability != null) 'stability': stability,
      if (difficulty != null) 'difficulty': difficulty,
      if (reps != null) 'reps': reps,
      if (lapses != null) 'lapses': lapses,
      if (state != null) 'state': state,
      if (lastReview != null) 'last_review': lastReview,
      if (buriedUntil != null) 'buried_until': buriedUntil,
      if (unlocked != null) 'unlocked': unlocked,
      if (suspended != null) 'suspended': suspended,
      if (revisitPending != null) 'revisit_pending': revisitPending,
    });
  }

  CardsCompanion copyWith({
    Value<int>? id,
    Value<int>? entryId,
    Value<String>? promptFace,
    Value<String>? answerFace,
    Value<DateTime>? due,
    Value<double?>? stability,
    Value<double?>? difficulty,
    Value<int>? reps,
    Value<int>? lapses,
    Value<String>? state,
    Value<DateTime?>? lastReview,
    Value<DateTime?>? buriedUntil,
    Value<bool>? unlocked,
    Value<bool>? suspended,
    Value<bool>? revisitPending,
  }) {
    return CardsCompanion(
      id: id ?? this.id,
      entryId: entryId ?? this.entryId,
      promptFace: promptFace ?? this.promptFace,
      answerFace: answerFace ?? this.answerFace,
      due: due ?? this.due,
      stability: stability ?? this.stability,
      difficulty: difficulty ?? this.difficulty,
      reps: reps ?? this.reps,
      lapses: lapses ?? this.lapses,
      state: state ?? this.state,
      lastReview: lastReview ?? this.lastReview,
      buriedUntil: buriedUntil ?? this.buriedUntil,
      unlocked: unlocked ?? this.unlocked,
      suspended: suspended ?? this.suspended,
      revisitPending: revisitPending ?? this.revisitPending,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<int>(entryId.value);
    }
    if (promptFace.present) {
      map['prompt_face'] = Variable<String>(promptFace.value);
    }
    if (answerFace.present) {
      map['answer_face'] = Variable<String>(answerFace.value);
    }
    if (due.present) {
      map['due'] = Variable<DateTime>(due.value);
    }
    if (stability.present) {
      map['stability'] = Variable<double>(stability.value);
    }
    if (difficulty.present) {
      map['difficulty'] = Variable<double>(difficulty.value);
    }
    if (reps.present) {
      map['reps'] = Variable<int>(reps.value);
    }
    if (lapses.present) {
      map['lapses'] = Variable<int>(lapses.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(state.value);
    }
    if (lastReview.present) {
      map['last_review'] = Variable<DateTime>(lastReview.value);
    }
    if (buriedUntil.present) {
      map['buried_until'] = Variable<DateTime>(buriedUntil.value);
    }
    if (unlocked.present) {
      map['unlocked'] = Variable<bool>(unlocked.value);
    }
    if (suspended.present) {
      map['suspended'] = Variable<bool>(suspended.value);
    }
    if (revisitPending.present) {
      map['revisit_pending'] = Variable<bool>(revisitPending.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CardsCompanion(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('promptFace: $promptFace, ')
          ..write('answerFace: $answerFace, ')
          ..write('due: $due, ')
          ..write('stability: $stability, ')
          ..write('difficulty: $difficulty, ')
          ..write('reps: $reps, ')
          ..write('lapses: $lapses, ')
          ..write('state: $state, ')
          ..write('lastReview: $lastReview, ')
          ..write('buriedUntil: $buriedUntil, ')
          ..write('unlocked: $unlocked, ')
          ..write('suspended: $suspended, ')
          ..write('revisitPending: $revisitPending')
          ..write(')'))
        .toString();
  }
}

class $DecoyPoolsTable extends DecoyPools
    with TableInfo<$DecoyPoolsTable, DecoyPoolRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DecoyPoolsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<int> entryId = GeneratedColumn<int>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES entries (id)',
    ),
  );
  static const VerificationMeta _faceMeta = const VerificationMeta('face');
  @override
  late final GeneratedColumn<String> face = GeneratedColumn<String>(
    'field',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _langMeta = const VerificationMeta('lang');
  @override
  late final GeneratedColumn<String> lang = GeneratedColumn<String>(
    'lang',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _itemsMeta = const VerificationMeta('items');
  @override
  late final GeneratedColumn<String> items = GeneratedColumn<String>(
    'items',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _promptVersionMeta = const VerificationMeta(
    'promptVersion',
  );
  @override
  late final GeneratedColumn<String> promptVersion = GeneratedColumn<String>(
    'prompt_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    entryId,
    face,
    lang,
    items,
    status,
    source,
    promptVersion,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'decoy_pools';
  @override
  VerificationContext validateIntegrity(
    Insertable<DecoyPoolRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('field')) {
      context.handle(
        _faceMeta,
        face.isAcceptableOrUnknown(data['field']!, _faceMeta),
      );
    } else if (isInserting) {
      context.missing(_faceMeta);
    }
    if (data.containsKey('lang')) {
      context.handle(
        _langMeta,
        lang.isAcceptableOrUnknown(data['lang']!, _langMeta),
      );
    }
    if (data.containsKey('items')) {
      context.handle(
        _itemsMeta,
        items.isAcceptableOrUnknown(data['items']!, _itemsMeta),
      );
    } else if (isInserting) {
      context.missing(_itemsMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('prompt_version')) {
      context.handle(
        _promptVersionMeta,
        promptVersion.isAcceptableOrUnknown(
          data['prompt_version']!,
          _promptVersionMeta,
        ),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DecoyPoolRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DecoyPoolRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}entry_id'],
      )!,
      face: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}field'],
      )!,
      lang: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lang'],
      )!,
      items: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}items'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      promptVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prompt_version'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $DecoyPoolsTable createAlias(String alias) {
    return $DecoyPoolsTable(attachedDatabase, alias);
  }
}

class DecoyPoolRow extends DataClass implements Insertable<DecoyPoolRow> {
  final int id;
  final int entryId;
  final String face;
  final String lang;
  final String items;
  final String status;
  final String source;
  final String promptVersion;
  final DateTime updatedAt;
  const DecoyPoolRow({
    required this.id,
    required this.entryId,
    required this.face,
    required this.lang,
    required this.items,
    required this.status,
    required this.source,
    required this.promptVersion,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['entry_id'] = Variable<int>(entryId);
    map['field'] = Variable<String>(face);
    map['lang'] = Variable<String>(lang);
    map['items'] = Variable<String>(items);
    map['status'] = Variable<String>(status);
    map['source'] = Variable<String>(source);
    map['prompt_version'] = Variable<String>(promptVersion);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  DecoyPoolsCompanion toCompanion(bool nullToAbsent) {
    return DecoyPoolsCompanion(
      id: Value(id),
      entryId: Value(entryId),
      face: Value(face),
      lang: Value(lang),
      items: Value(items),
      status: Value(status),
      source: Value(source),
      promptVersion: Value(promptVersion),
      updatedAt: Value(updatedAt),
    );
  }

  factory DecoyPoolRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DecoyPoolRow(
      id: serializer.fromJson<int>(json['id']),
      entryId: serializer.fromJson<int>(json['entryId']),
      face: serializer.fromJson<String>(json['face']),
      lang: serializer.fromJson<String>(json['lang']),
      items: serializer.fromJson<String>(json['items']),
      status: serializer.fromJson<String>(json['status']),
      source: serializer.fromJson<String>(json['source']),
      promptVersion: serializer.fromJson<String>(json['promptVersion']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'entryId': serializer.toJson<int>(entryId),
      'face': serializer.toJson<String>(face),
      'lang': serializer.toJson<String>(lang),
      'items': serializer.toJson<String>(items),
      'status': serializer.toJson<String>(status),
      'source': serializer.toJson<String>(source),
      'promptVersion': serializer.toJson<String>(promptVersion),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  DecoyPoolRow copyWith({
    int? id,
    int? entryId,
    String? face,
    String? lang,
    String? items,
    String? status,
    String? source,
    String? promptVersion,
    DateTime? updatedAt,
  }) => DecoyPoolRow(
    id: id ?? this.id,
    entryId: entryId ?? this.entryId,
    face: face ?? this.face,
    lang: lang ?? this.lang,
    items: items ?? this.items,
    status: status ?? this.status,
    source: source ?? this.source,
    promptVersion: promptVersion ?? this.promptVersion,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  DecoyPoolRow copyWithCompanion(DecoyPoolsCompanion data) {
    return DecoyPoolRow(
      id: data.id.present ? data.id.value : this.id,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      face: data.face.present ? data.face.value : this.face,
      lang: data.lang.present ? data.lang.value : this.lang,
      items: data.items.present ? data.items.value : this.items,
      status: data.status.present ? data.status.value : this.status,
      source: data.source.present ? data.source.value : this.source,
      promptVersion: data.promptVersion.present
          ? data.promptVersion.value
          : this.promptVersion,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DecoyPoolRow(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('face: $face, ')
          ..write('lang: $lang, ')
          ..write('items: $items, ')
          ..write('status: $status, ')
          ..write('source: $source, ')
          ..write('promptVersion: $promptVersion, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    entryId,
    face,
    lang,
    items,
    status,
    source,
    promptVersion,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DecoyPoolRow &&
          other.id == this.id &&
          other.entryId == this.entryId &&
          other.face == this.face &&
          other.lang == this.lang &&
          other.items == this.items &&
          other.status == this.status &&
          other.source == this.source &&
          other.promptVersion == this.promptVersion &&
          other.updatedAt == this.updatedAt);
}

class DecoyPoolsCompanion extends UpdateCompanion<DecoyPoolRow> {
  final Value<int> id;
  final Value<int> entryId;
  final Value<String> face;
  final Value<String> lang;
  final Value<String> items;
  final Value<String> status;
  final Value<String> source;
  final Value<String> promptVersion;
  final Value<DateTime> updatedAt;
  const DecoyPoolsCompanion({
    this.id = const Value.absent(),
    this.entryId = const Value.absent(),
    this.face = const Value.absent(),
    this.lang = const Value.absent(),
    this.items = const Value.absent(),
    this.status = const Value.absent(),
    this.source = const Value.absent(),
    this.promptVersion = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  DecoyPoolsCompanion.insert({
    this.id = const Value.absent(),
    required int entryId,
    required String face,
    this.lang = const Value.absent(),
    required String items,
    this.status = const Value.absent(),
    this.source = const Value.absent(),
    this.promptVersion = const Value.absent(),
    required DateTime updatedAt,
  }) : entryId = Value(entryId),
       face = Value(face),
       items = Value(items),
       updatedAt = Value(updatedAt);
  static Insertable<DecoyPoolRow> custom({
    Expression<int>? id,
    Expression<int>? entryId,
    Expression<String>? face,
    Expression<String>? lang,
    Expression<String>? items,
    Expression<String>? status,
    Expression<String>? source,
    Expression<String>? promptVersion,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entryId != null) 'entry_id': entryId,
      if (face != null) 'field': face,
      if (lang != null) 'lang': lang,
      if (items != null) 'items': items,
      if (status != null) 'status': status,
      if (source != null) 'source': source,
      if (promptVersion != null) 'prompt_version': promptVersion,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  DecoyPoolsCompanion copyWith({
    Value<int>? id,
    Value<int>? entryId,
    Value<String>? face,
    Value<String>? lang,
    Value<String>? items,
    Value<String>? status,
    Value<String>? source,
    Value<String>? promptVersion,
    Value<DateTime>? updatedAt,
  }) {
    return DecoyPoolsCompanion(
      id: id ?? this.id,
      entryId: entryId ?? this.entryId,
      face: face ?? this.face,
      lang: lang ?? this.lang,
      items: items ?? this.items,
      status: status ?? this.status,
      source: source ?? this.source,
      promptVersion: promptVersion ?? this.promptVersion,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<int>(entryId.value);
    }
    if (face.present) {
      map['field'] = Variable<String>(face.value);
    }
    if (lang.present) {
      map['lang'] = Variable<String>(lang.value);
    }
    if (items.present) {
      map['items'] = Variable<String>(items.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (promptVersion.present) {
      map['prompt_version'] = Variable<String>(promptVersion.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DecoyPoolsCompanion(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('face: $face, ')
          ..write('lang: $lang, ')
          ..write('items: $items, ')
          ..write('status: $status, ')
          ..write('source: $source, ')
          ..write('promptVersion: $promptVersion, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $DecoyReportsTable extends DecoyReports
    with TableInfo<$DecoyReportsTable, DecoyReportRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DecoyReportsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _poolIdMeta = const VerificationMeta('poolId');
  @override
  late final GeneratedColumn<int> poolId = GeneratedColumn<int>(
    'pool_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES decoy_pools (id)',
    ),
  );
  static const VerificationMeta _itemMeta = const VerificationMeta('item');
  @override
  late final GeneratedColumn<String> item = GeneratedColumn<String>(
    'item',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reportedAtMeta = const VerificationMeta(
    'reportedAt',
  );
  @override
  late final GeneratedColumn<DateTime> reportedAt = GeneratedColumn<DateTime>(
    'reported_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, poolId, item, reportedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'decoy_reports';
  @override
  VerificationContext validateIntegrity(
    Insertable<DecoyReportRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('pool_id')) {
      context.handle(
        _poolIdMeta,
        poolId.isAcceptableOrUnknown(data['pool_id']!, _poolIdMeta),
      );
    } else if (isInserting) {
      context.missing(_poolIdMeta);
    }
    if (data.containsKey('item')) {
      context.handle(
        _itemMeta,
        item.isAcceptableOrUnknown(data['item']!, _itemMeta),
      );
    } else if (isInserting) {
      context.missing(_itemMeta);
    }
    if (data.containsKey('reported_at')) {
      context.handle(
        _reportedAtMeta,
        reportedAt.isAcceptableOrUnknown(data['reported_at']!, _reportedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_reportedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  DecoyReportRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DecoyReportRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      poolId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pool_id'],
      )!,
      item: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item'],
      )!,
      reportedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}reported_at'],
      )!,
    );
  }

  @override
  $DecoyReportsTable createAlias(String alias) {
    return $DecoyReportsTable(attachedDatabase, alias);
  }
}

class DecoyReportRow extends DataClass implements Insertable<DecoyReportRow> {
  final int id;
  final int poolId;
  final String item;
  final DateTime reportedAt;
  const DecoyReportRow({
    required this.id,
    required this.poolId,
    required this.item,
    required this.reportedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['pool_id'] = Variable<int>(poolId);
    map['item'] = Variable<String>(item);
    map['reported_at'] = Variable<DateTime>(reportedAt);
    return map;
  }

  DecoyReportsCompanion toCompanion(bool nullToAbsent) {
    return DecoyReportsCompanion(
      id: Value(id),
      poolId: Value(poolId),
      item: Value(item),
      reportedAt: Value(reportedAt),
    );
  }

  factory DecoyReportRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DecoyReportRow(
      id: serializer.fromJson<int>(json['id']),
      poolId: serializer.fromJson<int>(json['poolId']),
      item: serializer.fromJson<String>(json['item']),
      reportedAt: serializer.fromJson<DateTime>(json['reportedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'poolId': serializer.toJson<int>(poolId),
      'item': serializer.toJson<String>(item),
      'reportedAt': serializer.toJson<DateTime>(reportedAt),
    };
  }

  DecoyReportRow copyWith({
    int? id,
    int? poolId,
    String? item,
    DateTime? reportedAt,
  }) => DecoyReportRow(
    id: id ?? this.id,
    poolId: poolId ?? this.poolId,
    item: item ?? this.item,
    reportedAt: reportedAt ?? this.reportedAt,
  );
  DecoyReportRow copyWithCompanion(DecoyReportsCompanion data) {
    return DecoyReportRow(
      id: data.id.present ? data.id.value : this.id,
      poolId: data.poolId.present ? data.poolId.value : this.poolId,
      item: data.item.present ? data.item.value : this.item,
      reportedAt: data.reportedAt.present
          ? data.reportedAt.value
          : this.reportedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DecoyReportRow(')
          ..write('id: $id, ')
          ..write('poolId: $poolId, ')
          ..write('item: $item, ')
          ..write('reportedAt: $reportedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, poolId, item, reportedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DecoyReportRow &&
          other.id == this.id &&
          other.poolId == this.poolId &&
          other.item == this.item &&
          other.reportedAt == this.reportedAt);
}

class DecoyReportsCompanion extends UpdateCompanion<DecoyReportRow> {
  final Value<int> id;
  final Value<int> poolId;
  final Value<String> item;
  final Value<DateTime> reportedAt;
  const DecoyReportsCompanion({
    this.id = const Value.absent(),
    this.poolId = const Value.absent(),
    this.item = const Value.absent(),
    this.reportedAt = const Value.absent(),
  });
  DecoyReportsCompanion.insert({
    this.id = const Value.absent(),
    required int poolId,
    required String item,
    required DateTime reportedAt,
  }) : poolId = Value(poolId),
       item = Value(item),
       reportedAt = Value(reportedAt);
  static Insertable<DecoyReportRow> custom({
    Expression<int>? id,
    Expression<int>? poolId,
    Expression<String>? item,
    Expression<DateTime>? reportedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (poolId != null) 'pool_id': poolId,
      if (item != null) 'item': item,
      if (reportedAt != null) 'reported_at': reportedAt,
    });
  }

  DecoyReportsCompanion copyWith({
    Value<int>? id,
    Value<int>? poolId,
    Value<String>? item,
    Value<DateTime>? reportedAt,
  }) {
    return DecoyReportsCompanion(
      id: id ?? this.id,
      poolId: poolId ?? this.poolId,
      item: item ?? this.item,
      reportedAt: reportedAt ?? this.reportedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (poolId.present) {
      map['pool_id'] = Variable<int>(poolId.value);
    }
    if (item.present) {
      map['item'] = Variable<String>(item.value);
    }
    if (reportedAt.present) {
      map['reported_at'] = Variable<DateTime>(reportedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DecoyReportsCompanion(')
          ..write('id: $id, ')
          ..write('poolId: $poolId, ')
          ..write('item: $item, ')
          ..write('reportedAt: $reportedAt')
          ..write(')'))
        .toString();
  }
}

class $GenerationJobsTable extends GenerationJobs
    with TableInfo<$GenerationJobsTable, GenerationJobRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GenerationJobsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _entryIdMeta = const VerificationMeta(
    'entryId',
  );
  @override
  late final GeneratedColumn<int> entryId = GeneratedColumn<int>(
    'entry_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES entries (id)',
    ),
  );
  static const VerificationMeta _facesMeta = const VerificationMeta('faces');
  @override
  late final GeneratedColumn<String> faces = GeneratedColumn<String>(
    'fields',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta(
    'attempts',
  );
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _nextRetryAtMeta = const VerificationMeta(
    'nextRetryAt',
  );
  @override
  late final GeneratedColumn<DateTime> nextRetryAt = GeneratedColumn<DateTime>(
    'next_retry_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('pending'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    entryId,
    faces,
    attempts,
    nextRetryAt,
    status,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'generation_jobs';
  @override
  VerificationContext validateIntegrity(
    Insertable<GenerationJobRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('entry_id')) {
      context.handle(
        _entryIdMeta,
        entryId.isAcceptableOrUnknown(data['entry_id']!, _entryIdMeta),
      );
    } else if (isInserting) {
      context.missing(_entryIdMeta);
    }
    if (data.containsKey('fields')) {
      context.handle(
        _facesMeta,
        faces.isAcceptableOrUnknown(data['fields']!, _facesMeta),
      );
    } else if (isInserting) {
      context.missing(_facesMeta);
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    }
    if (data.containsKey('next_retry_at')) {
      context.handle(
        _nextRetryAtMeta,
        nextRetryAt.isAcceptableOrUnknown(
          data['next_retry_at']!,
          _nextRetryAtMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GenerationJobRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GenerationJobRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      entryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}entry_id'],
      )!,
      faces: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fields'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      nextRetryAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_retry_at'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
    );
  }

  @override
  $GenerationJobsTable createAlias(String alias) {
    return $GenerationJobsTable(attachedDatabase, alias);
  }
}

class GenerationJobRow extends DataClass
    implements Insertable<GenerationJobRow> {
  final int id;
  final int entryId;
  final String faces;
  final int attempts;
  final DateTime? nextRetryAt;
  final String status;
  const GenerationJobRow({
    required this.id,
    required this.entryId,
    required this.faces,
    required this.attempts,
    this.nextRetryAt,
    required this.status,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['entry_id'] = Variable<int>(entryId);
    map['fields'] = Variable<String>(faces);
    map['attempts'] = Variable<int>(attempts);
    if (!nullToAbsent || nextRetryAt != null) {
      map['next_retry_at'] = Variable<DateTime>(nextRetryAt);
    }
    map['status'] = Variable<String>(status);
    return map;
  }

  GenerationJobsCompanion toCompanion(bool nullToAbsent) {
    return GenerationJobsCompanion(
      id: Value(id),
      entryId: Value(entryId),
      faces: Value(faces),
      attempts: Value(attempts),
      nextRetryAt: nextRetryAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextRetryAt),
      status: Value(status),
    );
  }

  factory GenerationJobRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GenerationJobRow(
      id: serializer.fromJson<int>(json['id']),
      entryId: serializer.fromJson<int>(json['entryId']),
      faces: serializer.fromJson<String>(json['faces']),
      attempts: serializer.fromJson<int>(json['attempts']),
      nextRetryAt: serializer.fromJson<DateTime?>(json['nextRetryAt']),
      status: serializer.fromJson<String>(json['status']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'entryId': serializer.toJson<int>(entryId),
      'faces': serializer.toJson<String>(faces),
      'attempts': serializer.toJson<int>(attempts),
      'nextRetryAt': serializer.toJson<DateTime?>(nextRetryAt),
      'status': serializer.toJson<String>(status),
    };
  }

  GenerationJobRow copyWith({
    int? id,
    int? entryId,
    String? faces,
    int? attempts,
    Value<DateTime?> nextRetryAt = const Value.absent(),
    String? status,
  }) => GenerationJobRow(
    id: id ?? this.id,
    entryId: entryId ?? this.entryId,
    faces: faces ?? this.faces,
    attempts: attempts ?? this.attempts,
    nextRetryAt: nextRetryAt.present ? nextRetryAt.value : this.nextRetryAt,
    status: status ?? this.status,
  );
  GenerationJobRow copyWithCompanion(GenerationJobsCompanion data) {
    return GenerationJobRow(
      id: data.id.present ? data.id.value : this.id,
      entryId: data.entryId.present ? data.entryId.value : this.entryId,
      faces: data.faces.present ? data.faces.value : this.faces,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      nextRetryAt: data.nextRetryAt.present
          ? data.nextRetryAt.value
          : this.nextRetryAt,
      status: data.status.present ? data.status.value : this.status,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GenerationJobRow(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('faces: $faces, ')
          ..write('attempts: $attempts, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, entryId, faces, attempts, nextRetryAt, status);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GenerationJobRow &&
          other.id == this.id &&
          other.entryId == this.entryId &&
          other.faces == this.faces &&
          other.attempts == this.attempts &&
          other.nextRetryAt == this.nextRetryAt &&
          other.status == this.status);
}

class GenerationJobsCompanion extends UpdateCompanion<GenerationJobRow> {
  final Value<int> id;
  final Value<int> entryId;
  final Value<String> faces;
  final Value<int> attempts;
  final Value<DateTime?> nextRetryAt;
  final Value<String> status;
  const GenerationJobsCompanion({
    this.id = const Value.absent(),
    this.entryId = const Value.absent(),
    this.faces = const Value.absent(),
    this.attempts = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.status = const Value.absent(),
  });
  GenerationJobsCompanion.insert({
    this.id = const Value.absent(),
    required int entryId,
    required String faces,
    this.attempts = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.status = const Value.absent(),
  }) : entryId = Value(entryId),
       faces = Value(faces);
  static Insertable<GenerationJobRow> custom({
    Expression<int>? id,
    Expression<int>? entryId,
    Expression<String>? faces,
    Expression<int>? attempts,
    Expression<DateTime>? nextRetryAt,
    Expression<String>? status,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entryId != null) 'entry_id': entryId,
      if (faces != null) 'fields': faces,
      if (attempts != null) 'attempts': attempts,
      if (nextRetryAt != null) 'next_retry_at': nextRetryAt,
      if (status != null) 'status': status,
    });
  }

  GenerationJobsCompanion copyWith({
    Value<int>? id,
    Value<int>? entryId,
    Value<String>? faces,
    Value<int>? attempts,
    Value<DateTime?>? nextRetryAt,
    Value<String>? status,
  }) {
    return GenerationJobsCompanion(
      id: id ?? this.id,
      entryId: entryId ?? this.entryId,
      faces: faces ?? this.faces,
      attempts: attempts ?? this.attempts,
      nextRetryAt: nextRetryAt ?? this.nextRetryAt,
      status: status ?? this.status,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (entryId.present) {
      map['entry_id'] = Variable<int>(entryId.value);
    }
    if (faces.present) {
      map['fields'] = Variable<String>(faces.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (nextRetryAt.present) {
      map['next_retry_at'] = Variable<DateTime>(nextRetryAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GenerationJobsCompanion(')
          ..write('id: $id, ')
          ..write('entryId: $entryId, ')
          ..write('faces: $faces, ')
          ..write('attempts: $attempts, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('status: $status')
          ..write(')'))
        .toString();
  }
}

class $DecoyCacheTable extends DecoyCache
    with TableInfo<$DecoyCacheTable, DecoyCacheRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DecoyCacheTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _wordMeta = const VerificationMeta('word');
  @override
  late final GeneratedColumn<String> word = GeneratedColumn<String>(
    'word',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _readingMeta = const VerificationMeta(
    'reading',
  );
  @override
  late final GeneratedColumn<String> reading = GeneratedColumn<String>(
    'reading',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _langMeta = const VerificationMeta('lang');
  @override
  late final GeneratedColumn<String> lang = GeneratedColumn<String>(
    'lang',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [word, reading, lang, payload];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'decoy_cache';
  @override
  VerificationContext validateIntegrity(
    Insertable<DecoyCacheRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('word')) {
      context.handle(
        _wordMeta,
        word.isAcceptableOrUnknown(data['word']!, _wordMeta),
      );
    } else if (isInserting) {
      context.missing(_wordMeta);
    }
    if (data.containsKey('reading')) {
      context.handle(
        _readingMeta,
        reading.isAcceptableOrUnknown(data['reading']!, _readingMeta),
      );
    } else if (isInserting) {
      context.missing(_readingMeta);
    }
    if (data.containsKey('lang')) {
      context.handle(
        _langMeta,
        lang.isAcceptableOrUnknown(data['lang']!, _langMeta),
      );
    } else if (isInserting) {
      context.missing(_langMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {word, reading, lang};
  @override
  DecoyCacheRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DecoyCacheRow(
      word: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}word'],
      )!,
      reading: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reading'],
      )!,
      lang: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lang'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
    );
  }

  @override
  $DecoyCacheTable createAlias(String alias) {
    return $DecoyCacheTable(attachedDatabase, alias);
  }
}

class DecoyCacheRow extends DataClass implements Insertable<DecoyCacheRow> {
  final String word;
  final String reading;
  final String lang;
  final String payload;
  const DecoyCacheRow({
    required this.word,
    required this.reading,
    required this.lang,
    required this.payload,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['word'] = Variable<String>(word);
    map['reading'] = Variable<String>(reading);
    map['lang'] = Variable<String>(lang);
    map['payload'] = Variable<String>(payload);
    return map;
  }

  DecoyCacheCompanion toCompanion(bool nullToAbsent) {
    return DecoyCacheCompanion(
      word: Value(word),
      reading: Value(reading),
      lang: Value(lang),
      payload: Value(payload),
    );
  }

  factory DecoyCacheRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DecoyCacheRow(
      word: serializer.fromJson<String>(json['word']),
      reading: serializer.fromJson<String>(json['reading']),
      lang: serializer.fromJson<String>(json['lang']),
      payload: serializer.fromJson<String>(json['payload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'word': serializer.toJson<String>(word),
      'reading': serializer.toJson<String>(reading),
      'lang': serializer.toJson<String>(lang),
      'payload': serializer.toJson<String>(payload),
    };
  }

  DecoyCacheRow copyWith({
    String? word,
    String? reading,
    String? lang,
    String? payload,
  }) => DecoyCacheRow(
    word: word ?? this.word,
    reading: reading ?? this.reading,
    lang: lang ?? this.lang,
    payload: payload ?? this.payload,
  );
  DecoyCacheRow copyWithCompanion(DecoyCacheCompanion data) {
    return DecoyCacheRow(
      word: data.word.present ? data.word.value : this.word,
      reading: data.reading.present ? data.reading.value : this.reading,
      lang: data.lang.present ? data.lang.value : this.lang,
      payload: data.payload.present ? data.payload.value : this.payload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DecoyCacheRow(')
          ..write('word: $word, ')
          ..write('reading: $reading, ')
          ..write('lang: $lang, ')
          ..write('payload: $payload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(word, reading, lang, payload);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DecoyCacheRow &&
          other.word == this.word &&
          other.reading == this.reading &&
          other.lang == this.lang &&
          other.payload == this.payload);
}

class DecoyCacheCompanion extends UpdateCompanion<DecoyCacheRow> {
  final Value<String> word;
  final Value<String> reading;
  final Value<String> lang;
  final Value<String> payload;
  final Value<int> rowid;
  const DecoyCacheCompanion({
    this.word = const Value.absent(),
    this.reading = const Value.absent(),
    this.lang = const Value.absent(),
    this.payload = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DecoyCacheCompanion.insert({
    required String word,
    required String reading,
    required String lang,
    required String payload,
    this.rowid = const Value.absent(),
  }) : word = Value(word),
       reading = Value(reading),
       lang = Value(lang),
       payload = Value(payload);
  static Insertable<DecoyCacheRow> custom({
    Expression<String>? word,
    Expression<String>? reading,
    Expression<String>? lang,
    Expression<String>? payload,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (word != null) 'word': word,
      if (reading != null) 'reading': reading,
      if (lang != null) 'lang': lang,
      if (payload != null) 'payload': payload,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DecoyCacheCompanion copyWith({
    Value<String>? word,
    Value<String>? reading,
    Value<String>? lang,
    Value<String>? payload,
    Value<int>? rowid,
  }) {
    return DecoyCacheCompanion(
      word: word ?? this.word,
      reading: reading ?? this.reading,
      lang: lang ?? this.lang,
      payload: payload ?? this.payload,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (word.present) {
      map['word'] = Variable<String>(word.value);
    }
    if (reading.present) {
      map['reading'] = Variable<String>(reading.value);
    }
    if (lang.present) {
      map['lang'] = Variable<String>(lang.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DecoyCacheCompanion(')
          ..write('word: $word, ')
          ..write('reading: $reading, ')
          ..write('lang: $lang, ')
          ..write('payload: $payload, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ReviewSessionsTable extends ReviewSessions
    with TableInfo<$ReviewSessionsTable, ReviewSessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReviewSessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _roundSizeMeta = const VerificationMeta(
    'roundSize',
  );
  @override
  late final GeneratedColumn<int> roundSize = GeneratedColumn<int>(
    'round_size',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endedAtMeta = const VerificationMeta(
    'endedAt',
  );
  @override
  late final GeneratedColumn<DateTime> endedAt = GeneratedColumn<DateTime>(
    'ended_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, roundSize, startedAt, endedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'review_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReviewSessionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('round_size')) {
      context.handle(
        _roundSizeMeta,
        roundSize.isAcceptableOrUnknown(data['round_size']!, _roundSizeMeta),
      );
    } else if (isInserting) {
      context.missing(_roundSizeMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('ended_at')) {
      context.handle(
        _endedAtMeta,
        endedAt.isAcceptableOrUnknown(data['ended_at']!, _endedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReviewSessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReviewSessionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      roundSize: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}round_size'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      endedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ended_at'],
      ),
    );
  }

  @override
  $ReviewSessionsTable createAlias(String alias) {
    return $ReviewSessionsTable(attachedDatabase, alias);
  }
}

class ReviewSessionRow extends DataClass
    implements Insertable<ReviewSessionRow> {
  final int id;
  final int roundSize;
  final DateTime startedAt;
  final DateTime? endedAt;
  const ReviewSessionRow({
    required this.id,
    required this.roundSize,
    required this.startedAt,
    this.endedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['round_size'] = Variable<int>(roundSize);
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || endedAt != null) {
      map['ended_at'] = Variable<DateTime>(endedAt);
    }
    return map;
  }

  ReviewSessionsCompanion toCompanion(bool nullToAbsent) {
    return ReviewSessionsCompanion(
      id: Value(id),
      roundSize: Value(roundSize),
      startedAt: Value(startedAt),
      endedAt: endedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(endedAt),
    );
  }

  factory ReviewSessionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReviewSessionRow(
      id: serializer.fromJson<int>(json['id']),
      roundSize: serializer.fromJson<int>(json['roundSize']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      endedAt: serializer.fromJson<DateTime?>(json['endedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'roundSize': serializer.toJson<int>(roundSize),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'endedAt': serializer.toJson<DateTime?>(endedAt),
    };
  }

  ReviewSessionRow copyWith({
    int? id,
    int? roundSize,
    DateTime? startedAt,
    Value<DateTime?> endedAt = const Value.absent(),
  }) => ReviewSessionRow(
    id: id ?? this.id,
    roundSize: roundSize ?? this.roundSize,
    startedAt: startedAt ?? this.startedAt,
    endedAt: endedAt.present ? endedAt.value : this.endedAt,
  );
  ReviewSessionRow copyWithCompanion(ReviewSessionsCompanion data) {
    return ReviewSessionRow(
      id: data.id.present ? data.id.value : this.id,
      roundSize: data.roundSize.present ? data.roundSize.value : this.roundSize,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      endedAt: data.endedAt.present ? data.endedAt.value : this.endedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReviewSessionRow(')
          ..write('id: $id, ')
          ..write('roundSize: $roundSize, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, roundSize, startedAt, endedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReviewSessionRow &&
          other.id == this.id &&
          other.roundSize == this.roundSize &&
          other.startedAt == this.startedAt &&
          other.endedAt == this.endedAt);
}

class ReviewSessionsCompanion extends UpdateCompanion<ReviewSessionRow> {
  final Value<int> id;
  final Value<int> roundSize;
  final Value<DateTime> startedAt;
  final Value<DateTime?> endedAt;
  const ReviewSessionsCompanion({
    this.id = const Value.absent(),
    this.roundSize = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.endedAt = const Value.absent(),
  });
  ReviewSessionsCompanion.insert({
    this.id = const Value.absent(),
    required int roundSize,
    required DateTime startedAt,
    this.endedAt = const Value.absent(),
  }) : roundSize = Value(roundSize),
       startedAt = Value(startedAt);
  static Insertable<ReviewSessionRow> custom({
    Expression<int>? id,
    Expression<int>? roundSize,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? endedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (roundSize != null) 'round_size': roundSize,
      if (startedAt != null) 'started_at': startedAt,
      if (endedAt != null) 'ended_at': endedAt,
    });
  }

  ReviewSessionsCompanion copyWith({
    Value<int>? id,
    Value<int>? roundSize,
    Value<DateTime>? startedAt,
    Value<DateTime?>? endedAt,
  }) {
    return ReviewSessionsCompanion(
      id: id ?? this.id,
      roundSize: roundSize ?? this.roundSize,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (roundSize.present) {
      map['round_size'] = Variable<int>(roundSize.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (endedAt.present) {
      map['ended_at'] = Variable<DateTime>(endedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReviewSessionsCompanion(')
          ..write('id: $id, ')
          ..write('roundSize: $roundSize, ')
          ..write('startedAt: $startedAt, ')
          ..write('endedAt: $endedAt')
          ..write(')'))
        .toString();
  }
}

class $ReviewLogsTable extends ReviewLogs
    with TableInfo<$ReviewLogsTable, ReviewLogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReviewLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _cardIdMeta = const VerificationMeta('cardId');
  @override
  late final GeneratedColumn<int> cardId = GeneratedColumn<int>(
    'card_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES cards (id)',
    ),
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<int> sessionId = GeneratedColumn<int>(
    'session_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES review_sessions (id)',
    ),
  );
  static const VerificationMeta _roundNoMeta = const VerificationMeta(
    'roundNo',
  );
  @override
  late final GeneratedColumn<int> roundNo = GeneratedColumn<int>(
    'round_no',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _gradeMeta = const VerificationMeta('grade');
  @override
  late final GeneratedColumn<String> grade = GeneratedColumn<String>(
    'rating',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _correctMeta = const VerificationMeta(
    'correct',
  );
  @override
  late final GeneratedColumn<bool> correct = GeneratedColumn<bool>(
    'correct',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("correct" IN (0, 1))',
    ),
  );
  static const VerificationMeta _chosenOptionMeta = const VerificationMeta(
    'chosenOption',
  );
  @override
  late final GeneratedColumn<String> chosenOption = GeneratedColumn<String>(
    'chosen_option',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _responseMsMeta = const VerificationMeta(
    'responseMs',
  );
  @override
  late final GeneratedColumn<int> responseMs = GeneratedColumn<int>(
    'response_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _guessedMeta = const VerificationMeta(
    'guessed',
  );
  @override
  late final GeneratedColumn<bool> guessed = GeneratedColumn<bool>(
    'guessed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("guessed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _reviewedAtMeta = const VerificationMeta(
    'reviewedAt',
  );
  @override
  late final GeneratedColumn<DateTime> reviewedAt = GeneratedColumn<DateTime>(
    'reviewed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    cardId,
    sessionId,
    roundNo,
    grade,
    correct,
    chosenOption,
    responseMs,
    guessed,
    reviewedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'review_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ReviewLogRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('card_id')) {
      context.handle(
        _cardIdMeta,
        cardId.isAcceptableOrUnknown(data['card_id']!, _cardIdMeta),
      );
    } else if (isInserting) {
      context.missing(_cardIdMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    }
    if (data.containsKey('round_no')) {
      context.handle(
        _roundNoMeta,
        roundNo.isAcceptableOrUnknown(data['round_no']!, _roundNoMeta),
      );
    }
    if (data.containsKey('rating')) {
      context.handle(
        _gradeMeta,
        grade.isAcceptableOrUnknown(data['rating']!, _gradeMeta),
      );
    } else if (isInserting) {
      context.missing(_gradeMeta);
    }
    if (data.containsKey('correct')) {
      context.handle(
        _correctMeta,
        correct.isAcceptableOrUnknown(data['correct']!, _correctMeta),
      );
    } else if (isInserting) {
      context.missing(_correctMeta);
    }
    if (data.containsKey('chosen_option')) {
      context.handle(
        _chosenOptionMeta,
        chosenOption.isAcceptableOrUnknown(
          data['chosen_option']!,
          _chosenOptionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_chosenOptionMeta);
    }
    if (data.containsKey('response_ms')) {
      context.handle(
        _responseMsMeta,
        responseMs.isAcceptableOrUnknown(data['response_ms']!, _responseMsMeta),
      );
    } else if (isInserting) {
      context.missing(_responseMsMeta);
    }
    if (data.containsKey('guessed')) {
      context.handle(
        _guessedMeta,
        guessed.isAcceptableOrUnknown(data['guessed']!, _guessedMeta),
      );
    }
    if (data.containsKey('reviewed_at')) {
      context.handle(
        _reviewedAtMeta,
        reviewedAt.isAcceptableOrUnknown(data['reviewed_at']!, _reviewedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_reviewedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReviewLogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReviewLogRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      cardId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}card_id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}session_id'],
      ),
      roundNo: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}round_no'],
      )!,
      grade: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rating'],
      )!,
      correct: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}correct'],
      )!,
      chosenOption: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}chosen_option'],
      )!,
      responseMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}response_ms'],
      )!,
      guessed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}guessed'],
      )!,
      reviewedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}reviewed_at'],
      )!,
    );
  }

  @override
  $ReviewLogsTable createAlias(String alias) {
    return $ReviewLogsTable(attachedDatabase, alias);
  }
}

class ReviewLogRow extends DataClass implements Insertable<ReviewLogRow> {
  final int id;
  final int cardId;
  final int? sessionId;
  final int roundNo;
  final String grade;
  final bool correct;
  final String chosenOption;
  final int responseMs;
  final bool guessed;
  final DateTime reviewedAt;
  const ReviewLogRow({
    required this.id,
    required this.cardId,
    this.sessionId,
    required this.roundNo,
    required this.grade,
    required this.correct,
    required this.chosenOption,
    required this.responseMs,
    required this.guessed,
    required this.reviewedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['card_id'] = Variable<int>(cardId);
    if (!nullToAbsent || sessionId != null) {
      map['session_id'] = Variable<int>(sessionId);
    }
    map['round_no'] = Variable<int>(roundNo);
    map['rating'] = Variable<String>(grade);
    map['correct'] = Variable<bool>(correct);
    map['chosen_option'] = Variable<String>(chosenOption);
    map['response_ms'] = Variable<int>(responseMs);
    map['guessed'] = Variable<bool>(guessed);
    map['reviewed_at'] = Variable<DateTime>(reviewedAt);
    return map;
  }

  ReviewLogsCompanion toCompanion(bool nullToAbsent) {
    return ReviewLogsCompanion(
      id: Value(id),
      cardId: Value(cardId),
      sessionId: sessionId == null && nullToAbsent
          ? const Value.absent()
          : Value(sessionId),
      roundNo: Value(roundNo),
      grade: Value(grade),
      correct: Value(correct),
      chosenOption: Value(chosenOption),
      responseMs: Value(responseMs),
      guessed: Value(guessed),
      reviewedAt: Value(reviewedAt),
    );
  }

  factory ReviewLogRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReviewLogRow(
      id: serializer.fromJson<int>(json['id']),
      cardId: serializer.fromJson<int>(json['cardId']),
      sessionId: serializer.fromJson<int?>(json['sessionId']),
      roundNo: serializer.fromJson<int>(json['roundNo']),
      grade: serializer.fromJson<String>(json['grade']),
      correct: serializer.fromJson<bool>(json['correct']),
      chosenOption: serializer.fromJson<String>(json['chosenOption']),
      responseMs: serializer.fromJson<int>(json['responseMs']),
      guessed: serializer.fromJson<bool>(json['guessed']),
      reviewedAt: serializer.fromJson<DateTime>(json['reviewedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'cardId': serializer.toJson<int>(cardId),
      'sessionId': serializer.toJson<int?>(sessionId),
      'roundNo': serializer.toJson<int>(roundNo),
      'grade': serializer.toJson<String>(grade),
      'correct': serializer.toJson<bool>(correct),
      'chosenOption': serializer.toJson<String>(chosenOption),
      'responseMs': serializer.toJson<int>(responseMs),
      'guessed': serializer.toJson<bool>(guessed),
      'reviewedAt': serializer.toJson<DateTime>(reviewedAt),
    };
  }

  ReviewLogRow copyWith({
    int? id,
    int? cardId,
    Value<int?> sessionId = const Value.absent(),
    int? roundNo,
    String? grade,
    bool? correct,
    String? chosenOption,
    int? responseMs,
    bool? guessed,
    DateTime? reviewedAt,
  }) => ReviewLogRow(
    id: id ?? this.id,
    cardId: cardId ?? this.cardId,
    sessionId: sessionId.present ? sessionId.value : this.sessionId,
    roundNo: roundNo ?? this.roundNo,
    grade: grade ?? this.grade,
    correct: correct ?? this.correct,
    chosenOption: chosenOption ?? this.chosenOption,
    responseMs: responseMs ?? this.responseMs,
    guessed: guessed ?? this.guessed,
    reviewedAt: reviewedAt ?? this.reviewedAt,
  );
  ReviewLogRow copyWithCompanion(ReviewLogsCompanion data) {
    return ReviewLogRow(
      id: data.id.present ? data.id.value : this.id,
      cardId: data.cardId.present ? data.cardId.value : this.cardId,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      roundNo: data.roundNo.present ? data.roundNo.value : this.roundNo,
      grade: data.grade.present ? data.grade.value : this.grade,
      correct: data.correct.present ? data.correct.value : this.correct,
      chosenOption: data.chosenOption.present
          ? data.chosenOption.value
          : this.chosenOption,
      responseMs: data.responseMs.present
          ? data.responseMs.value
          : this.responseMs,
      guessed: data.guessed.present ? data.guessed.value : this.guessed,
      reviewedAt: data.reviewedAt.present
          ? data.reviewedAt.value
          : this.reviewedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReviewLogRow(')
          ..write('id: $id, ')
          ..write('cardId: $cardId, ')
          ..write('sessionId: $sessionId, ')
          ..write('roundNo: $roundNo, ')
          ..write('grade: $grade, ')
          ..write('correct: $correct, ')
          ..write('chosenOption: $chosenOption, ')
          ..write('responseMs: $responseMs, ')
          ..write('guessed: $guessed, ')
          ..write('reviewedAt: $reviewedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    cardId,
    sessionId,
    roundNo,
    grade,
    correct,
    chosenOption,
    responseMs,
    guessed,
    reviewedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReviewLogRow &&
          other.id == this.id &&
          other.cardId == this.cardId &&
          other.sessionId == this.sessionId &&
          other.roundNo == this.roundNo &&
          other.grade == this.grade &&
          other.correct == this.correct &&
          other.chosenOption == this.chosenOption &&
          other.responseMs == this.responseMs &&
          other.guessed == this.guessed &&
          other.reviewedAt == this.reviewedAt);
}

class ReviewLogsCompanion extends UpdateCompanion<ReviewLogRow> {
  final Value<int> id;
  final Value<int> cardId;
  final Value<int?> sessionId;
  final Value<int> roundNo;
  final Value<String> grade;
  final Value<bool> correct;
  final Value<String> chosenOption;
  final Value<int> responseMs;
  final Value<bool> guessed;
  final Value<DateTime> reviewedAt;
  const ReviewLogsCompanion({
    this.id = const Value.absent(),
    this.cardId = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.roundNo = const Value.absent(),
    this.grade = const Value.absent(),
    this.correct = const Value.absent(),
    this.chosenOption = const Value.absent(),
    this.responseMs = const Value.absent(),
    this.guessed = const Value.absent(),
    this.reviewedAt = const Value.absent(),
  });
  ReviewLogsCompanion.insert({
    this.id = const Value.absent(),
    required int cardId,
    this.sessionId = const Value.absent(),
    this.roundNo = const Value.absent(),
    required String grade,
    required bool correct,
    required String chosenOption,
    required int responseMs,
    this.guessed = const Value.absent(),
    required DateTime reviewedAt,
  }) : cardId = Value(cardId),
       grade = Value(grade),
       correct = Value(correct),
       chosenOption = Value(chosenOption),
       responseMs = Value(responseMs),
       reviewedAt = Value(reviewedAt);
  static Insertable<ReviewLogRow> custom({
    Expression<int>? id,
    Expression<int>? cardId,
    Expression<int>? sessionId,
    Expression<int>? roundNo,
    Expression<String>? grade,
    Expression<bool>? correct,
    Expression<String>? chosenOption,
    Expression<int>? responseMs,
    Expression<bool>? guessed,
    Expression<DateTime>? reviewedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (cardId != null) 'card_id': cardId,
      if (sessionId != null) 'session_id': sessionId,
      if (roundNo != null) 'round_no': roundNo,
      if (grade != null) 'rating': grade,
      if (correct != null) 'correct': correct,
      if (chosenOption != null) 'chosen_option': chosenOption,
      if (responseMs != null) 'response_ms': responseMs,
      if (guessed != null) 'guessed': guessed,
      if (reviewedAt != null) 'reviewed_at': reviewedAt,
    });
  }

  ReviewLogsCompanion copyWith({
    Value<int>? id,
    Value<int>? cardId,
    Value<int?>? sessionId,
    Value<int>? roundNo,
    Value<String>? grade,
    Value<bool>? correct,
    Value<String>? chosenOption,
    Value<int>? responseMs,
    Value<bool>? guessed,
    Value<DateTime>? reviewedAt,
  }) {
    return ReviewLogsCompanion(
      id: id ?? this.id,
      cardId: cardId ?? this.cardId,
      sessionId: sessionId ?? this.sessionId,
      roundNo: roundNo ?? this.roundNo,
      grade: grade ?? this.grade,
      correct: correct ?? this.correct,
      chosenOption: chosenOption ?? this.chosenOption,
      responseMs: responseMs ?? this.responseMs,
      guessed: guessed ?? this.guessed,
      reviewedAt: reviewedAt ?? this.reviewedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (cardId.present) {
      map['card_id'] = Variable<int>(cardId.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<int>(sessionId.value);
    }
    if (roundNo.present) {
      map['round_no'] = Variable<int>(roundNo.value);
    }
    if (grade.present) {
      map['rating'] = Variable<String>(grade.value);
    }
    if (correct.present) {
      map['correct'] = Variable<bool>(correct.value);
    }
    if (chosenOption.present) {
      map['chosen_option'] = Variable<String>(chosenOption.value);
    }
    if (responseMs.present) {
      map['response_ms'] = Variable<int>(responseMs.value);
    }
    if (guessed.present) {
      map['guessed'] = Variable<bool>(guessed.value);
    }
    if (reviewedAt.present) {
      map['reviewed_at'] = Variable<DateTime>(reviewedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReviewLogsCompanion(')
          ..write('id: $id, ')
          ..write('cardId: $cardId, ')
          ..write('sessionId: $sessionId, ')
          ..write('roundNo: $roundNo, ')
          ..write('grade: $grade, ')
          ..write('correct: $correct, ')
          ..write('chosenOption: $chosenOption, ')
          ..write('responseMs: $responseMs, ')
          ..write('guessed: $guessed, ')
          ..write('reviewedAt: $reviewedAt')
          ..write(')'))
        .toString();
  }
}

class $LlmProvidersTable extends LlmProviders
    with TableInfo<$LlmProvidersTable, LlmProviderRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LlmProvidersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _baseUrlMeta = const VerificationMeta(
    'baseUrl',
  );
  @override
  late final GeneratedColumn<String> baseUrl = GeneratedColumn<String>(
    'base_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _defaultModelMeta = const VerificationMeta(
    'defaultModel',
  );
  @override
  late final GeneratedColumn<String> defaultModel = GeneratedColumn<String>(
    'default_model',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _priorityMeta = const VerificationMeta(
    'priority',
  );
  @override
  late final GeneratedColumn<int> priority = GeneratedColumn<int>(
    'priority',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _dailyTokenCapMeta = const VerificationMeta(
    'dailyTokenCap',
  );
  @override
  late final GeneratedColumn<int> dailyTokenCap = GeneratedColumn<int>(
    'daily_token_cap',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dailyCostCapMeta = const VerificationMeta(
    'dailyCostCap',
  );
  @override
  late final GeneratedColumn<double> dailyCostCap = GeneratedColumn<double>(
    'daily_cost_cap',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _aiConsentedMeta = const VerificationMeta(
    'aiConsented',
  );
  @override
  late final GeneratedColumn<bool> aiConsented = GeneratedColumn<bool>(
    'ai_consented',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("ai_consented" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    type,
    label,
    baseUrl,
    defaultModel,
    priority,
    enabled,
    dailyTokenCap,
    dailyCostCap,
    aiConsented,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'llm_providers';
  @override
  VerificationContext validateIntegrity(
    Insertable<LlmProviderRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('base_url')) {
      context.handle(
        _baseUrlMeta,
        baseUrl.isAcceptableOrUnknown(data['base_url']!, _baseUrlMeta),
      );
    }
    if (data.containsKey('default_model')) {
      context.handle(
        _defaultModelMeta,
        defaultModel.isAcceptableOrUnknown(
          data['default_model']!,
          _defaultModelMeta,
        ),
      );
    }
    if (data.containsKey('priority')) {
      context.handle(
        _priorityMeta,
        priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta),
      );
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    }
    if (data.containsKey('daily_token_cap')) {
      context.handle(
        _dailyTokenCapMeta,
        dailyTokenCap.isAcceptableOrUnknown(
          data['daily_token_cap']!,
          _dailyTokenCapMeta,
        ),
      );
    }
    if (data.containsKey('daily_cost_cap')) {
      context.handle(
        _dailyCostCapMeta,
        dailyCostCap.isAcceptableOrUnknown(
          data['daily_cost_cap']!,
          _dailyCostCapMeta,
        ),
      );
    }
    if (data.containsKey('ai_consented')) {
      context.handle(
        _aiConsentedMeta,
        aiConsented.isAcceptableOrUnknown(
          data['ai_consented']!,
          _aiConsentedMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LlmProviderRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LlmProviderRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      baseUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_url'],
      ),
      defaultModel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}default_model'],
      ),
      priority: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}priority'],
      )!,
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      dailyTokenCap: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}daily_token_cap'],
      ),
      dailyCostCap: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}daily_cost_cap'],
      ),
      aiConsented: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}ai_consented'],
      )!,
    );
  }

  @override
  $LlmProvidersTable createAlias(String alias) {
    return $LlmProvidersTable(attachedDatabase, alias);
  }
}

class LlmProviderRow extends DataClass implements Insertable<LlmProviderRow> {
  final int id;
  final String type;
  final String label;
  final String? baseUrl;
  final String? defaultModel;
  final int priority;
  final bool enabled;
  final int? dailyTokenCap;
  final double? dailyCostCap;

  /// Set after the user accepts the AI data-sharing notice for this provider.
  final bool aiConsented;
  const LlmProviderRow({
    required this.id,
    required this.type,
    required this.label,
    this.baseUrl,
    this.defaultModel,
    required this.priority,
    required this.enabled,
    this.dailyTokenCap,
    this.dailyCostCap,
    required this.aiConsented,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['type'] = Variable<String>(type);
    map['label'] = Variable<String>(label);
    if (!nullToAbsent || baseUrl != null) {
      map['base_url'] = Variable<String>(baseUrl);
    }
    if (!nullToAbsent || defaultModel != null) {
      map['default_model'] = Variable<String>(defaultModel);
    }
    map['priority'] = Variable<int>(priority);
    map['enabled'] = Variable<bool>(enabled);
    if (!nullToAbsent || dailyTokenCap != null) {
      map['daily_token_cap'] = Variable<int>(dailyTokenCap);
    }
    if (!nullToAbsent || dailyCostCap != null) {
      map['daily_cost_cap'] = Variable<double>(dailyCostCap);
    }
    map['ai_consented'] = Variable<bool>(aiConsented);
    return map;
  }

  LlmProvidersCompanion toCompanion(bool nullToAbsent) {
    return LlmProvidersCompanion(
      id: Value(id),
      type: Value(type),
      label: Value(label),
      baseUrl: baseUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(baseUrl),
      defaultModel: defaultModel == null && nullToAbsent
          ? const Value.absent()
          : Value(defaultModel),
      priority: Value(priority),
      enabled: Value(enabled),
      dailyTokenCap: dailyTokenCap == null && nullToAbsent
          ? const Value.absent()
          : Value(dailyTokenCap),
      dailyCostCap: dailyCostCap == null && nullToAbsent
          ? const Value.absent()
          : Value(dailyCostCap),
      aiConsented: Value(aiConsented),
    );
  }

  factory LlmProviderRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LlmProviderRow(
      id: serializer.fromJson<int>(json['id']),
      type: serializer.fromJson<String>(json['type']),
      label: serializer.fromJson<String>(json['label']),
      baseUrl: serializer.fromJson<String?>(json['baseUrl']),
      defaultModel: serializer.fromJson<String?>(json['defaultModel']),
      priority: serializer.fromJson<int>(json['priority']),
      enabled: serializer.fromJson<bool>(json['enabled']),
      dailyTokenCap: serializer.fromJson<int?>(json['dailyTokenCap']),
      dailyCostCap: serializer.fromJson<double?>(json['dailyCostCap']),
      aiConsented: serializer.fromJson<bool>(json['aiConsented']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'type': serializer.toJson<String>(type),
      'label': serializer.toJson<String>(label),
      'baseUrl': serializer.toJson<String?>(baseUrl),
      'defaultModel': serializer.toJson<String?>(defaultModel),
      'priority': serializer.toJson<int>(priority),
      'enabled': serializer.toJson<bool>(enabled),
      'dailyTokenCap': serializer.toJson<int?>(dailyTokenCap),
      'dailyCostCap': serializer.toJson<double?>(dailyCostCap),
      'aiConsented': serializer.toJson<bool>(aiConsented),
    };
  }

  LlmProviderRow copyWith({
    int? id,
    String? type,
    String? label,
    Value<String?> baseUrl = const Value.absent(),
    Value<String?> defaultModel = const Value.absent(),
    int? priority,
    bool? enabled,
    Value<int?> dailyTokenCap = const Value.absent(),
    Value<double?> dailyCostCap = const Value.absent(),
    bool? aiConsented,
  }) => LlmProviderRow(
    id: id ?? this.id,
    type: type ?? this.type,
    label: label ?? this.label,
    baseUrl: baseUrl.present ? baseUrl.value : this.baseUrl,
    defaultModel: defaultModel.present ? defaultModel.value : this.defaultModel,
    priority: priority ?? this.priority,
    enabled: enabled ?? this.enabled,
    dailyTokenCap: dailyTokenCap.present
        ? dailyTokenCap.value
        : this.dailyTokenCap,
    dailyCostCap: dailyCostCap.present ? dailyCostCap.value : this.dailyCostCap,
    aiConsented: aiConsented ?? this.aiConsented,
  );
  LlmProviderRow copyWithCompanion(LlmProvidersCompanion data) {
    return LlmProviderRow(
      id: data.id.present ? data.id.value : this.id,
      type: data.type.present ? data.type.value : this.type,
      label: data.label.present ? data.label.value : this.label,
      baseUrl: data.baseUrl.present ? data.baseUrl.value : this.baseUrl,
      defaultModel: data.defaultModel.present
          ? data.defaultModel.value
          : this.defaultModel,
      priority: data.priority.present ? data.priority.value : this.priority,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      dailyTokenCap: data.dailyTokenCap.present
          ? data.dailyTokenCap.value
          : this.dailyTokenCap,
      dailyCostCap: data.dailyCostCap.present
          ? data.dailyCostCap.value
          : this.dailyCostCap,
      aiConsented: data.aiConsented.present
          ? data.aiConsented.value
          : this.aiConsented,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LlmProviderRow(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('label: $label, ')
          ..write('baseUrl: $baseUrl, ')
          ..write('defaultModel: $defaultModel, ')
          ..write('priority: $priority, ')
          ..write('enabled: $enabled, ')
          ..write('dailyTokenCap: $dailyTokenCap, ')
          ..write('dailyCostCap: $dailyCostCap, ')
          ..write('aiConsented: $aiConsented')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    type,
    label,
    baseUrl,
    defaultModel,
    priority,
    enabled,
    dailyTokenCap,
    dailyCostCap,
    aiConsented,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LlmProviderRow &&
          other.id == this.id &&
          other.type == this.type &&
          other.label == this.label &&
          other.baseUrl == this.baseUrl &&
          other.defaultModel == this.defaultModel &&
          other.priority == this.priority &&
          other.enabled == this.enabled &&
          other.dailyTokenCap == this.dailyTokenCap &&
          other.dailyCostCap == this.dailyCostCap &&
          other.aiConsented == this.aiConsented);
}

class LlmProvidersCompanion extends UpdateCompanion<LlmProviderRow> {
  final Value<int> id;
  final Value<String> type;
  final Value<String> label;
  final Value<String?> baseUrl;
  final Value<String?> defaultModel;
  final Value<int> priority;
  final Value<bool> enabled;
  final Value<int?> dailyTokenCap;
  final Value<double?> dailyCostCap;
  final Value<bool> aiConsented;
  const LlmProvidersCompanion({
    this.id = const Value.absent(),
    this.type = const Value.absent(),
    this.label = const Value.absent(),
    this.baseUrl = const Value.absent(),
    this.defaultModel = const Value.absent(),
    this.priority = const Value.absent(),
    this.enabled = const Value.absent(),
    this.dailyTokenCap = const Value.absent(),
    this.dailyCostCap = const Value.absent(),
    this.aiConsented = const Value.absent(),
  });
  LlmProvidersCompanion.insert({
    this.id = const Value.absent(),
    required String type,
    required String label,
    this.baseUrl = const Value.absent(),
    this.defaultModel = const Value.absent(),
    this.priority = const Value.absent(),
    this.enabled = const Value.absent(),
    this.dailyTokenCap = const Value.absent(),
    this.dailyCostCap = const Value.absent(),
    this.aiConsented = const Value.absent(),
  }) : type = Value(type),
       label = Value(label);
  static Insertable<LlmProviderRow> custom({
    Expression<int>? id,
    Expression<String>? type,
    Expression<String>? label,
    Expression<String>? baseUrl,
    Expression<String>? defaultModel,
    Expression<int>? priority,
    Expression<bool>? enabled,
    Expression<int>? dailyTokenCap,
    Expression<double>? dailyCostCap,
    Expression<bool>? aiConsented,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (type != null) 'type': type,
      if (label != null) 'label': label,
      if (baseUrl != null) 'base_url': baseUrl,
      if (defaultModel != null) 'default_model': defaultModel,
      if (priority != null) 'priority': priority,
      if (enabled != null) 'enabled': enabled,
      if (dailyTokenCap != null) 'daily_token_cap': dailyTokenCap,
      if (dailyCostCap != null) 'daily_cost_cap': dailyCostCap,
      if (aiConsented != null) 'ai_consented': aiConsented,
    });
  }

  LlmProvidersCompanion copyWith({
    Value<int>? id,
    Value<String>? type,
    Value<String>? label,
    Value<String?>? baseUrl,
    Value<String?>? defaultModel,
    Value<int>? priority,
    Value<bool>? enabled,
    Value<int?>? dailyTokenCap,
    Value<double?>? dailyCostCap,
    Value<bool>? aiConsented,
  }) {
    return LlmProvidersCompanion(
      id: id ?? this.id,
      type: type ?? this.type,
      label: label ?? this.label,
      baseUrl: baseUrl ?? this.baseUrl,
      defaultModel: defaultModel ?? this.defaultModel,
      priority: priority ?? this.priority,
      enabled: enabled ?? this.enabled,
      dailyTokenCap: dailyTokenCap ?? this.dailyTokenCap,
      dailyCostCap: dailyCostCap ?? this.dailyCostCap,
      aiConsented: aiConsented ?? this.aiConsented,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (baseUrl.present) {
      map['base_url'] = Variable<String>(baseUrl.value);
    }
    if (defaultModel.present) {
      map['default_model'] = Variable<String>(defaultModel.value);
    }
    if (priority.present) {
      map['priority'] = Variable<int>(priority.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (dailyTokenCap.present) {
      map['daily_token_cap'] = Variable<int>(dailyTokenCap.value);
    }
    if (dailyCostCap.present) {
      map['daily_cost_cap'] = Variable<double>(dailyCostCap.value);
    }
    if (aiConsented.present) {
      map['ai_consented'] = Variable<bool>(aiConsented.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LlmProvidersCompanion(')
          ..write('id: $id, ')
          ..write('type: $type, ')
          ..write('label: $label, ')
          ..write('baseUrl: $baseUrl, ')
          ..write('defaultModel: $defaultModel, ')
          ..write('priority: $priority, ')
          ..write('enabled: $enabled, ')
          ..write('dailyTokenCap: $dailyTokenCap, ')
          ..write('dailyCostCap: $dailyCostCap, ')
          ..write('aiConsented: $aiConsented')
          ..write(')'))
        .toString();
  }
}

class $LlmUsageTable extends LlmUsage
    with TableInfo<$LlmUsageTable, LlmUsageRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LlmUsageTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _providerIdMeta = const VerificationMeta(
    'providerId',
  );
  @override
  late final GeneratedColumn<int> providerId = GeneratedColumn<int>(
    'provider_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES llm_providers (id)',
    ),
  );
  static const VerificationMeta _taskMeta = const VerificationMeta('task');
  @override
  late final GeneratedColumn<String> task = GeneratedColumn<String>(
    'task',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _inputTokensMeta = const VerificationMeta(
    'inputTokens',
  );
  @override
  late final GeneratedColumn<int> inputTokens = GeneratedColumn<int>(
    'input_tokens',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _cachedTokensMeta = const VerificationMeta(
    'cachedTokens',
  );
  @override
  late final GeneratedColumn<int> cachedTokens = GeneratedColumn<int>(
    'cached_tokens',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _outputTokensMeta = const VerificationMeta(
    'outputTokens',
  );
  @override
  late final GeneratedColumn<int> outputTokens = GeneratedColumn<int>(
    'output_tokens',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    providerId,
    task,
    inputTokens,
    cachedTokens,
    outputTokens,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'llm_usage';
  @override
  VerificationContext validateIntegrity(
    Insertable<LlmUsageRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('provider_id')) {
      context.handle(
        _providerIdMeta,
        providerId.isAcceptableOrUnknown(data['provider_id']!, _providerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_providerIdMeta);
    }
    if (data.containsKey('task')) {
      context.handle(
        _taskMeta,
        task.isAcceptableOrUnknown(data['task']!, _taskMeta),
      );
    } else if (isInserting) {
      context.missing(_taskMeta);
    }
    if (data.containsKey('input_tokens')) {
      context.handle(
        _inputTokensMeta,
        inputTokens.isAcceptableOrUnknown(
          data['input_tokens']!,
          _inputTokensMeta,
        ),
      );
    }
    if (data.containsKey('cached_tokens')) {
      context.handle(
        _cachedTokensMeta,
        cachedTokens.isAcceptableOrUnknown(
          data['cached_tokens']!,
          _cachedTokensMeta,
        ),
      );
    }
    if (data.containsKey('output_tokens')) {
      context.handle(
        _outputTokensMeta,
        outputTokens.isAcceptableOrUnknown(
          data['output_tokens']!,
          _outputTokensMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LlmUsageRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LlmUsageRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      providerId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}provider_id'],
      )!,
      task: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task'],
      )!,
      inputTokens: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}input_tokens'],
      )!,
      cachedTokens: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}cached_tokens'],
      )!,
      outputTokens: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}output_tokens'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $LlmUsageTable createAlias(String alias) {
    return $LlmUsageTable(attachedDatabase, alias);
  }
}

class LlmUsageRow extends DataClass implements Insertable<LlmUsageRow> {
  final int id;
  final int providerId;
  final String task;
  final int inputTokens;
  final int cachedTokens;
  final int outputTokens;
  final DateTime createdAt;
  const LlmUsageRow({
    required this.id,
    required this.providerId,
    required this.task,
    required this.inputTokens,
    required this.cachedTokens,
    required this.outputTokens,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['provider_id'] = Variable<int>(providerId);
    map['task'] = Variable<String>(task);
    map['input_tokens'] = Variable<int>(inputTokens);
    map['cached_tokens'] = Variable<int>(cachedTokens);
    map['output_tokens'] = Variable<int>(outputTokens);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  LlmUsageCompanion toCompanion(bool nullToAbsent) {
    return LlmUsageCompanion(
      id: Value(id),
      providerId: Value(providerId),
      task: Value(task),
      inputTokens: Value(inputTokens),
      cachedTokens: Value(cachedTokens),
      outputTokens: Value(outputTokens),
      createdAt: Value(createdAt),
    );
  }

  factory LlmUsageRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LlmUsageRow(
      id: serializer.fromJson<int>(json['id']),
      providerId: serializer.fromJson<int>(json['providerId']),
      task: serializer.fromJson<String>(json['task']),
      inputTokens: serializer.fromJson<int>(json['inputTokens']),
      cachedTokens: serializer.fromJson<int>(json['cachedTokens']),
      outputTokens: serializer.fromJson<int>(json['outputTokens']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'providerId': serializer.toJson<int>(providerId),
      'task': serializer.toJson<String>(task),
      'inputTokens': serializer.toJson<int>(inputTokens),
      'cachedTokens': serializer.toJson<int>(cachedTokens),
      'outputTokens': serializer.toJson<int>(outputTokens),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  LlmUsageRow copyWith({
    int? id,
    int? providerId,
    String? task,
    int? inputTokens,
    int? cachedTokens,
    int? outputTokens,
    DateTime? createdAt,
  }) => LlmUsageRow(
    id: id ?? this.id,
    providerId: providerId ?? this.providerId,
    task: task ?? this.task,
    inputTokens: inputTokens ?? this.inputTokens,
    cachedTokens: cachedTokens ?? this.cachedTokens,
    outputTokens: outputTokens ?? this.outputTokens,
    createdAt: createdAt ?? this.createdAt,
  );
  LlmUsageRow copyWithCompanion(LlmUsageCompanion data) {
    return LlmUsageRow(
      id: data.id.present ? data.id.value : this.id,
      providerId: data.providerId.present
          ? data.providerId.value
          : this.providerId,
      task: data.task.present ? data.task.value : this.task,
      inputTokens: data.inputTokens.present
          ? data.inputTokens.value
          : this.inputTokens,
      cachedTokens: data.cachedTokens.present
          ? data.cachedTokens.value
          : this.cachedTokens,
      outputTokens: data.outputTokens.present
          ? data.outputTokens.value
          : this.outputTokens,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LlmUsageRow(')
          ..write('id: $id, ')
          ..write('providerId: $providerId, ')
          ..write('task: $task, ')
          ..write('inputTokens: $inputTokens, ')
          ..write('cachedTokens: $cachedTokens, ')
          ..write('outputTokens: $outputTokens, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    providerId,
    task,
    inputTokens,
    cachedTokens,
    outputTokens,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LlmUsageRow &&
          other.id == this.id &&
          other.providerId == this.providerId &&
          other.task == this.task &&
          other.inputTokens == this.inputTokens &&
          other.cachedTokens == this.cachedTokens &&
          other.outputTokens == this.outputTokens &&
          other.createdAt == this.createdAt);
}

class LlmUsageCompanion extends UpdateCompanion<LlmUsageRow> {
  final Value<int> id;
  final Value<int> providerId;
  final Value<String> task;
  final Value<int> inputTokens;
  final Value<int> cachedTokens;
  final Value<int> outputTokens;
  final Value<DateTime> createdAt;
  const LlmUsageCompanion({
    this.id = const Value.absent(),
    this.providerId = const Value.absent(),
    this.task = const Value.absent(),
    this.inputTokens = const Value.absent(),
    this.cachedTokens = const Value.absent(),
    this.outputTokens = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  LlmUsageCompanion.insert({
    this.id = const Value.absent(),
    required int providerId,
    required String task,
    this.inputTokens = const Value.absent(),
    this.cachedTokens = const Value.absent(),
    this.outputTokens = const Value.absent(),
    required DateTime createdAt,
  }) : providerId = Value(providerId),
       task = Value(task),
       createdAt = Value(createdAt);
  static Insertable<LlmUsageRow> custom({
    Expression<int>? id,
    Expression<int>? providerId,
    Expression<String>? task,
    Expression<int>? inputTokens,
    Expression<int>? cachedTokens,
    Expression<int>? outputTokens,
    Expression<DateTime>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (providerId != null) 'provider_id': providerId,
      if (task != null) 'task': task,
      if (inputTokens != null) 'input_tokens': inputTokens,
      if (cachedTokens != null) 'cached_tokens': cachedTokens,
      if (outputTokens != null) 'output_tokens': outputTokens,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  LlmUsageCompanion copyWith({
    Value<int>? id,
    Value<int>? providerId,
    Value<String>? task,
    Value<int>? inputTokens,
    Value<int>? cachedTokens,
    Value<int>? outputTokens,
    Value<DateTime>? createdAt,
  }) {
    return LlmUsageCompanion(
      id: id ?? this.id,
      providerId: providerId ?? this.providerId,
      task: task ?? this.task,
      inputTokens: inputTokens ?? this.inputTokens,
      cachedTokens: cachedTokens ?? this.cachedTokens,
      outputTokens: outputTokens ?? this.outputTokens,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (providerId.present) {
      map['provider_id'] = Variable<int>(providerId.value);
    }
    if (task.present) {
      map['task'] = Variable<String>(task.value);
    }
    if (inputTokens.present) {
      map['input_tokens'] = Variable<int>(inputTokens.value);
    }
    if (cachedTokens.present) {
      map['cached_tokens'] = Variable<int>(cachedTokens.value);
    }
    if (outputTokens.present) {
      map['output_tokens'] = Variable<int>(outputTokens.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LlmUsageCompanion(')
          ..write('id: $id, ')
          ..write('providerId: $providerId, ')
          ..write('task: $task, ')
          ..write('inputTokens: $inputTokens, ')
          ..write('cachedTokens: $cachedTokens, ')
          ..write('outputTokens: $outputTokens, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

class $LlmRoutesTable extends LlmRoutes
    with TableInfo<$LlmRoutesTable, LlmRouteRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LlmRoutesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _taskMeta = const VerificationMeta('task');
  @override
  late final GeneratedColumn<String> task = GeneratedColumn<String>(
    'task',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _providerIdMeta = const VerificationMeta(
    'providerId',
  );
  @override
  late final GeneratedColumn<int> providerId = GeneratedColumn<int>(
    'provider_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES llm_providers (id)',
    ),
  );
  static const VerificationMeta _modelMeta = const VerificationMeta('model');
  @override
  late final GeneratedColumn<String> model = GeneratedColumn<String>(
    'model',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [task, providerId, model];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'llm_routes';
  @override
  VerificationContext validateIntegrity(
    Insertable<LlmRouteRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('task')) {
      context.handle(
        _taskMeta,
        task.isAcceptableOrUnknown(data['task']!, _taskMeta),
      );
    } else if (isInserting) {
      context.missing(_taskMeta);
    }
    if (data.containsKey('provider_id')) {
      context.handle(
        _providerIdMeta,
        providerId.isAcceptableOrUnknown(data['provider_id']!, _providerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_providerIdMeta);
    }
    if (data.containsKey('model')) {
      context.handle(
        _modelMeta,
        model.isAcceptableOrUnknown(data['model']!, _modelMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {task};
  @override
  LlmRouteRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LlmRouteRow(
      task: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task'],
      )!,
      providerId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}provider_id'],
      )!,
      model: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model'],
      ),
    );
  }

  @override
  $LlmRoutesTable createAlias(String alias) {
    return $LlmRoutesTable(attachedDatabase, alias);
  }
}

class LlmRouteRow extends DataClass implements Insertable<LlmRouteRow> {
  final String task;
  final int providerId;
  final String? model;
  const LlmRouteRow({required this.task, required this.providerId, this.model});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['task'] = Variable<String>(task);
    map['provider_id'] = Variable<int>(providerId);
    if (!nullToAbsent || model != null) {
      map['model'] = Variable<String>(model);
    }
    return map;
  }

  LlmRoutesCompanion toCompanion(bool nullToAbsent) {
    return LlmRoutesCompanion(
      task: Value(task),
      providerId: Value(providerId),
      model: model == null && nullToAbsent
          ? const Value.absent()
          : Value(model),
    );
  }

  factory LlmRouteRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LlmRouteRow(
      task: serializer.fromJson<String>(json['task']),
      providerId: serializer.fromJson<int>(json['providerId']),
      model: serializer.fromJson<String?>(json['model']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'task': serializer.toJson<String>(task),
      'providerId': serializer.toJson<int>(providerId),
      'model': serializer.toJson<String?>(model),
    };
  }

  LlmRouteRow copyWith({
    String? task,
    int? providerId,
    Value<String?> model = const Value.absent(),
  }) => LlmRouteRow(
    task: task ?? this.task,
    providerId: providerId ?? this.providerId,
    model: model.present ? model.value : this.model,
  );
  LlmRouteRow copyWithCompanion(LlmRoutesCompanion data) {
    return LlmRouteRow(
      task: data.task.present ? data.task.value : this.task,
      providerId: data.providerId.present
          ? data.providerId.value
          : this.providerId,
      model: data.model.present ? data.model.value : this.model,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LlmRouteRow(')
          ..write('task: $task, ')
          ..write('providerId: $providerId, ')
          ..write('model: $model')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(task, providerId, model);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LlmRouteRow &&
          other.task == this.task &&
          other.providerId == this.providerId &&
          other.model == this.model);
}

class LlmRoutesCompanion extends UpdateCompanion<LlmRouteRow> {
  final Value<String> task;
  final Value<int> providerId;
  final Value<String?> model;
  final Value<int> rowid;
  const LlmRoutesCompanion({
    this.task = const Value.absent(),
    this.providerId = const Value.absent(),
    this.model = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LlmRoutesCompanion.insert({
    required String task,
    required int providerId,
    this.model = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : task = Value(task),
       providerId = Value(providerId);
  static Insertable<LlmRouteRow> custom({
    Expression<String>? task,
    Expression<int>? providerId,
    Expression<String>? model,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (task != null) 'task': task,
      if (providerId != null) 'provider_id': providerId,
      if (model != null) 'model': model,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LlmRoutesCompanion copyWith({
    Value<String>? task,
    Value<int>? providerId,
    Value<String?>? model,
    Value<int>? rowid,
  }) {
    return LlmRoutesCompanion(
      task: task ?? this.task,
      providerId: providerId ?? this.providerId,
      model: model ?? this.model,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (task.present) {
      map['task'] = Variable<String>(task.value);
    }
    if (providerId.present) {
      map['provider_id'] = Variable<int>(providerId.value);
    }
    if (model.present) {
      map['model'] = Variable<String>(model.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LlmRoutesCompanion(')
          ..write('task: $task, ')
          ..write('providerId: $providerId, ')
          ..write('model: $model, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $DictionaryMetaTable extends DictionaryMeta
    with TableInfo<$DictionaryMetaTable, DictionaryMetaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DictionaryMetaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _versionMeta = const VerificationMeta(
    'version',
  );
  @override
  late final GeneratedColumn<String> version = GeneratedColumn<String>(
    'version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _checksumMeta = const VerificationMeta(
    'checksum',
  );
  @override
  late final GeneratedColumn<String> checksum = GeneratedColumn<String>(
    'checksum',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _downloadedAtMeta = const VerificationMeta(
    'downloadedAt',
  );
  @override
  late final GeneratedColumn<DateTime> downloadedAt = GeneratedColumn<DateTime>(
    'downloaded_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [version, checksum, downloadedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'dictionary_meta';
  @override
  VerificationContext validateIntegrity(
    Insertable<DictionaryMetaRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('version')) {
      context.handle(
        _versionMeta,
        version.isAcceptableOrUnknown(data['version']!, _versionMeta),
      );
    } else if (isInserting) {
      context.missing(_versionMeta);
    }
    if (data.containsKey('checksum')) {
      context.handle(
        _checksumMeta,
        checksum.isAcceptableOrUnknown(data['checksum']!, _checksumMeta),
      );
    } else if (isInserting) {
      context.missing(_checksumMeta);
    }
    if (data.containsKey('downloaded_at')) {
      context.handle(
        _downloadedAtMeta,
        downloadedAt.isAcceptableOrUnknown(
          data['downloaded_at']!,
          _downloadedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_downloadedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {version};
  @override
  DictionaryMetaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DictionaryMetaRow(
      version: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}version'],
      )!,
      checksum: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}checksum'],
      )!,
      downloadedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}downloaded_at'],
      )!,
    );
  }

  @override
  $DictionaryMetaTable createAlias(String alias) {
    return $DictionaryMetaTable(attachedDatabase, alias);
  }
}

class DictionaryMetaRow extends DataClass
    implements Insertable<DictionaryMetaRow> {
  final String version;
  final String checksum;
  final DateTime downloadedAt;
  const DictionaryMetaRow({
    required this.version,
    required this.checksum,
    required this.downloadedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['version'] = Variable<String>(version);
    map['checksum'] = Variable<String>(checksum);
    map['downloaded_at'] = Variable<DateTime>(downloadedAt);
    return map;
  }

  DictionaryMetaCompanion toCompanion(bool nullToAbsent) {
    return DictionaryMetaCompanion(
      version: Value(version),
      checksum: Value(checksum),
      downloadedAt: Value(downloadedAt),
    );
  }

  factory DictionaryMetaRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DictionaryMetaRow(
      version: serializer.fromJson<String>(json['version']),
      checksum: serializer.fromJson<String>(json['checksum']),
      downloadedAt: serializer.fromJson<DateTime>(json['downloadedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'version': serializer.toJson<String>(version),
      'checksum': serializer.toJson<String>(checksum),
      'downloadedAt': serializer.toJson<DateTime>(downloadedAt),
    };
  }

  DictionaryMetaRow copyWith({
    String? version,
    String? checksum,
    DateTime? downloadedAt,
  }) => DictionaryMetaRow(
    version: version ?? this.version,
    checksum: checksum ?? this.checksum,
    downloadedAt: downloadedAt ?? this.downloadedAt,
  );
  DictionaryMetaRow copyWithCompanion(DictionaryMetaCompanion data) {
    return DictionaryMetaRow(
      version: data.version.present ? data.version.value : this.version,
      checksum: data.checksum.present ? data.checksum.value : this.checksum,
      downloadedAt: data.downloadedAt.present
          ? data.downloadedAt.value
          : this.downloadedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DictionaryMetaRow(')
          ..write('version: $version, ')
          ..write('checksum: $checksum, ')
          ..write('downloadedAt: $downloadedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(version, checksum, downloadedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DictionaryMetaRow &&
          other.version == this.version &&
          other.checksum == this.checksum &&
          other.downloadedAt == this.downloadedAt);
}

class DictionaryMetaCompanion extends UpdateCompanion<DictionaryMetaRow> {
  final Value<String> version;
  final Value<String> checksum;
  final Value<DateTime> downloadedAt;
  final Value<int> rowid;
  const DictionaryMetaCompanion({
    this.version = const Value.absent(),
    this.checksum = const Value.absent(),
    this.downloadedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DictionaryMetaCompanion.insert({
    required String version,
    required String checksum,
    required DateTime downloadedAt,
    this.rowid = const Value.absent(),
  }) : version = Value(version),
       checksum = Value(checksum),
       downloadedAt = Value(downloadedAt);
  static Insertable<DictionaryMetaRow> custom({
    Expression<String>? version,
    Expression<String>? checksum,
    Expression<DateTime>? downloadedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (version != null) 'version': version,
      if (checksum != null) 'checksum': checksum,
      if (downloadedAt != null) 'downloaded_at': downloadedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DictionaryMetaCompanion copyWith({
    Value<String>? version,
    Value<String>? checksum,
    Value<DateTime>? downloadedAt,
    Value<int>? rowid,
  }) {
    return DictionaryMetaCompanion(
      version: version ?? this.version,
      checksum: checksum ?? this.checksum,
      downloadedAt: downloadedAt ?? this.downloadedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (version.present) {
      map['version'] = Variable<String>(version.value);
    }
    if (checksum.present) {
      map['checksum'] = Variable<String>(checksum.value);
    }
    if (downloadedAt.present) {
      map['downloaded_at'] = Variable<DateTime>(downloadedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DictionaryMetaCompanion(')
          ..write('version: $version, ')
          ..write('checksum: $checksum, ')
          ..write('downloadedAt: $downloadedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings
    with TableInfo<$SettingsTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  final String key;
  final String value;
  const SettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(key: Value(key), value: Value(value));
  }

  factory SettingRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SettingRow copyWith({String? key, String? value}) =>
      SettingRow(key: key ?? this.key, value: value ?? this.value);
  SettingRow copyWithCompanion(SettingsCompanion data) {
    return SettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingRow &&
          other.key == this.key &&
          other.value == this.value);
}

class SettingsCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return SettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $DecksTable decks = $DecksTable(this);
  late final $EntriesTable entries = $EntriesTable(this);
  late final $CardsTable cards = $CardsTable(this);
  late final $DecoyPoolsTable decoyPools = $DecoyPoolsTable(this);
  late final $DecoyReportsTable decoyReports = $DecoyReportsTable(this);
  late final $GenerationJobsTable generationJobs = $GenerationJobsTable(this);
  late final $DecoyCacheTable decoyCache = $DecoyCacheTable(this);
  late final $ReviewSessionsTable reviewSessions = $ReviewSessionsTable(this);
  late final $ReviewLogsTable reviewLogs = $ReviewLogsTable(this);
  late final $LlmProvidersTable llmProviders = $LlmProvidersTable(this);
  late final $LlmUsageTable llmUsage = $LlmUsageTable(this);
  late final $LlmRoutesTable llmRoutes = $LlmRoutesTable(this);
  late final $DictionaryMetaTable dictionaryMeta = $DictionaryMetaTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  late final Index cardsDue = Index(
    'cards_due',
    'CREATE INDEX cards_due ON cards (due)',
  );
  late final Index cardsEntry = Index(
    'cards_entry',
    'CREATE INDEX cards_entry ON cards (entry_id)',
  );
  late final Index decoyPoolsEntryFieldLang = Index(
    'decoy_pools_entry_field_lang',
    'CREATE UNIQUE INDEX decoy_pools_entry_field_lang ON decoy_pools (entry_id, field, lang)',
  );
  late final Index reviewLogsCard = Index(
    'review_logs_card',
    'CREATE INDEX review_logs_card ON review_logs (card_id)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    decks,
    entries,
    cards,
    decoyPools,
    decoyReports,
    generationJobs,
    decoyCache,
    reviewSessions,
    reviewLogs,
    llmProviders,
    llmUsage,
    llmRoutes,
    dictionaryMeta,
    settings,
    cardsDue,
    cardsEntry,
    decoyPoolsEntryFieldLang,
    reviewLogsCard,
  ];
}

typedef $$DecksTableCreateCompanionBuilder = DecksCompanion Function({
  Value<int> id,
  required String name,
  required String glossLang,
  Value<String> enabledDirections,
  required DateTime createdAt,
});
typedef $$DecksTableUpdateCompanionBuilder = DecksCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String> glossLang,
  Value<String> enabledDirections,
  Value<DateTime> createdAt,
});

final class $$DecksTableReferences
    extends BaseReferences<_$AppDatabase, $DecksTable, DeckRow> {
  $$DecksTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$EntriesTable, List<EntryRow>> _entriesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.entries,
    aliasName: 'decks__id__entries__deck_id',
  );

  $$EntriesTableProcessedTableManager get entriesRefs {
    final manager = $$EntriesTableTableManager(
      $_db,
      $_db.entries,
    ).filter((f) => f.deckId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_entriesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$DecksTableFilterComposer extends Composer<_$AppDatabase, $DecksTable> {
  $$DecksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get glossLang => $composableBuilder(
    column: $table.glossLang,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get enabledDirections => $composableBuilder(
    column: $table.enabledDirections,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> entriesRefs(
    Expression<bool> Function($$EntriesTableFilterComposer f) f,
  ) {
    final $$EntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.entries,
      getReferencedColumn: (t) => t.deckId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntriesTableFilterComposer(
            $db: $db,
            $table: $db.entries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DecksTableOrderingComposer
    extends Composer<_$AppDatabase, $DecksTable> {
  $$DecksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get glossLang => $composableBuilder(
    column: $table.glossLang,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get enabledDirections => $composableBuilder(
    column: $table.enabledDirections,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DecksTableAnnotationComposer
    extends Composer<_$AppDatabase, $DecksTable> {
  $$DecksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get glossLang =>
      $composableBuilder(column: $table.glossLang, builder: (column) => column);

  GeneratedColumn<String> get enabledDirections => $composableBuilder(
    column: $table.enabledDirections,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> entriesRefs<T extends Object>(
    Expression<T> Function($$EntriesTableAnnotationComposer a) f,
  ) {
    final $$EntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.entries,
      getReferencedColumn: (t) => t.deckId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.entries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DecksTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DecksTable,
          DeckRow,
          $$DecksTableFilterComposer,
          $$DecksTableOrderingComposer,
          $$DecksTableAnnotationComposer,
          $$DecksTableCreateCompanionBuilder,
          $$DecksTableUpdateCompanionBuilder,
          (DeckRow, $$DecksTableReferences),
          DeckRow,
          PrefetchHooks Function({bool entriesRefs})
        > {
  $$DecksTableTableManager(_$AppDatabase db, $DecksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DecksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DecksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DecksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> glossLang = const Value.absent(),
                Value<String> enabledDirections = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => DecksCompanion(
                id: id,
                name: name,
                glossLang: glossLang,
                enabledDirections: enabledDirections,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String glossLang,
                Value<String> enabledDirections = const Value.absent(),
                required DateTime createdAt,
              }) => DecksCompanion.insert(
                id: id,
                name: name,
                glossLang: glossLang,
                enabledDirections: enabledDirections,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DecksTable, DeckRow>(table),
                  $$DecksTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({entriesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (entriesRefs) db.entries],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (entriesRefs)
                    await $_getPrefetchedDataByColumns<
                      DeckRow,
                      $DecksTable,
                      EntryRow,
                      $EntriesTable
                    >(
                      currentTable: table,
                      referencedTable: $$DecksTableReferences._entriesRefsTable(
                        db,
                      ),
                      managerFromTypedResult: (p0) =>
                          $$DecksTableReferences(db, table, p0).entriesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'deck_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$DecksTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DecksTable,
      DeckRow,
      $$DecksTableFilterComposer,
      $$DecksTableOrderingComposer,
      $$DecksTableAnnotationComposer,
      $$DecksTableCreateCompanionBuilder,
      $$DecksTableUpdateCompanionBuilder,
      (DeckRow, $$DecksTableReferences),
      DeckRow,
      PrefetchHooks Function({bool entriesRefs})
    >;
typedef $$EntriesTableCreateCompanionBuilder = EntriesCompanion Function({
  Value<int> id,
  Value<int?> deckId,
  required String writing,
  required String kanji,
  Value<bool> kanjiEnabled,
  required String reading,
  required String gloss,
  Value<String?> pos,
  Value<String?> exampleJa,
  Value<String?> exampleTr,
  required DateTime createdAt,
});
typedef $$EntriesTableUpdateCompanionBuilder = EntriesCompanion Function({
  Value<int> id,
  Value<int?> deckId,
  Value<String> writing,
  Value<String> kanji,
  Value<bool> kanjiEnabled,
  Value<String> reading,
  Value<String> gloss,
  Value<String?> pos,
  Value<String?> exampleJa,
  Value<String?> exampleTr,
  Value<DateTime> createdAt,
});

final class $$EntriesTableReferences
    extends BaseReferences<_$AppDatabase, $EntriesTable, EntryRow> {
  $$EntriesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DecksTable _deckIdTable(_$AppDatabase db) =>
      db.decks.createAlias('entries__deck_id__decks__id');

  $$DecksTableProcessedTableManager? get deckId {
    final $_column = $_itemColumn<int>('deck_id');
    if ($_column == null) return null;
    final manager = $$DecksTableTableManager(
      $_db,
      $_db.decks,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_deckIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$CardsTable, List<CardRow>> _cardsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.cards,
    aliasName: 'entries__id__cards__entry_id',
  );

  $$CardsTableProcessedTableManager get cardsRefs {
    final manager = $$CardsTableTableManager(
      $_db,
      $_db.cards,
    ).filter((f) => f.entryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_cardsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$DecoyPoolsTable, List<DecoyPoolRow>>
  _decoyPoolsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.decoyPools,
    aliasName: 'entries__id__decoy_pools__entry_id',
  );

  $$DecoyPoolsTableProcessedTableManager get decoyPoolsRefs {
    final manager = $$DecoyPoolsTableTableManager(
      $_db,
      $_db.decoyPools,
    ).filter((f) => f.entryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_decoyPoolsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$GenerationJobsTable, List<GenerationJobRow>>
  _generationJobsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.generationJobs,
    aliasName: 'entries__id__generation_jobs__entry_id',
  );

  $$GenerationJobsTableProcessedTableManager get generationJobsRefs {
    final manager = $$GenerationJobsTableTableManager(
      $_db,
      $_db.generationJobs,
    ).filter((f) => f.entryId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_generationJobsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$EntriesTableFilterComposer
    extends Composer<_$AppDatabase, $EntriesTable> {
  $$EntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get writing => $composableBuilder(
    column: $table.writing,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kanji => $composableBuilder(
    column: $table.kanji,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get kanjiEnabled => $composableBuilder(
    column: $table.kanjiEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reading => $composableBuilder(
    column: $table.reading,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get gloss => $composableBuilder(
    column: $table.gloss,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pos => $composableBuilder(
    column: $table.pos,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exampleJa => $composableBuilder(
    column: $table.exampleJa,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get exampleTr => $composableBuilder(
    column: $table.exampleTr,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$DecksTableFilterComposer get deckId {
    final $$DecksTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.deckId,
      referencedTable: $db.decks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecksTableFilterComposer(
            $db: $db,
            $table: $db.decks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> cardsRefs(
    Expression<bool> Function($$CardsTableFilterComposer f) f,
  ) {
    final $$CardsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.entryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CardsTableFilterComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> decoyPoolsRefs(
    Expression<bool> Function($$DecoyPoolsTableFilterComposer f) f,
  ) {
    final $$DecoyPoolsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.decoyPools,
      getReferencedColumn: (t) => t.entryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecoyPoolsTableFilterComposer(
            $db: $db,
            $table: $db.decoyPools,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> generationJobsRefs(
    Expression<bool> Function($$GenerationJobsTableFilterComposer f) f,
  ) {
    final $$GenerationJobsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.generationJobs,
      getReferencedColumn: (t) => t.entryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GenerationJobsTableFilterComposer(
            $db: $db,
            $table: $db.generationJobs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$EntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $EntriesTable> {
  $$EntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get writing => $composableBuilder(
    column: $table.writing,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kanji => $composableBuilder(
    column: $table.kanji,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get kanjiEnabled => $composableBuilder(
    column: $table.kanjiEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reading => $composableBuilder(
    column: $table.reading,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get gloss => $composableBuilder(
    column: $table.gloss,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pos => $composableBuilder(
    column: $table.pos,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exampleJa => $composableBuilder(
    column: $table.exampleJa,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get exampleTr => $composableBuilder(
    column: $table.exampleTr,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$DecksTableOrderingComposer get deckId {
    final $$DecksTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.deckId,
      referencedTable: $db.decks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecksTableOrderingComposer(
            $db: $db,
            $table: $db.decks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$EntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $EntriesTable> {
  $$EntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get writing =>
      $composableBuilder(column: $table.writing, builder: (column) => column);

  GeneratedColumn<String> get kanji =>
      $composableBuilder(column: $table.kanji, builder: (column) => column);

  GeneratedColumn<bool> get kanjiEnabled => $composableBuilder(
    column: $table.kanjiEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reading =>
      $composableBuilder(column: $table.reading, builder: (column) => column);

  GeneratedColumn<String> get gloss =>
      $composableBuilder(column: $table.gloss, builder: (column) => column);

  GeneratedColumn<String> get pos =>
      $composableBuilder(column: $table.pos, builder: (column) => column);

  GeneratedColumn<String> get exampleJa =>
      $composableBuilder(column: $table.exampleJa, builder: (column) => column);

  GeneratedColumn<String> get exampleTr =>
      $composableBuilder(column: $table.exampleTr, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$DecksTableAnnotationComposer get deckId {
    final $$DecksTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.deckId,
      referencedTable: $db.decks,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecksTableAnnotationComposer(
            $db: $db,
            $table: $db.decks,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> cardsRefs<T extends Object>(
    Expression<T> Function($$CardsTableAnnotationComposer a) f,
  ) {
    final $$CardsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.entryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CardsTableAnnotationComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> decoyPoolsRefs<T extends Object>(
    Expression<T> Function($$DecoyPoolsTableAnnotationComposer a) f,
  ) {
    final $$DecoyPoolsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.decoyPools,
      getReferencedColumn: (t) => t.entryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecoyPoolsTableAnnotationComposer(
            $db: $db,
            $table: $db.decoyPools,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> generationJobsRefs<T extends Object>(
    Expression<T> Function($$GenerationJobsTableAnnotationComposer a) f,
  ) {
    final $$GenerationJobsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.generationJobs,
      getReferencedColumn: (t) => t.entryId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GenerationJobsTableAnnotationComposer(
            $db: $db,
            $table: $db.generationJobs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$EntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $EntriesTable,
          EntryRow,
          $$EntriesTableFilterComposer,
          $$EntriesTableOrderingComposer,
          $$EntriesTableAnnotationComposer,
          $$EntriesTableCreateCompanionBuilder,
          $$EntriesTableUpdateCompanionBuilder,
          (EntryRow, $$EntriesTableReferences),
          EntryRow,
          PrefetchHooks Function({
            bool deckId,
            bool cardsRefs,
            bool decoyPoolsRefs,
            bool generationJobsRefs,
          })
        > {
  $$EntriesTableTableManager(_$AppDatabase db, $EntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> deckId = const Value.absent(),
                Value<String> writing = const Value.absent(),
                Value<String> kanji = const Value.absent(),
                Value<bool> kanjiEnabled = const Value.absent(),
                Value<String> reading = const Value.absent(),
                Value<String> gloss = const Value.absent(),
                Value<String?> pos = const Value.absent(),
                Value<String?> exampleJa = const Value.absent(),
                Value<String?> exampleTr = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => EntriesCompanion(
                id: id,
                deckId: deckId,
                writing: writing,
                kanji: kanji,
                kanjiEnabled: kanjiEnabled,
                reading: reading,
                gloss: gloss,
                pos: pos,
                exampleJa: exampleJa,
                exampleTr: exampleTr,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int?> deckId = const Value.absent(),
                required String writing,
                required String kanji,
                Value<bool> kanjiEnabled = const Value.absent(),
                required String reading,
                required String gloss,
                Value<String?> pos = const Value.absent(),
                Value<String?> exampleJa = const Value.absent(),
                Value<String?> exampleTr = const Value.absent(),
                required DateTime createdAt,
              }) => EntriesCompanion.insert(
                id: id,
                deckId: deckId,
                writing: writing,
                kanji: kanji,
                kanjiEnabled: kanjiEnabled,
                reading: reading,
                gloss: gloss,
                pos: pos,
                exampleJa: exampleJa,
                exampleTr: exampleTr,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$EntriesTable, EntryRow>(table),
                  $$EntriesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                deckId = false,
                cardsRefs = false,
                decoyPoolsRefs = false,
                generationJobsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (cardsRefs) db.cards,
                    if (decoyPoolsRefs) db.decoyPools,
                    if (generationJobsRefs) db.generationJobs,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (deckId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.deckId,
                            referencedTable: $$EntriesTableReferences
                                ._deckIdTable(db),
                            referencedColumn: $$EntriesTableReferences
                                ._deckIdTable(db)
                                .id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (cardsRefs)
                        await $_getPrefetchedDataByColumns<
                          EntryRow,
                          $EntriesTable,
                          CardRow,
                          $CardsTable
                        >(
                          currentTable: table,
                          referencedTable: $$EntriesTableReferences
                              ._cardsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$EntriesTableReferences(db, table, p0).cardsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'entry_id',
                          typedResults: items,
                        ),
                      if (decoyPoolsRefs)
                        await $_getPrefetchedDataByColumns<
                          EntryRow,
                          $EntriesTable,
                          DecoyPoolRow,
                          $DecoyPoolsTable
                        >(
                          currentTable: table,
                          referencedTable: $$EntriesTableReferences
                              ._decoyPoolsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$EntriesTableReferences(
                                db,
                                table,
                                p0,
                              ).decoyPoolsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'entry_id',
                          typedResults: items,
                        ),
                      if (generationJobsRefs)
                        await $_getPrefetchedDataByColumns<
                          EntryRow,
                          $EntriesTable,
                          GenerationJobRow,
                          $GenerationJobsTable
                        >(
                          currentTable: table,
                          referencedTable: $$EntriesTableReferences
                              ._generationJobsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$EntriesTableReferences(
                                db,
                                table,
                                p0,
                              ).generationJobsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'entry_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$EntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $EntriesTable,
      EntryRow,
      $$EntriesTableFilterComposer,
      $$EntriesTableOrderingComposer,
      $$EntriesTableAnnotationComposer,
      $$EntriesTableCreateCompanionBuilder,
      $$EntriesTableUpdateCompanionBuilder,
      (EntryRow, $$EntriesTableReferences),
      EntryRow,
      PrefetchHooks Function({
        bool deckId,
        bool cardsRefs,
        bool decoyPoolsRefs,
        bool generationJobsRefs,
      })
    >;
typedef $$CardsTableCreateCompanionBuilder = CardsCompanion Function({
  Value<int> id,
  required int entryId,
  required String promptFace,
  required String answerFace,
  required DateTime due,
  Value<double?> stability,
  Value<double?> difficulty,
  Value<int> reps,
  Value<int> lapses,
  Value<String> state,
  Value<DateTime?> lastReview,
  Value<DateTime?> buriedUntil,
  Value<bool> unlocked,
  Value<bool> suspended,
  Value<bool> revisitPending,
});
typedef $$CardsTableUpdateCompanionBuilder = CardsCompanion Function({
  Value<int> id,
  Value<int> entryId,
  Value<String> promptFace,
  Value<String> answerFace,
  Value<DateTime> due,
  Value<double?> stability,
  Value<double?> difficulty,
  Value<int> reps,
  Value<int> lapses,
  Value<String> state,
  Value<DateTime?> lastReview,
  Value<DateTime?> buriedUntil,
  Value<bool> unlocked,
  Value<bool> suspended,
  Value<bool> revisitPending,
});

final class $$CardsTableReferences
    extends BaseReferences<_$AppDatabase, $CardsTable, CardRow> {
  $$CardsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $EntriesTable _entryIdTable(_$AppDatabase db) =>
      db.entries.createAlias('cards__entry_id__entries__id');

  $$EntriesTableProcessedTableManager get entryId {
    final $_column = $_itemColumn<int>('entry_id')!;

    final manager = $$EntriesTableTableManager(
      $_db,
      $_db.entries,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_entryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ReviewLogsTable, List<ReviewLogRow>>
  _reviewLogsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.reviewLogs,
    aliasName: 'cards__id__review_logs__card_id',
  );

  $$ReviewLogsTableProcessedTableManager get reviewLogsRefs {
    final manager = $$ReviewLogsTableTableManager(
      $_db,
      $_db.reviewLogs,
    ).filter((f) => f.cardId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_reviewLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$CardsTableFilterComposer extends Composer<_$AppDatabase, $CardsTable> {
  $$CardsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get promptFace => $composableBuilder(
    column: $table.promptFace,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get answerFace => $composableBuilder(
    column: $table.answerFace,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get due => $composableBuilder(
    column: $table.due,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get stability => $composableBuilder(
    column: $table.stability,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get difficulty => $composableBuilder(
    column: $table.difficulty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get reps => $composableBuilder(
    column: $table.reps,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lapses => $composableBuilder(
    column: $table.lapses,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastReview => $composableBuilder(
    column: $table.lastReview,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get buriedUntil => $composableBuilder(
    column: $table.buriedUntil,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get unlocked => $composableBuilder(
    column: $table.unlocked,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get suspended => $composableBuilder(
    column: $table.suspended,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get revisitPending => $composableBuilder(
    column: $table.revisitPending,
    builder: (column) => ColumnFilters(column),
  );

  $$EntriesTableFilterComposer get entryId {
    final $$EntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.entries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntriesTableFilterComposer(
            $db: $db,
            $table: $db.entries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> reviewLogsRefs(
    Expression<bool> Function($$ReviewLogsTableFilterComposer f) f,
  ) {
    final $$ReviewLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reviewLogs,
      getReferencedColumn: (t) => t.cardId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReviewLogsTableFilterComposer(
            $db: $db,
            $table: $db.reviewLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CardsTableOrderingComposer
    extends Composer<_$AppDatabase, $CardsTable> {
  $$CardsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get promptFace => $composableBuilder(
    column: $table.promptFace,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get answerFace => $composableBuilder(
    column: $table.answerFace,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get due => $composableBuilder(
    column: $table.due,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get stability => $composableBuilder(
    column: $table.stability,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get difficulty => $composableBuilder(
    column: $table.difficulty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get reps => $composableBuilder(
    column: $table.reps,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lapses => $composableBuilder(
    column: $table.lapses,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastReview => $composableBuilder(
    column: $table.lastReview,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get buriedUntil => $composableBuilder(
    column: $table.buriedUntil,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get unlocked => $composableBuilder(
    column: $table.unlocked,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get suspended => $composableBuilder(
    column: $table.suspended,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get revisitPending => $composableBuilder(
    column: $table.revisitPending,
    builder: (column) => ColumnOrderings(column),
  );

  $$EntriesTableOrderingComposer get entryId {
    final $$EntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.entries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntriesTableOrderingComposer(
            $db: $db,
            $table: $db.entries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CardsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CardsTable> {
  $$CardsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get promptFace => $composableBuilder(
    column: $table.promptFace,
    builder: (column) => column,
  );

  GeneratedColumn<String> get answerFace => $composableBuilder(
    column: $table.answerFace,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get due =>
      $composableBuilder(column: $table.due, builder: (column) => column);

  GeneratedColumn<double> get stability =>
      $composableBuilder(column: $table.stability, builder: (column) => column);

  GeneratedColumn<double> get difficulty => $composableBuilder(
    column: $table.difficulty,
    builder: (column) => column,
  );

  GeneratedColumn<int> get reps =>
      $composableBuilder(column: $table.reps, builder: (column) => column);

  GeneratedColumn<int> get lapses =>
      $composableBuilder(column: $table.lapses, builder: (column) => column);

  GeneratedColumn<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<DateTime> get lastReview => $composableBuilder(
    column: $table.lastReview,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get buriedUntil => $composableBuilder(
    column: $table.buriedUntil,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get unlocked =>
      $composableBuilder(column: $table.unlocked, builder: (column) => column);

  GeneratedColumn<bool> get suspended =>
      $composableBuilder(column: $table.suspended, builder: (column) => column);

  GeneratedColumn<bool> get revisitPending => $composableBuilder(
    column: $table.revisitPending,
    builder: (column) => column,
  );

  $$EntriesTableAnnotationComposer get entryId {
    final $$EntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.entries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.entries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> reviewLogsRefs<T extends Object>(
    Expression<T> Function($$ReviewLogsTableAnnotationComposer a) f,
  ) {
    final $$ReviewLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reviewLogs,
      getReferencedColumn: (t) => t.cardId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReviewLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.reviewLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$CardsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CardsTable,
          CardRow,
          $$CardsTableFilterComposer,
          $$CardsTableOrderingComposer,
          $$CardsTableAnnotationComposer,
          $$CardsTableCreateCompanionBuilder,
          $$CardsTableUpdateCompanionBuilder,
          (CardRow, $$CardsTableReferences),
          CardRow,
          PrefetchHooks Function({bool entryId, bool reviewLogsRefs})
        > {
  $$CardsTableTableManager(_$AppDatabase db, $CardsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CardsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CardsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CardsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> entryId = const Value.absent(),
                Value<String> promptFace = const Value.absent(),
                Value<String> answerFace = const Value.absent(),
                Value<DateTime> due = const Value.absent(),
                Value<double?> stability = const Value.absent(),
                Value<double?> difficulty = const Value.absent(),
                Value<int> reps = const Value.absent(),
                Value<int> lapses = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<DateTime?> lastReview = const Value.absent(),
                Value<DateTime?> buriedUntil = const Value.absent(),
                Value<bool> unlocked = const Value.absent(),
                Value<bool> suspended = const Value.absent(),
                Value<bool> revisitPending = const Value.absent(),
              }) => CardsCompanion(
                id: id,
                entryId: entryId,
                promptFace: promptFace,
                answerFace: answerFace,
                due: due,
                stability: stability,
                difficulty: difficulty,
                reps: reps,
                lapses: lapses,
                state: state,
                lastReview: lastReview,
                buriedUntil: buriedUntil,
                unlocked: unlocked,
                suspended: suspended,
                revisitPending: revisitPending,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int entryId,
                required String promptFace,
                required String answerFace,
                required DateTime due,
                Value<double?> stability = const Value.absent(),
                Value<double?> difficulty = const Value.absent(),
                Value<int> reps = const Value.absent(),
                Value<int> lapses = const Value.absent(),
                Value<String> state = const Value.absent(),
                Value<DateTime?> lastReview = const Value.absent(),
                Value<DateTime?> buriedUntil = const Value.absent(),
                Value<bool> unlocked = const Value.absent(),
                Value<bool> suspended = const Value.absent(),
                Value<bool> revisitPending = const Value.absent(),
              }) => CardsCompanion.insert(
                id: id,
                entryId: entryId,
                promptFace: promptFace,
                answerFace: answerFace,
                due: due,
                stability: stability,
                difficulty: difficulty,
                reps: reps,
                lapses: lapses,
                state: state,
                lastReview: lastReview,
                buriedUntil: buriedUntil,
                unlocked: unlocked,
                suspended: suspended,
                revisitPending: revisitPending,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CardsTable, CardRow>(table),
                  $$CardsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({entryId = false, reviewLogsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (reviewLogsRefs) db.reviewLogs],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (entryId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.entryId,
                        referencedTable: $$CardsTableReferences._entryIdTable(
                          db,
                        ),
                        referencedColumn: $$CardsTableReferences
                            ._entryIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (reviewLogsRefs)
                    await $_getPrefetchedDataByColumns<
                      CardRow,
                      $CardsTable,
                      ReviewLogRow,
                      $ReviewLogsTable
                    >(
                      currentTable: table,
                      referencedTable: $$CardsTableReferences
                          ._reviewLogsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$CardsTableReferences(db, table, p0).reviewLogsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'card_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$CardsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CardsTable,
      CardRow,
      $$CardsTableFilterComposer,
      $$CardsTableOrderingComposer,
      $$CardsTableAnnotationComposer,
      $$CardsTableCreateCompanionBuilder,
      $$CardsTableUpdateCompanionBuilder,
      (CardRow, $$CardsTableReferences),
      CardRow,
      PrefetchHooks Function({bool entryId, bool reviewLogsRefs})
    >;
typedef $$DecoyPoolsTableCreateCompanionBuilder = DecoyPoolsCompanion Function({
  Value<int> id,
  required int entryId,
  required String face,
  Value<String> lang,
  required String items,
  Value<String> status,
  Value<String> source,
  Value<String> promptVersion,
  required DateTime updatedAt,
});
typedef $$DecoyPoolsTableUpdateCompanionBuilder = DecoyPoolsCompanion Function({
  Value<int> id,
  Value<int> entryId,
  Value<String> face,
  Value<String> lang,
  Value<String> items,
  Value<String> status,
  Value<String> source,
  Value<String> promptVersion,
  Value<DateTime> updatedAt,
});

final class $$DecoyPoolsTableReferences
    extends BaseReferences<_$AppDatabase, $DecoyPoolsTable, DecoyPoolRow> {
  $$DecoyPoolsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $EntriesTable _entryIdTable(_$AppDatabase db) =>
      db.entries.createAlias('decoy_pools__entry_id__entries__id');

  $$EntriesTableProcessedTableManager get entryId {
    final $_column = $_itemColumn<int>('entry_id')!;

    final manager = $$EntriesTableTableManager(
      $_db,
      $_db.entries,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_entryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$DecoyReportsTable, List<DecoyReportRow>>
  _decoyReportsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.decoyReports,
    aliasName: 'decoy_pools__id__decoy_reports__pool_id',
  );

  $$DecoyReportsTableProcessedTableManager get decoyReportsRefs {
    final manager = $$DecoyReportsTableTableManager(
      $_db,
      $_db.decoyReports,
    ).filter((f) => f.poolId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_decoyReportsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$DecoyPoolsTableFilterComposer
    extends Composer<_$AppDatabase, $DecoyPoolsTable> {
  $$DecoyPoolsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get face => $composableBuilder(
    column: $table.face,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lang => $composableBuilder(
    column: $table.lang,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get items => $composableBuilder(
    column: $table.items,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get promptVersion => $composableBuilder(
    column: $table.promptVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$EntriesTableFilterComposer get entryId {
    final $$EntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.entries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntriesTableFilterComposer(
            $db: $db,
            $table: $db.entries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> decoyReportsRefs(
    Expression<bool> Function($$DecoyReportsTableFilterComposer f) f,
  ) {
    final $$DecoyReportsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.decoyReports,
      getReferencedColumn: (t) => t.poolId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecoyReportsTableFilterComposer(
            $db: $db,
            $table: $db.decoyReports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DecoyPoolsTableOrderingComposer
    extends Composer<_$AppDatabase, $DecoyPoolsTable> {
  $$DecoyPoolsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get face => $composableBuilder(
    column: $table.face,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lang => $composableBuilder(
    column: $table.lang,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get items => $composableBuilder(
    column: $table.items,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get promptVersion => $composableBuilder(
    column: $table.promptVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$EntriesTableOrderingComposer get entryId {
    final $$EntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.entries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntriesTableOrderingComposer(
            $db: $db,
            $table: $db.entries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DecoyPoolsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DecoyPoolsTable> {
  $$DecoyPoolsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get face =>
      $composableBuilder(column: $table.face, builder: (column) => column);

  GeneratedColumn<String> get lang =>
      $composableBuilder(column: $table.lang, builder: (column) => column);

  GeneratedColumn<String> get items =>
      $composableBuilder(column: $table.items, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get promptVersion => $composableBuilder(
    column: $table.promptVersion,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$EntriesTableAnnotationComposer get entryId {
    final $$EntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.entries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.entries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> decoyReportsRefs<T extends Object>(
    Expression<T> Function($$DecoyReportsTableAnnotationComposer a) f,
  ) {
    final $$DecoyReportsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.decoyReports,
      getReferencedColumn: (t) => t.poolId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecoyReportsTableAnnotationComposer(
            $db: $db,
            $table: $db.decoyReports,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DecoyPoolsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DecoyPoolsTable,
          DecoyPoolRow,
          $$DecoyPoolsTableFilterComposer,
          $$DecoyPoolsTableOrderingComposer,
          $$DecoyPoolsTableAnnotationComposer,
          $$DecoyPoolsTableCreateCompanionBuilder,
          $$DecoyPoolsTableUpdateCompanionBuilder,
          (DecoyPoolRow, $$DecoyPoolsTableReferences),
          DecoyPoolRow,
          PrefetchHooks Function({bool entryId, bool decoyReportsRefs})
        > {
  $$DecoyPoolsTableTableManager(_$AppDatabase db, $DecoyPoolsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DecoyPoolsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DecoyPoolsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DecoyPoolsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> entryId = const Value.absent(),
                Value<String> face = const Value.absent(),
                Value<String> lang = const Value.absent(),
                Value<String> items = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> promptVersion = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
              }) => DecoyPoolsCompanion(
                id: id,
                entryId: entryId,
                face: face,
                lang: lang,
                items: items,
                status: status,
                source: source,
                promptVersion: promptVersion,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int entryId,
                required String face,
                Value<String> lang = const Value.absent(),
                required String items,
                Value<String> status = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<String> promptVersion = const Value.absent(),
                required DateTime updatedAt,
              }) => DecoyPoolsCompanion.insert(
                id: id,
                entryId: entryId,
                face: face,
                lang: lang,
                items: items,
                status: status,
                source: source,
                promptVersion: promptVersion,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DecoyPoolsTable, DecoyPoolRow>(table),
                  $$DecoyPoolsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({entryId = false, decoyReportsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (decoyReportsRefs) db.decoyReports],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (entryId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.entryId,
                        referencedTable: $$DecoyPoolsTableReferences
                            ._entryIdTable(db),
                        referencedColumn: $$DecoyPoolsTableReferences
                            ._entryIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [
                  if (decoyReportsRefs)
                    await $_getPrefetchedDataByColumns<
                      DecoyPoolRow,
                      $DecoyPoolsTable,
                      DecoyReportRow,
                      $DecoyReportsTable
                    >(
                      currentTable: table,
                      referencedTable: $$DecoyPoolsTableReferences
                          ._decoyReportsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$DecoyPoolsTableReferences(
                            db,
                            table,
                            p0,
                          ).decoyReportsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'pool_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$DecoyPoolsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DecoyPoolsTable,
      DecoyPoolRow,
      $$DecoyPoolsTableFilterComposer,
      $$DecoyPoolsTableOrderingComposer,
      $$DecoyPoolsTableAnnotationComposer,
      $$DecoyPoolsTableCreateCompanionBuilder,
      $$DecoyPoolsTableUpdateCompanionBuilder,
      (DecoyPoolRow, $$DecoyPoolsTableReferences),
      DecoyPoolRow,
      PrefetchHooks Function({bool entryId, bool decoyReportsRefs})
    >;
typedef $$DecoyReportsTableCreateCompanionBuilder =
    DecoyReportsCompanion Function({
      Value<int> id,
      required int poolId,
      required String item,
      required DateTime reportedAt,
    });
typedef $$DecoyReportsTableUpdateCompanionBuilder =
    DecoyReportsCompanion Function({
      Value<int> id,
      Value<int> poolId,
      Value<String> item,
      Value<DateTime> reportedAt,
    });

final class $$DecoyReportsTableReferences
    extends BaseReferences<_$AppDatabase, $DecoyReportsTable, DecoyReportRow> {
  $$DecoyReportsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DecoyPoolsTable _poolIdTable(_$AppDatabase db) =>
      db.decoyPools.createAlias('decoy_reports__pool_id__decoy_pools__id');

  $$DecoyPoolsTableProcessedTableManager get poolId {
    final $_column = $_itemColumn<int>('pool_id')!;

    final manager = $$DecoyPoolsTableTableManager(
      $_db,
      $_db.decoyPools,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_poolIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$DecoyReportsTableFilterComposer
    extends Composer<_$AppDatabase, $DecoyReportsTable> {
  $$DecoyReportsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get item => $composableBuilder(
    column: $table.item,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get reportedAt => $composableBuilder(
    column: $table.reportedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$DecoyPoolsTableFilterComposer get poolId {
    final $$DecoyPoolsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.poolId,
      referencedTable: $db.decoyPools,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecoyPoolsTableFilterComposer(
            $db: $db,
            $table: $db.decoyPools,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DecoyReportsTableOrderingComposer
    extends Composer<_$AppDatabase, $DecoyReportsTable> {
  $$DecoyReportsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get item => $composableBuilder(
    column: $table.item,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get reportedAt => $composableBuilder(
    column: $table.reportedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$DecoyPoolsTableOrderingComposer get poolId {
    final $$DecoyPoolsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.poolId,
      referencedTable: $db.decoyPools,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecoyPoolsTableOrderingComposer(
            $db: $db,
            $table: $db.decoyPools,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DecoyReportsTableAnnotationComposer
    extends Composer<_$AppDatabase, $DecoyReportsTable> {
  $$DecoyReportsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get item =>
      $composableBuilder(column: $table.item, builder: (column) => column);

  GeneratedColumn<DateTime> get reportedAt => $composableBuilder(
    column: $table.reportedAt,
    builder: (column) => column,
  );

  $$DecoyPoolsTableAnnotationComposer get poolId {
    final $$DecoyPoolsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.poolId,
      referencedTable: $db.decoyPools,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$DecoyPoolsTableAnnotationComposer(
            $db: $db,
            $table: $db.decoyPools,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$DecoyReportsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DecoyReportsTable,
          DecoyReportRow,
          $$DecoyReportsTableFilterComposer,
          $$DecoyReportsTableOrderingComposer,
          $$DecoyReportsTableAnnotationComposer,
          $$DecoyReportsTableCreateCompanionBuilder,
          $$DecoyReportsTableUpdateCompanionBuilder,
          (DecoyReportRow, $$DecoyReportsTableReferences),
          DecoyReportRow,
          PrefetchHooks Function({bool poolId})
        > {
  $$DecoyReportsTableTableManager(_$AppDatabase db, $DecoyReportsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DecoyReportsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DecoyReportsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DecoyReportsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> poolId = const Value.absent(),
                Value<String> item = const Value.absent(),
                Value<DateTime> reportedAt = const Value.absent(),
              }) => DecoyReportsCompanion(
                id: id,
                poolId: poolId,
                item: item,
                reportedAt: reportedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int poolId,
                required String item,
                required DateTime reportedAt,
              }) => DecoyReportsCompanion.insert(
                id: id,
                poolId: poolId,
                item: item,
                reportedAt: reportedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DecoyReportsTable, DecoyReportRow>(table),
                  $$DecoyReportsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({poolId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (poolId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.poolId,
                        referencedTable: $$DecoyReportsTableReferences
                            ._poolIdTable(db),
                        referencedColumn: $$DecoyReportsTableReferences
                            ._poolIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$DecoyReportsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DecoyReportsTable,
      DecoyReportRow,
      $$DecoyReportsTableFilterComposer,
      $$DecoyReportsTableOrderingComposer,
      $$DecoyReportsTableAnnotationComposer,
      $$DecoyReportsTableCreateCompanionBuilder,
      $$DecoyReportsTableUpdateCompanionBuilder,
      (DecoyReportRow, $$DecoyReportsTableReferences),
      DecoyReportRow,
      PrefetchHooks Function({bool poolId})
    >;
typedef $$GenerationJobsTableCreateCompanionBuilder =
    GenerationJobsCompanion Function({
      Value<int> id,
      required int entryId,
      required String faces,
      Value<int> attempts,
      Value<DateTime?> nextRetryAt,
      Value<String> status,
    });
typedef $$GenerationJobsTableUpdateCompanionBuilder =
    GenerationJobsCompanion Function({
      Value<int> id,
      Value<int> entryId,
      Value<String> faces,
      Value<int> attempts,
      Value<DateTime?> nextRetryAt,
      Value<String> status,
    });

final class $$GenerationJobsTableReferences
    extends
        BaseReferences<_$AppDatabase, $GenerationJobsTable, GenerationJobRow> {
  $$GenerationJobsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $EntriesTable _entryIdTable(_$AppDatabase db) =>
      db.entries.createAlias('generation_jobs__entry_id__entries__id');

  $$EntriesTableProcessedTableManager get entryId {
    final $_column = $_itemColumn<int>('entry_id')!;

    final manager = $$EntriesTableTableManager(
      $_db,
      $_db.entries,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_entryIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$GenerationJobsTableFilterComposer
    extends Composer<_$AppDatabase, $GenerationJobsTable> {
  $$GenerationJobsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get faces => $composableBuilder(
    column: $table.faces,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  $$EntriesTableFilterComposer get entryId {
    final $$EntriesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.entries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntriesTableFilterComposer(
            $db: $db,
            $table: $db.entries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GenerationJobsTableOrderingComposer
    extends Composer<_$AppDatabase, $GenerationJobsTable> {
  $$GenerationJobsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get faces => $composableBuilder(
    column: $table.faces,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  $$EntriesTableOrderingComposer get entryId {
    final $$EntriesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.entries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntriesTableOrderingComposer(
            $db: $db,
            $table: $db.entries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GenerationJobsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GenerationJobsTable> {
  $$GenerationJobsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get faces =>
      $composableBuilder(column: $table.faces, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  $$EntriesTableAnnotationComposer get entryId {
    final $$EntriesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.entryId,
      referencedTable: $db.entries,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$EntriesTableAnnotationComposer(
            $db: $db,
            $table: $db.entries,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GenerationJobsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GenerationJobsTable,
          GenerationJobRow,
          $$GenerationJobsTableFilterComposer,
          $$GenerationJobsTableOrderingComposer,
          $$GenerationJobsTableAnnotationComposer,
          $$GenerationJobsTableCreateCompanionBuilder,
          $$GenerationJobsTableUpdateCompanionBuilder,
          (GenerationJobRow, $$GenerationJobsTableReferences),
          GenerationJobRow,
          PrefetchHooks Function({bool entryId})
        > {
  $$GenerationJobsTableTableManager(
    _$AppDatabase db,
    $GenerationJobsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GenerationJobsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GenerationJobsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GenerationJobsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> entryId = const Value.absent(),
                Value<String> faces = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<DateTime?> nextRetryAt = const Value.absent(),
                Value<String> status = const Value.absent(),
              }) => GenerationJobsCompanion(
                id: id,
                entryId: entryId,
                faces: faces,
                attempts: attempts,
                nextRetryAt: nextRetryAt,
                status: status,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int entryId,
                required String faces,
                Value<int> attempts = const Value.absent(),
                Value<DateTime?> nextRetryAt = const Value.absent(),
                Value<String> status = const Value.absent(),
              }) => GenerationJobsCompanion.insert(
                id: id,
                entryId: entryId,
                faces: faces,
                attempts: attempts,
                nextRetryAt: nextRetryAt,
                status: status,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GenerationJobsTable, GenerationJobRow>(table),
                  $$GenerationJobsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({entryId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (entryId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.entryId,
                        referencedTable: $$GenerationJobsTableReferences
                            ._entryIdTable(db),
                        referencedColumn: $$GenerationJobsTableReferences
                            ._entryIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$GenerationJobsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GenerationJobsTable,
      GenerationJobRow,
      $$GenerationJobsTableFilterComposer,
      $$GenerationJobsTableOrderingComposer,
      $$GenerationJobsTableAnnotationComposer,
      $$GenerationJobsTableCreateCompanionBuilder,
      $$GenerationJobsTableUpdateCompanionBuilder,
      (GenerationJobRow, $$GenerationJobsTableReferences),
      GenerationJobRow,
      PrefetchHooks Function({bool entryId})
    >;
typedef $$DecoyCacheTableCreateCompanionBuilder = DecoyCacheCompanion Function({
  required String word,
  required String reading,
  required String lang,
  required String payload,
  Value<int> rowid,
});
typedef $$DecoyCacheTableUpdateCompanionBuilder = DecoyCacheCompanion Function({
  Value<String> word,
  Value<String> reading,
  Value<String> lang,
  Value<String> payload,
  Value<int> rowid,
});

class $$DecoyCacheTableFilterComposer
    extends Composer<_$AppDatabase, $DecoyCacheTable> {
  $$DecoyCacheTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get word => $composableBuilder(
    column: $table.word,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reading => $composableBuilder(
    column: $table.reading,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lang => $composableBuilder(
    column: $table.lang,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DecoyCacheTableOrderingComposer
    extends Composer<_$AppDatabase, $DecoyCacheTable> {
  $$DecoyCacheTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get word => $composableBuilder(
    column: $table.word,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reading => $composableBuilder(
    column: $table.reading,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lang => $composableBuilder(
    column: $table.lang,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DecoyCacheTableAnnotationComposer
    extends Composer<_$AppDatabase, $DecoyCacheTable> {
  $$DecoyCacheTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get word =>
      $composableBuilder(column: $table.word, builder: (column) => column);

  GeneratedColumn<String> get reading =>
      $composableBuilder(column: $table.reading, builder: (column) => column);

  GeneratedColumn<String> get lang =>
      $composableBuilder(column: $table.lang, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);
}

class $$DecoyCacheTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DecoyCacheTable,
          DecoyCacheRow,
          $$DecoyCacheTableFilterComposer,
          $$DecoyCacheTableOrderingComposer,
          $$DecoyCacheTableAnnotationComposer,
          $$DecoyCacheTableCreateCompanionBuilder,
          $$DecoyCacheTableUpdateCompanionBuilder,
          (
            DecoyCacheRow,
            BaseReferences<_$AppDatabase, $DecoyCacheTable, DecoyCacheRow>,
          ),
          DecoyCacheRow,
          PrefetchHooks Function()
        > {
  $$DecoyCacheTableTableManager(_$AppDatabase db, $DecoyCacheTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DecoyCacheTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DecoyCacheTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DecoyCacheTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> word = const Value.absent(),
                Value<String> reading = const Value.absent(),
                Value<String> lang = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DecoyCacheCompanion(
                word: word,
                reading: reading,
                lang: lang,
                payload: payload,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String word,
                required String reading,
                required String lang,
                required String payload,
                Value<int> rowid = const Value.absent(),
              }) => DecoyCacheCompanion.insert(
                word: word,
                reading: reading,
                lang: lang,
                payload: payload,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DecoyCacheTable, DecoyCacheRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DecoyCacheTable,
                    DecoyCacheRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DecoyCacheTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DecoyCacheTable,
      DecoyCacheRow,
      $$DecoyCacheTableFilterComposer,
      $$DecoyCacheTableOrderingComposer,
      $$DecoyCacheTableAnnotationComposer,
      $$DecoyCacheTableCreateCompanionBuilder,
      $$DecoyCacheTableUpdateCompanionBuilder,
      (
        DecoyCacheRow,
        BaseReferences<_$AppDatabase, $DecoyCacheTable, DecoyCacheRow>,
      ),
      DecoyCacheRow,
      PrefetchHooks Function()
    >;
typedef $$ReviewSessionsTableCreateCompanionBuilder =
    ReviewSessionsCompanion Function({
      Value<int> id,
      required int roundSize,
      required DateTime startedAt,
      Value<DateTime?> endedAt,
    });
typedef $$ReviewSessionsTableUpdateCompanionBuilder =
    ReviewSessionsCompanion Function({
      Value<int> id,
      Value<int> roundSize,
      Value<DateTime> startedAt,
      Value<DateTime?> endedAt,
    });

final class $$ReviewSessionsTableReferences
    extends
        BaseReferences<_$AppDatabase, $ReviewSessionsTable, ReviewSessionRow> {
  $$ReviewSessionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$ReviewLogsTable, List<ReviewLogRow>>
  _reviewLogsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.reviewLogs,
    aliasName: 'review_sessions__id__review_logs__session_id',
  );

  $$ReviewLogsTableProcessedTableManager get reviewLogsRefs {
    final manager = $$ReviewLogsTableTableManager(
      $_db,
      $_db.reviewLogs,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_reviewLogsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ReviewSessionsTableFilterComposer
    extends Composer<_$AppDatabase, $ReviewSessionsTable> {
  $$ReviewSessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get roundSize => $composableBuilder(
    column: $table.roundSize,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> reviewLogsRefs(
    Expression<bool> Function($$ReviewLogsTableFilterComposer f) f,
  ) {
    final $$ReviewLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reviewLogs,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReviewLogsTableFilterComposer(
            $db: $db,
            $table: $db.reviewLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ReviewSessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReviewSessionsTable> {
  $$ReviewSessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get roundSize => $composableBuilder(
    column: $table.roundSize,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get endedAt => $composableBuilder(
    column: $table.endedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ReviewSessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReviewSessionsTable> {
  $$ReviewSessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get roundSize =>
      $composableBuilder(column: $table.roundSize, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get endedAt =>
      $composableBuilder(column: $table.endedAt, builder: (column) => column);

  Expression<T> reviewLogsRefs<T extends Object>(
    Expression<T> Function($$ReviewLogsTableAnnotationComposer a) f,
  ) {
    final $$ReviewLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.reviewLogs,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReviewLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.reviewLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ReviewSessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReviewSessionsTable,
          ReviewSessionRow,
          $$ReviewSessionsTableFilterComposer,
          $$ReviewSessionsTableOrderingComposer,
          $$ReviewSessionsTableAnnotationComposer,
          $$ReviewSessionsTableCreateCompanionBuilder,
          $$ReviewSessionsTableUpdateCompanionBuilder,
          (ReviewSessionRow, $$ReviewSessionsTableReferences),
          ReviewSessionRow,
          PrefetchHooks Function({bool reviewLogsRefs})
        > {
  $$ReviewSessionsTableTableManager(
    _$AppDatabase db,
    $ReviewSessionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReviewSessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReviewSessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReviewSessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> roundSize = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime?> endedAt = const Value.absent(),
              }) => ReviewSessionsCompanion(
                id: id,
                roundSize: roundSize,
                startedAt: startedAt,
                endedAt: endedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int roundSize,
                required DateTime startedAt,
                Value<DateTime?> endedAt = const Value.absent(),
              }) => ReviewSessionsCompanion.insert(
                id: id,
                roundSize: roundSize,
                startedAt: startedAt,
                endedAt: endedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReviewSessionsTable, ReviewSessionRow>(table),
                  $$ReviewSessionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({reviewLogsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (reviewLogsRefs) db.reviewLogs],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (reviewLogsRefs)
                    await $_getPrefetchedDataByColumns<
                      ReviewSessionRow,
                      $ReviewSessionsTable,
                      ReviewLogRow,
                      $ReviewLogsTable
                    >(
                      currentTable: table,
                      referencedTable: $$ReviewSessionsTableReferences
                          ._reviewLogsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$ReviewSessionsTableReferences(
                            db,
                            table,
                            p0,
                          ).reviewLogsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'session_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ReviewSessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReviewSessionsTable,
      ReviewSessionRow,
      $$ReviewSessionsTableFilterComposer,
      $$ReviewSessionsTableOrderingComposer,
      $$ReviewSessionsTableAnnotationComposer,
      $$ReviewSessionsTableCreateCompanionBuilder,
      $$ReviewSessionsTableUpdateCompanionBuilder,
      (ReviewSessionRow, $$ReviewSessionsTableReferences),
      ReviewSessionRow,
      PrefetchHooks Function({bool reviewLogsRefs})
    >;
typedef $$ReviewLogsTableCreateCompanionBuilder = ReviewLogsCompanion Function({
  Value<int> id,
  required int cardId,
  Value<int?> sessionId,
  Value<int> roundNo,
  required String grade,
  required bool correct,
  required String chosenOption,
  required int responseMs,
  Value<bool> guessed,
  required DateTime reviewedAt,
});
typedef $$ReviewLogsTableUpdateCompanionBuilder = ReviewLogsCompanion Function({
  Value<int> id,
  Value<int> cardId,
  Value<int?> sessionId,
  Value<int> roundNo,
  Value<String> grade,
  Value<bool> correct,
  Value<String> chosenOption,
  Value<int> responseMs,
  Value<bool> guessed,
  Value<DateTime> reviewedAt,
});

final class $$ReviewLogsTableReferences
    extends BaseReferences<_$AppDatabase, $ReviewLogsTable, ReviewLogRow> {
  $$ReviewLogsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $CardsTable _cardIdTable(_$AppDatabase db) =>
      db.cards.createAlias('review_logs__card_id__cards__id');

  $$CardsTableProcessedTableManager get cardId {
    final $_column = $_itemColumn<int>('card_id')!;

    final manager = $$CardsTableTableManager(
      $_db,
      $_db.cards,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_cardIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ReviewSessionsTable _sessionIdTable(_$AppDatabase db) => db
      .reviewSessions
      .createAlias('review_logs__session_id__review_sessions__id');

  $$ReviewSessionsTableProcessedTableManager? get sessionId {
    final $_column = $_itemColumn<int>('session_id');
    if ($_column == null) return null;
    final manager = $$ReviewSessionsTableTableManager(
      $_db,
      $_db.reviewSessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ReviewLogsTableFilterComposer
    extends Composer<_$AppDatabase, $ReviewLogsTable> {
  $$ReviewLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get roundNo => $composableBuilder(
    column: $table.roundNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get grade => $composableBuilder(
    column: $table.grade,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get correct => $composableBuilder(
    column: $table.correct,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get chosenOption => $composableBuilder(
    column: $table.chosenOption,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get responseMs => $composableBuilder(
    column: $table.responseMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get guessed => $composableBuilder(
    column: $table.guessed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get reviewedAt => $composableBuilder(
    column: $table.reviewedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$CardsTableFilterComposer get cardId {
    final $$CardsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CardsTableFilterComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ReviewSessionsTableFilterComposer get sessionId {
    final $$ReviewSessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.reviewSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReviewSessionsTableFilterComposer(
            $db: $db,
            $table: $db.reviewSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReviewLogsTableOrderingComposer
    extends Composer<_$AppDatabase, $ReviewLogsTable> {
  $$ReviewLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get roundNo => $composableBuilder(
    column: $table.roundNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get grade => $composableBuilder(
    column: $table.grade,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get correct => $composableBuilder(
    column: $table.correct,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get chosenOption => $composableBuilder(
    column: $table.chosenOption,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get responseMs => $composableBuilder(
    column: $table.responseMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get guessed => $composableBuilder(
    column: $table.guessed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get reviewedAt => $composableBuilder(
    column: $table.reviewedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$CardsTableOrderingComposer get cardId {
    final $$CardsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CardsTableOrderingComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ReviewSessionsTableOrderingComposer get sessionId {
    final $$ReviewSessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.reviewSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReviewSessionsTableOrderingComposer(
            $db: $db,
            $table: $db.reviewSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReviewLogsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ReviewLogsTable> {
  $$ReviewLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get roundNo =>
      $composableBuilder(column: $table.roundNo, builder: (column) => column);

  GeneratedColumn<String> get grade =>
      $composableBuilder(column: $table.grade, builder: (column) => column);

  GeneratedColumn<bool> get correct =>
      $composableBuilder(column: $table.correct, builder: (column) => column);

  GeneratedColumn<String> get chosenOption => $composableBuilder(
    column: $table.chosenOption,
    builder: (column) => column,
  );

  GeneratedColumn<int> get responseMs => $composableBuilder(
    column: $table.responseMs,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get guessed =>
      $composableBuilder(column: $table.guessed, builder: (column) => column);

  GeneratedColumn<DateTime> get reviewedAt => $composableBuilder(
    column: $table.reviewedAt,
    builder: (column) => column,
  );

  $$CardsTableAnnotationComposer get cardId {
    final $$CardsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.cardId,
      referencedTable: $db.cards,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CardsTableAnnotationComposer(
            $db: $db,
            $table: $db.cards,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ReviewSessionsTableAnnotationComposer get sessionId {
    final $$ReviewSessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.reviewSessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ReviewSessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.reviewSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ReviewLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ReviewLogsTable,
          ReviewLogRow,
          $$ReviewLogsTableFilterComposer,
          $$ReviewLogsTableOrderingComposer,
          $$ReviewLogsTableAnnotationComposer,
          $$ReviewLogsTableCreateCompanionBuilder,
          $$ReviewLogsTableUpdateCompanionBuilder,
          (ReviewLogRow, $$ReviewLogsTableReferences),
          ReviewLogRow,
          PrefetchHooks Function({bool cardId, bool sessionId})
        > {
  $$ReviewLogsTableTableManager(_$AppDatabase db, $ReviewLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ReviewLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ReviewLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ReviewLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> cardId = const Value.absent(),
                Value<int?> sessionId = const Value.absent(),
                Value<int> roundNo = const Value.absent(),
                Value<String> grade = const Value.absent(),
                Value<bool> correct = const Value.absent(),
                Value<String> chosenOption = const Value.absent(),
                Value<int> responseMs = const Value.absent(),
                Value<bool> guessed = const Value.absent(),
                Value<DateTime> reviewedAt = const Value.absent(),
              }) => ReviewLogsCompanion(
                id: id,
                cardId: cardId,
                sessionId: sessionId,
                roundNo: roundNo,
                grade: grade,
                correct: correct,
                chosenOption: chosenOption,
                responseMs: responseMs,
                guessed: guessed,
                reviewedAt: reviewedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int cardId,
                Value<int?> sessionId = const Value.absent(),
                Value<int> roundNo = const Value.absent(),
                required String grade,
                required bool correct,
                required String chosenOption,
                required int responseMs,
                Value<bool> guessed = const Value.absent(),
                required DateTime reviewedAt,
              }) => ReviewLogsCompanion.insert(
                id: id,
                cardId: cardId,
                sessionId: sessionId,
                roundNo: roundNo,
                grade: grade,
                correct: correct,
                chosenOption: chosenOption,
                responseMs: responseMs,
                guessed: guessed,
                reviewedAt: reviewedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReviewLogsTable, ReviewLogRow>(table),
                  $$ReviewLogsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({cardId = false, sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (cardId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.cardId,
                        referencedTable: $$ReviewLogsTableReferences
                            ._cardIdTable(db),
                        referencedColumn: $$ReviewLogsTableReferences
                            ._cardIdTable(db)
                            .id,
                      ) as T;
                    }
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $$ReviewLogsTableReferences
                            ._sessionIdTable(db),
                        referencedColumn: $$ReviewLogsTableReferences
                            ._sessionIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ReviewLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ReviewLogsTable,
      ReviewLogRow,
      $$ReviewLogsTableFilterComposer,
      $$ReviewLogsTableOrderingComposer,
      $$ReviewLogsTableAnnotationComposer,
      $$ReviewLogsTableCreateCompanionBuilder,
      $$ReviewLogsTableUpdateCompanionBuilder,
      (ReviewLogRow, $$ReviewLogsTableReferences),
      ReviewLogRow,
      PrefetchHooks Function({bool cardId, bool sessionId})
    >;
typedef $$LlmProvidersTableCreateCompanionBuilder =
    LlmProvidersCompanion Function({
      Value<int> id,
      required String type,
      required String label,
      Value<String?> baseUrl,
      Value<String?> defaultModel,
      Value<int> priority,
      Value<bool> enabled,
      Value<int?> dailyTokenCap,
      Value<double?> dailyCostCap,
      Value<bool> aiConsented,
    });
typedef $$LlmProvidersTableUpdateCompanionBuilder =
    LlmProvidersCompanion Function({
      Value<int> id,
      Value<String> type,
      Value<String> label,
      Value<String?> baseUrl,
      Value<String?> defaultModel,
      Value<int> priority,
      Value<bool> enabled,
      Value<int?> dailyTokenCap,
      Value<double?> dailyCostCap,
      Value<bool> aiConsented,
    });

final class $$LlmProvidersTableReferences
    extends BaseReferences<_$AppDatabase, $LlmProvidersTable, LlmProviderRow> {
  $$LlmProvidersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$LlmUsageTable, List<LlmUsageRow>>
  _llmUsageRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.llmUsage,
    aliasName: 'llm_providers__id__llm_usage__provider_id',
  );

  $$LlmUsageTableProcessedTableManager get llmUsageRefs {
    final manager = $$LlmUsageTableTableManager(
      $_db,
      $_db.llmUsage,
    ).filter((f) => f.providerId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_llmUsageRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$LlmRoutesTable, List<LlmRouteRow>>
  _llmRoutesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.llmRoutes,
    aliasName: 'llm_providers__id__llm_routes__provider_id',
  );

  $$LlmRoutesTableProcessedTableManager get llmRoutesRefs {
    final manager = $$LlmRoutesTableTableManager(
      $_db,
      $_db.llmRoutes,
    ).filter((f) => f.providerId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_llmRoutesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$LlmProvidersTableFilterComposer
    extends Composer<_$AppDatabase, $LlmProvidersTable> {
  $$LlmProvidersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseUrl => $composableBuilder(
    column: $table.baseUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get defaultModel => $composableBuilder(
    column: $table.defaultModel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get dailyTokenCap => $composableBuilder(
    column: $table.dailyTokenCap,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get dailyCostCap => $composableBuilder(
    column: $table.dailyCostCap,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get aiConsented => $composableBuilder(
    column: $table.aiConsented,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> llmUsageRefs(
    Expression<bool> Function($$LlmUsageTableFilterComposer f) f,
  ) {
    final $$LlmUsageTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.llmUsage,
      getReferencedColumn: (t) => t.providerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LlmUsageTableFilterComposer(
            $db: $db,
            $table: $db.llmUsage,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> llmRoutesRefs(
    Expression<bool> Function($$LlmRoutesTableFilterComposer f) f,
  ) {
    final $$LlmRoutesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.llmRoutes,
      getReferencedColumn: (t) => t.providerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LlmRoutesTableFilterComposer(
            $db: $db,
            $table: $db.llmRoutes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LlmProvidersTableOrderingComposer
    extends Composer<_$AppDatabase, $LlmProvidersTable> {
  $$LlmProvidersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseUrl => $composableBuilder(
    column: $table.baseUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get defaultModel => $composableBuilder(
    column: $table.defaultModel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get dailyTokenCap => $composableBuilder(
    column: $table.dailyTokenCap,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get dailyCostCap => $composableBuilder(
    column: $table.dailyCostCap,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get aiConsented => $composableBuilder(
    column: $table.aiConsented,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LlmProvidersTableAnnotationComposer
    extends Composer<_$AppDatabase, $LlmProvidersTable> {
  $$LlmProvidersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get baseUrl =>
      $composableBuilder(column: $table.baseUrl, builder: (column) => column);

  GeneratedColumn<String> get defaultModel => $composableBuilder(
    column: $table.defaultModel,
    builder: (column) => column,
  );

  GeneratedColumn<int> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumn<bool> get enabled =>
      $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<int> get dailyTokenCap => $composableBuilder(
    column: $table.dailyTokenCap,
    builder: (column) => column,
  );

  GeneratedColumn<double> get dailyCostCap => $composableBuilder(
    column: $table.dailyCostCap,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get aiConsented => $composableBuilder(
    column: $table.aiConsented,
    builder: (column) => column,
  );

  Expression<T> llmUsageRefs<T extends Object>(
    Expression<T> Function($$LlmUsageTableAnnotationComposer a) f,
  ) {
    final $$LlmUsageTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.llmUsage,
      getReferencedColumn: (t) => t.providerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LlmUsageTableAnnotationComposer(
            $db: $db,
            $table: $db.llmUsage,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> llmRoutesRefs<T extends Object>(
    Expression<T> Function($$LlmRoutesTableAnnotationComposer a) f,
  ) {
    final $$LlmRoutesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.llmRoutes,
      getReferencedColumn: (t) => t.providerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LlmRoutesTableAnnotationComposer(
            $db: $db,
            $table: $db.llmRoutes,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$LlmProvidersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LlmProvidersTable,
          LlmProviderRow,
          $$LlmProvidersTableFilterComposer,
          $$LlmProvidersTableOrderingComposer,
          $$LlmProvidersTableAnnotationComposer,
          $$LlmProvidersTableCreateCompanionBuilder,
          $$LlmProvidersTableUpdateCompanionBuilder,
          (LlmProviderRow, $$LlmProvidersTableReferences),
          LlmProviderRow,
          PrefetchHooks Function({bool llmUsageRefs, bool llmRoutesRefs})
        > {
  $$LlmProvidersTableTableManager(_$AppDatabase db, $LlmProvidersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LlmProvidersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LlmProvidersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LlmProvidersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<String?> baseUrl = const Value.absent(),
                Value<String?> defaultModel = const Value.absent(),
                Value<int> priority = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<int?> dailyTokenCap = const Value.absent(),
                Value<double?> dailyCostCap = const Value.absent(),
                Value<bool> aiConsented = const Value.absent(),
              }) => LlmProvidersCompanion(
                id: id,
                type: type,
                label: label,
                baseUrl: baseUrl,
                defaultModel: defaultModel,
                priority: priority,
                enabled: enabled,
                dailyTokenCap: dailyTokenCap,
                dailyCostCap: dailyCostCap,
                aiConsented: aiConsented,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String type,
                required String label,
                Value<String?> baseUrl = const Value.absent(),
                Value<String?> defaultModel = const Value.absent(),
                Value<int> priority = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<int?> dailyTokenCap = const Value.absent(),
                Value<double?> dailyCostCap = const Value.absent(),
                Value<bool> aiConsented = const Value.absent(),
              }) => LlmProvidersCompanion.insert(
                id: id,
                type: type,
                label: label,
                baseUrl: baseUrl,
                defaultModel: defaultModel,
                priority: priority,
                enabled: enabled,
                dailyTokenCap: dailyTokenCap,
                dailyCostCap: dailyCostCap,
                aiConsented: aiConsented,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LlmProvidersTable, LlmProviderRow>(table),
                  $$LlmProvidersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({llmUsageRefs = false, llmRoutesRefs = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (llmUsageRefs) db.llmUsage,
                    if (llmRoutesRefs) db.llmRoutes,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (llmUsageRefs)
                        await $_getPrefetchedDataByColumns<
                          LlmProviderRow,
                          $LlmProvidersTable,
                          LlmUsageRow,
                          $LlmUsageTable
                        >(
                          currentTable: table,
                          referencedTable: $$LlmProvidersTableReferences
                              ._llmUsageRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LlmProvidersTableReferences(
                                db,
                                table,
                                p0,
                              ).llmUsageRefs,
                          currentColumn: 'id',
                          referencedColumn: 'provider_id',
                          typedResults: items,
                        ),
                      if (llmRoutesRefs)
                        await $_getPrefetchedDataByColumns<
                          LlmProviderRow,
                          $LlmProvidersTable,
                          LlmRouteRow,
                          $LlmRoutesTable
                        >(
                          currentTable: table,
                          referencedTable: $$LlmProvidersTableReferences
                              ._llmRoutesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$LlmProvidersTableReferences(
                                db,
                                table,
                                p0,
                              ).llmRoutesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'provider_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$LlmProvidersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LlmProvidersTable,
      LlmProviderRow,
      $$LlmProvidersTableFilterComposer,
      $$LlmProvidersTableOrderingComposer,
      $$LlmProvidersTableAnnotationComposer,
      $$LlmProvidersTableCreateCompanionBuilder,
      $$LlmProvidersTableUpdateCompanionBuilder,
      (LlmProviderRow, $$LlmProvidersTableReferences),
      LlmProviderRow,
      PrefetchHooks Function({bool llmUsageRefs, bool llmRoutesRefs})
    >;
typedef $$LlmUsageTableCreateCompanionBuilder = LlmUsageCompanion Function({
  Value<int> id,
  required int providerId,
  required String task,
  Value<int> inputTokens,
  Value<int> cachedTokens,
  Value<int> outputTokens,
  required DateTime createdAt,
});
typedef $$LlmUsageTableUpdateCompanionBuilder = LlmUsageCompanion Function({
  Value<int> id,
  Value<int> providerId,
  Value<String> task,
  Value<int> inputTokens,
  Value<int> cachedTokens,
  Value<int> outputTokens,
  Value<DateTime> createdAt,
});

final class $$LlmUsageTableReferences
    extends BaseReferences<_$AppDatabase, $LlmUsageTable, LlmUsageRow> {
  $$LlmUsageTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LlmProvidersTable _providerIdTable(_$AppDatabase db) =>
      db.llmProviders.createAlias('llm_usage__provider_id__llm_providers__id');

  $$LlmProvidersTableProcessedTableManager get providerId {
    final $_column = $_itemColumn<int>('provider_id')!;

    final manager = $$LlmProvidersTableTableManager(
      $_db,
      $_db.llmProviders,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_providerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$LlmUsageTableFilterComposer
    extends Composer<_$AppDatabase, $LlmUsageTable> {
  $$LlmUsageTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get task => $composableBuilder(
    column: $table.task,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get inputTokens => $composableBuilder(
    column: $table.inputTokens,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cachedTokens => $composableBuilder(
    column: $table.cachedTokens,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get outputTokens => $composableBuilder(
    column: $table.outputTokens,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$LlmProvidersTableFilterComposer get providerId {
    final $$LlmProvidersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.providerId,
      referencedTable: $db.llmProviders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LlmProvidersTableFilterComposer(
            $db: $db,
            $table: $db.llmProviders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LlmUsageTableOrderingComposer
    extends Composer<_$AppDatabase, $LlmUsageTable> {
  $$LlmUsageTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get task => $composableBuilder(
    column: $table.task,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get inputTokens => $composableBuilder(
    column: $table.inputTokens,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cachedTokens => $composableBuilder(
    column: $table.cachedTokens,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get outputTokens => $composableBuilder(
    column: $table.outputTokens,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$LlmProvidersTableOrderingComposer get providerId {
    final $$LlmProvidersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.providerId,
      referencedTable: $db.llmProviders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LlmProvidersTableOrderingComposer(
            $db: $db,
            $table: $db.llmProviders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LlmUsageTableAnnotationComposer
    extends Composer<_$AppDatabase, $LlmUsageTable> {
  $$LlmUsageTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get task =>
      $composableBuilder(column: $table.task, builder: (column) => column);

  GeneratedColumn<int> get inputTokens => $composableBuilder(
    column: $table.inputTokens,
    builder: (column) => column,
  );

  GeneratedColumn<int> get cachedTokens => $composableBuilder(
    column: $table.cachedTokens,
    builder: (column) => column,
  );

  GeneratedColumn<int> get outputTokens => $composableBuilder(
    column: $table.outputTokens,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$LlmProvidersTableAnnotationComposer get providerId {
    final $$LlmProvidersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.providerId,
      referencedTable: $db.llmProviders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LlmProvidersTableAnnotationComposer(
            $db: $db,
            $table: $db.llmProviders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LlmUsageTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LlmUsageTable,
          LlmUsageRow,
          $$LlmUsageTableFilterComposer,
          $$LlmUsageTableOrderingComposer,
          $$LlmUsageTableAnnotationComposer,
          $$LlmUsageTableCreateCompanionBuilder,
          $$LlmUsageTableUpdateCompanionBuilder,
          (LlmUsageRow, $$LlmUsageTableReferences),
          LlmUsageRow,
          PrefetchHooks Function({bool providerId})
        > {
  $$LlmUsageTableTableManager(_$AppDatabase db, $LlmUsageTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LlmUsageTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LlmUsageTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LlmUsageTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> providerId = const Value.absent(),
                Value<String> task = const Value.absent(),
                Value<int> inputTokens = const Value.absent(),
                Value<int> cachedTokens = const Value.absent(),
                Value<int> outputTokens = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
              }) => LlmUsageCompanion(
                id: id,
                providerId: providerId,
                task: task,
                inputTokens: inputTokens,
                cachedTokens: cachedTokens,
                outputTokens: outputTokens,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int providerId,
                required String task,
                Value<int> inputTokens = const Value.absent(),
                Value<int> cachedTokens = const Value.absent(),
                Value<int> outputTokens = const Value.absent(),
                required DateTime createdAt,
              }) => LlmUsageCompanion.insert(
                id: id,
                providerId: providerId,
                task: task,
                inputTokens: inputTokens,
                cachedTokens: cachedTokens,
                outputTokens: outputTokens,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LlmUsageTable, LlmUsageRow>(table),
                  $$LlmUsageTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({providerId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (providerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.providerId,
                        referencedTable: $$LlmUsageTableReferences
                            ._providerIdTable(db),
                        referencedColumn: $$LlmUsageTableReferences
                            ._providerIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LlmUsageTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LlmUsageTable,
      LlmUsageRow,
      $$LlmUsageTableFilterComposer,
      $$LlmUsageTableOrderingComposer,
      $$LlmUsageTableAnnotationComposer,
      $$LlmUsageTableCreateCompanionBuilder,
      $$LlmUsageTableUpdateCompanionBuilder,
      (LlmUsageRow, $$LlmUsageTableReferences),
      LlmUsageRow,
      PrefetchHooks Function({bool providerId})
    >;
typedef $$LlmRoutesTableCreateCompanionBuilder = LlmRoutesCompanion Function({
  required String task,
  required int providerId,
  Value<String?> model,
  Value<int> rowid,
});
typedef $$LlmRoutesTableUpdateCompanionBuilder = LlmRoutesCompanion Function({
  Value<String> task,
  Value<int> providerId,
  Value<String?> model,
  Value<int> rowid,
});

final class $$LlmRoutesTableReferences
    extends BaseReferences<_$AppDatabase, $LlmRoutesTable, LlmRouteRow> {
  $$LlmRoutesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $LlmProvidersTable _providerIdTable(_$AppDatabase db) =>
      db.llmProviders.createAlias('llm_routes__provider_id__llm_providers__id');

  $$LlmProvidersTableProcessedTableManager get providerId {
    final $_column = $_itemColumn<int>('provider_id')!;

    final manager = $$LlmProvidersTableTableManager(
      $_db,
      $_db.llmProviders,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_providerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$LlmRoutesTableFilterComposer
    extends Composer<_$AppDatabase, $LlmRoutesTable> {
  $$LlmRoutesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get task => $composableBuilder(
    column: $table.task,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnFilters(column),
  );

  $$LlmProvidersTableFilterComposer get providerId {
    final $$LlmProvidersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.providerId,
      referencedTable: $db.llmProviders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LlmProvidersTableFilterComposer(
            $db: $db,
            $table: $db.llmProviders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LlmRoutesTableOrderingComposer
    extends Composer<_$AppDatabase, $LlmRoutesTable> {
  $$LlmRoutesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get task => $composableBuilder(
    column: $table.task,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get model => $composableBuilder(
    column: $table.model,
    builder: (column) => ColumnOrderings(column),
  );

  $$LlmProvidersTableOrderingComposer get providerId {
    final $$LlmProvidersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.providerId,
      referencedTable: $db.llmProviders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LlmProvidersTableOrderingComposer(
            $db: $db,
            $table: $db.llmProviders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LlmRoutesTableAnnotationComposer
    extends Composer<_$AppDatabase, $LlmRoutesTable> {
  $$LlmRoutesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get task =>
      $composableBuilder(column: $table.task, builder: (column) => column);

  GeneratedColumn<String> get model =>
      $composableBuilder(column: $table.model, builder: (column) => column);

  $$LlmProvidersTableAnnotationComposer get providerId {
    final $$LlmProvidersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.providerId,
      referencedTable: $db.llmProviders,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$LlmProvidersTableAnnotationComposer(
            $db: $db,
            $table: $db.llmProviders,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$LlmRoutesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $LlmRoutesTable,
          LlmRouteRow,
          $$LlmRoutesTableFilterComposer,
          $$LlmRoutesTableOrderingComposer,
          $$LlmRoutesTableAnnotationComposer,
          $$LlmRoutesTableCreateCompanionBuilder,
          $$LlmRoutesTableUpdateCompanionBuilder,
          (LlmRouteRow, $$LlmRoutesTableReferences),
          LlmRouteRow,
          PrefetchHooks Function({bool providerId})
        > {
  $$LlmRoutesTableTableManager(_$AppDatabase db, $LlmRoutesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LlmRoutesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LlmRoutesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LlmRoutesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> task = const Value.absent(),
                Value<int> providerId = const Value.absent(),
                Value<String?> model = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LlmRoutesCompanion(
                task: task,
                providerId: providerId,
                model: model,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String task,
                required int providerId,
                Value<String?> model = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LlmRoutesCompanion.insert(
                task: task,
                providerId: providerId,
                model: model,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$LlmRoutesTable, LlmRouteRow>(table),
                  $$LlmRoutesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({providerId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (providerId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.providerId,
                        referencedTable: $$LlmRoutesTableReferences
                            ._providerIdTable(db),
                        referencedColumn: $$LlmRoutesTableReferences
                            ._providerIdTable(db)
                            .id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$LlmRoutesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $LlmRoutesTable,
      LlmRouteRow,
      $$LlmRoutesTableFilterComposer,
      $$LlmRoutesTableOrderingComposer,
      $$LlmRoutesTableAnnotationComposer,
      $$LlmRoutesTableCreateCompanionBuilder,
      $$LlmRoutesTableUpdateCompanionBuilder,
      (LlmRouteRow, $$LlmRoutesTableReferences),
      LlmRouteRow,
      PrefetchHooks Function({bool providerId})
    >;
typedef $$DictionaryMetaTableCreateCompanionBuilder =
    DictionaryMetaCompanion Function({
      required String version,
      required String checksum,
      required DateTime downloadedAt,
      Value<int> rowid,
    });
typedef $$DictionaryMetaTableUpdateCompanionBuilder =
    DictionaryMetaCompanion Function({
      Value<String> version,
      Value<String> checksum,
      Value<DateTime> downloadedAt,
      Value<int> rowid,
    });

class $$DictionaryMetaTableFilterComposer
    extends Composer<_$AppDatabase, $DictionaryMetaTable> {
  $$DictionaryMetaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get checksum => $composableBuilder(
    column: $table.checksum,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get downloadedAt => $composableBuilder(
    column: $table.downloadedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DictionaryMetaTableOrderingComposer
    extends Composer<_$AppDatabase, $DictionaryMetaTable> {
  $$DictionaryMetaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get version => $composableBuilder(
    column: $table.version,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get checksum => $composableBuilder(
    column: $table.checksum,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get downloadedAt => $composableBuilder(
    column: $table.downloadedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DictionaryMetaTableAnnotationComposer
    extends Composer<_$AppDatabase, $DictionaryMetaTable> {
  $$DictionaryMetaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get version =>
      $composableBuilder(column: $table.version, builder: (column) => column);

  GeneratedColumn<String> get checksum =>
      $composableBuilder(column: $table.checksum, builder: (column) => column);

  GeneratedColumn<DateTime> get downloadedAt => $composableBuilder(
    column: $table.downloadedAt,
    builder: (column) => column,
  );
}

class $$DictionaryMetaTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DictionaryMetaTable,
          DictionaryMetaRow,
          $$DictionaryMetaTableFilterComposer,
          $$DictionaryMetaTableOrderingComposer,
          $$DictionaryMetaTableAnnotationComposer,
          $$DictionaryMetaTableCreateCompanionBuilder,
          $$DictionaryMetaTableUpdateCompanionBuilder,
          (
            DictionaryMetaRow,
            BaseReferences<
              _$AppDatabase,
              $DictionaryMetaTable,
              DictionaryMetaRow
            >,
          ),
          DictionaryMetaRow,
          PrefetchHooks Function()
        > {
  $$DictionaryMetaTableTableManager(
    _$AppDatabase db,
    $DictionaryMetaTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$DictionaryMetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DictionaryMetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DictionaryMetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> version = const Value.absent(),
                Value<String> checksum = const Value.absent(),
                Value<DateTime> downloadedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DictionaryMetaCompanion(
                version: version,
                checksum: checksum,
                downloadedAt: downloadedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String version,
                required String checksum,
                required DateTime downloadedAt,
                Value<int> rowid = const Value.absent(),
              }) => DictionaryMetaCompanion.insert(
                version: version,
                checksum: checksum,
                downloadedAt: downloadedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DictionaryMetaTable, DictionaryMetaRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $DictionaryMetaTable,
                    DictionaryMetaRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DictionaryMetaTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DictionaryMetaTable,
      DictionaryMetaRow,
      $$DictionaryMetaTableFilterComposer,
      $$DictionaryMetaTableOrderingComposer,
      $$DictionaryMetaTableAnnotationComposer,
      $$DictionaryMetaTableCreateCompanionBuilder,
      $$DictionaryMetaTableUpdateCompanionBuilder,
      (
        DictionaryMetaRow,
        BaseReferences<_$AppDatabase, $DictionaryMetaTable, DictionaryMetaRow>,
      ),
      DictionaryMetaRow,
      PrefetchHooks Function()
    >;
typedef $$SettingsTableCreateCompanionBuilder = SettingsCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SettingsTableUpdateCompanionBuilder = SettingsCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SettingsTableFilterComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SettingsTableOrderingComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SettingsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsTable,
          SettingRow,
          $$SettingsTableFilterComposer,
          $$SettingsTableOrderingComposer,
          $$SettingsTableAnnotationComposer,
          $$SettingsTableCreateCompanionBuilder,
          $$SettingsTableUpdateCompanionBuilder,
          (
            SettingRow,
            BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>,
          ),
          SettingRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableManager(_$AppDatabase db, $SettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTable, SettingRow>(table),
                  BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsTable,
      SettingRow,
      $$SettingsTableFilterComposer,
      $$SettingsTableOrderingComposer,
      $$SettingsTableAnnotationComposer,
      $$SettingsTableCreateCompanionBuilder,
      $$SettingsTableUpdateCompanionBuilder,
      (SettingRow, BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>),
      SettingRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$DecksTableTableManager get decks =>
      $$DecksTableTableManager(_db, _db.decks);
  $$EntriesTableTableManager get entries =>
      $$EntriesTableTableManager(_db, _db.entries);
  $$CardsTableTableManager get cards =>
      $$CardsTableTableManager(_db, _db.cards);
  $$DecoyPoolsTableTableManager get decoyPools =>
      $$DecoyPoolsTableTableManager(_db, _db.decoyPools);
  $$DecoyReportsTableTableManager get decoyReports =>
      $$DecoyReportsTableTableManager(_db, _db.decoyReports);
  $$GenerationJobsTableTableManager get generationJobs =>
      $$GenerationJobsTableTableManager(_db, _db.generationJobs);
  $$DecoyCacheTableTableManager get decoyCache =>
      $$DecoyCacheTableTableManager(_db, _db.decoyCache);
  $$ReviewSessionsTableTableManager get reviewSessions =>
      $$ReviewSessionsTableTableManager(_db, _db.reviewSessions);
  $$ReviewLogsTableTableManager get reviewLogs =>
      $$ReviewLogsTableTableManager(_db, _db.reviewLogs);
  $$LlmProvidersTableTableManager get llmProviders =>
      $$LlmProvidersTableTableManager(_db, _db.llmProviders);
  $$LlmUsageTableTableManager get llmUsage =>
      $$LlmUsageTableTableManager(_db, _db.llmUsage);
  $$LlmRoutesTableTableManager get llmRoutes =>
      $$LlmRoutesTableTableManager(_db, _db.llmRoutes);
  $$DictionaryMetaTableTableManager get dictionaryMeta =>
      $$DictionaryMetaTableTableManager(_db, _db.dictionaryMeta);
  $$SettingsTableTableManager get settings =>
      $$SettingsTableTableManager(_db, _db.settings);
}
