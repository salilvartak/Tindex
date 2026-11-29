// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $SavedStoriesTable extends SavedStories with TableInfo<$SavedStoriesTable, SavedStory> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SavedStoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jsonMeta = const VerificationMeta('json');
  @override
  late final GeneratedColumn<String> json = GeneratedColumn<String>(
    'json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _savedAtMeta = const VerificationMeta('savedAt');
  @override
  late final GeneratedColumn<int> savedAt = GeneratedColumn<int>(
    'saved_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, json, savedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'saved_stories';
  @override
  VerificationContext validateIntegrity(Insertable<SavedStory> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('json')) {
      context.handle(_jsonMeta, json.isAcceptableOrUnknown(data['json']!, _jsonMeta));
    } else if (isInserting) {
      context.missing(_jsonMeta);
    }
    if (data.containsKey('saved_at')) {
      context.handle(_savedAtMeta, savedAt.isAcceptableOrUnknown(data['saved_at']!, _savedAtMeta));
    } else if (isInserting) {
      context.missing(_savedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SavedStory map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedStory(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      json: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}json'])!,
      savedAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}saved_at'])!,
    );
  }

  @override
  $SavedStoriesTable createAlias(String alias) {
    return $SavedStoriesTable(attachedDatabase, alias);
  }
}

class SavedStory extends DataClass implements Insertable<SavedStory> {
  final String id;

  /// The whole story as JSON, so Saved works offline and when the feed has moved on.
  final String json;
  final int savedAt;
  const SavedStory({required this.id, required this.json, required this.savedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['json'] = Variable<String>(json);
    map['saved_at'] = Variable<int>(savedAt);
    return map;
  }

  SavedStoriesCompanion toCompanion(bool nullToAbsent) {
    return SavedStoriesCompanion(id: Value(id), json: Value(json), savedAt: Value(savedAt));
  }

  factory SavedStory.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedStory(
      id: serializer.fromJson<String>(json['id']),
      json: serializer.fromJson<String>(json['json']),
      savedAt: serializer.fromJson<int>(json['savedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'json': serializer.toJson<String>(json),
      'savedAt': serializer.toJson<int>(savedAt),
    };
  }

  SavedStory copyWith({String? id, String? json, int? savedAt}) =>
      SavedStory(id: id ?? this.id, json: json ?? this.json, savedAt: savedAt ?? this.savedAt);
  SavedStory copyWithCompanion(SavedStoriesCompanion data) {
    return SavedStory(
      id: data.id.present ? data.id.value : this.id,
      json: data.json.present ? data.json.value : this.json,
      savedAt: data.savedAt.present ? data.savedAt.value : this.savedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedStory(')
          ..write('id: $id, ')
          ..write('json: $json, ')
          ..write('savedAt: $savedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, json, savedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedStory && other.id == this.id && other.json == this.json && other.savedAt == this.savedAt);
}

class SavedStoriesCompanion extends UpdateCompanion<SavedStory> {
  final Value<String> id;
  final Value<String> json;
  final Value<int> savedAt;
  final Value<int> rowid;
  const SavedStoriesCompanion({
    this.id = const Value.absent(),
    this.json = const Value.absent(),
    this.savedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SavedStoriesCompanion.insert({
    required String id,
    required String json,
    required int savedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       json = Value(json),
       savedAt = Value(savedAt);
  static Insertable<SavedStory> custom({
    Expression<String>? id,
    Expression<String>? json,
    Expression<int>? savedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (json != null) 'json': json,
      if (savedAt != null) 'saved_at': savedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SavedStoriesCompanion copyWith({Value<String>? id, Value<String>? json, Value<int>? savedAt, Value<int>? rowid}) {
    return SavedStoriesCompanion(
      id: id ?? this.id,
      json: json ?? this.json,
      savedAt: savedAt ?? this.savedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (json.present) {
      map['json'] = Variable<String>(json.value);
    }
    if (savedAt.present) {
      map['saved_at'] = Variable<int>(savedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SavedStoriesCompanion(')
          ..write('id: $id, ')
          ..write('json: $json, ')
          ..write('savedAt: $savedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SeenStoriesTable extends SeenStories with TableInfo<$SeenStoriesTable, SeenStory> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SeenStoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actionMeta = const VerificationMeta('action');
  @override
  late final GeneratedColumn<String> action = GeneratedColumn<String>(
    'action',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _seenAtMeta = const VerificationMeta('seenAt');
  @override
  late final GeneratedColumn<int> seenAt = GeneratedColumn<int>(
    'seen_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleKeyMeta = const VerificationMeta('titleKey');
  @override
  late final GeneratedColumn<String> titleKey = GeneratedColumn<String>(
    'title_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, action, seenAt, titleKey];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'seen_stories';
  @override
  VerificationContext validateIntegrity(Insertable<SeenStory> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('action')) {
      context.handle(_actionMeta, action.isAcceptableOrUnknown(data['action']!, _actionMeta));
    } else if (isInserting) {
      context.missing(_actionMeta);
    }
    if (data.containsKey('seen_at')) {
      context.handle(_seenAtMeta, seenAt.isAcceptableOrUnknown(data['seen_at']!, _seenAtMeta));
    } else if (isInserting) {
      context.missing(_seenAtMeta);
    }
    if (data.containsKey('title_key')) {
      context.handle(_titleKeyMeta, titleKey.isAcceptableOrUnknown(data['title_key']!, _titleKeyMeta));
    } else if (isInserting) {
      context.missing(_titleKeyMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SeenStory map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SeenStory(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      action: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}action'])!,
      seenAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}seen_at'])!,
      titleKey: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}title_key'])!,
    );
  }

  @override
  $SeenStoriesTable createAlias(String alias) {
    return $SeenStoriesTable(attachedDatabase, alias);
  }
}

class SeenStory extends DataClass implements Insertable<SeenStory> {
  final String id;
  final String action;
  final int seenAt;

  /// Normalised headline, so the same story under a different link is also skipped.
  final String titleKey;
  const SeenStory({required this.id, required this.action, required this.seenAt, required this.titleKey});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['action'] = Variable<String>(action);
    map['seen_at'] = Variable<int>(seenAt);
    map['title_key'] = Variable<String>(titleKey);
    return map;
  }

  SeenStoriesCompanion toCompanion(bool nullToAbsent) {
    return SeenStoriesCompanion(id: Value(id), action: Value(action), seenAt: Value(seenAt), titleKey: Value(titleKey));
  }

  factory SeenStory.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SeenStory(
      id: serializer.fromJson<String>(json['id']),
      action: serializer.fromJson<String>(json['action']),
      seenAt: serializer.fromJson<int>(json['seenAt']),
      titleKey: serializer.fromJson<String>(json['titleKey']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'action': serializer.toJson<String>(action),
      'seenAt': serializer.toJson<int>(seenAt),
      'titleKey': serializer.toJson<String>(titleKey),
    };
  }

  SeenStory copyWith({String? id, String? action, int? seenAt, String? titleKey}) => SeenStory(
    id: id ?? this.id,
    action: action ?? this.action,
    seenAt: seenAt ?? this.seenAt,
    titleKey: titleKey ?? this.titleKey,
  );
  SeenStory copyWithCompanion(SeenStoriesCompanion data) {
    return SeenStory(
      id: data.id.present ? data.id.value : this.id,
      action: data.action.present ? data.action.value : this.action,
      seenAt: data.seenAt.present ? data.seenAt.value : this.seenAt,
      titleKey: data.titleKey.present ? data.titleKey.value : this.titleKey,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SeenStory(')
          ..write('id: $id, ')
          ..write('action: $action, ')
          ..write('seenAt: $seenAt, ')
          ..write('titleKey: $titleKey')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, action, seenAt, titleKey);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SeenStory &&
          other.id == this.id &&
          other.action == this.action &&
          other.seenAt == this.seenAt &&
          other.titleKey == this.titleKey);
}

class SeenStoriesCompanion extends UpdateCompanion<SeenStory> {
  final Value<String> id;
  final Value<String> action;
  final Value<int> seenAt;
  final Value<String> titleKey;
  final Value<int> rowid;
  const SeenStoriesCompanion({
    this.id = const Value.absent(),
    this.action = const Value.absent(),
    this.seenAt = const Value.absent(),
    this.titleKey = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SeenStoriesCompanion.insert({
    required String id,
    required String action,
    required int seenAt,
    required String titleKey,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       action = Value(action),
       seenAt = Value(seenAt),
       titleKey = Value(titleKey);
  static Insertable<SeenStory> custom({
    Expression<String>? id,
    Expression<String>? action,
    Expression<int>? seenAt,
    Expression<String>? titleKey,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (action != null) 'action': action,
      if (seenAt != null) 'seen_at': seenAt,
      if (titleKey != null) 'title_key': titleKey,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SeenStoriesCompanion copyWith({
    Value<String>? id,
    Value<String>? action,
    Value<int>? seenAt,
    Value<String>? titleKey,
    Value<int>? rowid,
  }) {
    return SeenStoriesCompanion(
      id: id ?? this.id,
      action: action ?? this.action,
      seenAt: seenAt ?? this.seenAt,
      titleKey: titleKey ?? this.titleKey,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (action.present) {
      map['action'] = Variable<String>(action.value);
    }
    if (seenAt.present) {
      map['seen_at'] = Variable<int>(seenAt.value);
    }
    if (titleKey.present) {
      map['title_key'] = Variable<String>(titleKey.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SeenStoriesCompanion(')
          ..write('id: $id, ')
          ..write('action: $action, ')
          ..write('seenAt: $seenAt, ')
          ..write('titleKey: $titleKey, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TasteWeightsTable extends TasteWeights with TableInfo<$TasteWeightsTable, TasteWeight> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TasteWeightsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _featureMeta = const VerificationMeta('feature');
  @override
  late final GeneratedColumn<String> feature = GeneratedColumn<String>(
    'feature',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _weightMeta = const VerificationMeta('weight');
  @override
  late final GeneratedColumn<double> weight = GeneratedColumn<double>(
    'weight',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [feature, weight];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'taste_weights';
  @override
  VerificationContext validateIntegrity(Insertable<TasteWeight> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('feature')) {
      context.handle(_featureMeta, feature.isAcceptableOrUnknown(data['feature']!, _featureMeta));
    } else if (isInserting) {
      context.missing(_featureMeta);
    }
    if (data.containsKey('weight')) {
      context.handle(_weightMeta, weight.isAcceptableOrUnknown(data['weight']!, _weightMeta));
    } else if (isInserting) {
      context.missing(_weightMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {feature};
  @override
  TasteWeight map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TasteWeight(
      feature: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}feature'])!,
      weight: attachedDatabase.typeMapping.read(DriftSqlType.double, data['${effectivePrefix}weight'])!,
    );
  }

  @override
  $TasteWeightsTable createAlias(String alias) {
    return $TasteWeightsTable(attachedDatabase, alias);
  }
}

class TasteWeight extends DataClass implements Insertable<TasteWeight> {
  final String feature;
  final double weight;
  const TasteWeight({required this.feature, required this.weight});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['feature'] = Variable<String>(feature);
    map['weight'] = Variable<double>(weight);
    return map;
  }

  TasteWeightsCompanion toCompanion(bool nullToAbsent) {
    return TasteWeightsCompanion(feature: Value(feature), weight: Value(weight));
  }

  factory TasteWeight.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TasteWeight(
      feature: serializer.fromJson<String>(json['feature']),
      weight: serializer.fromJson<double>(json['weight']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'feature': serializer.toJson<String>(feature),
      'weight': serializer.toJson<double>(weight),
    };
  }

  TasteWeight copyWith({String? feature, double? weight}) =>
      TasteWeight(feature: feature ?? this.feature, weight: weight ?? this.weight);
  TasteWeight copyWithCompanion(TasteWeightsCompanion data) {
    return TasteWeight(
      feature: data.feature.present ? data.feature.value : this.feature,
      weight: data.weight.present ? data.weight.value : this.weight,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TasteWeight(')
          ..write('feature: $feature, ')
          ..write('weight: $weight')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(feature, weight);
  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is TasteWeight && other.feature == this.feature && other.weight == this.weight);
}

class TasteWeightsCompanion extends UpdateCompanion<TasteWeight> {
  final Value<String> feature;
  final Value<double> weight;
  final Value<int> rowid;
  const TasteWeightsCompanion({
    this.feature = const Value.absent(),
    this.weight = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TasteWeightsCompanion.insert({required String feature, required double weight, this.rowid = const Value.absent()})
    : feature = Value(feature),
      weight = Value(weight);
  static Insertable<TasteWeight> custom({
    Expression<String>? feature,
    Expression<double>? weight,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (feature != null) 'feature': feature,
      if (weight != null) 'weight': weight,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TasteWeightsCompanion copyWith({Value<String>? feature, Value<double>? weight, Value<int>? rowid}) {
    return TasteWeightsCompanion(
      feature: feature ?? this.feature,
      weight: weight ?? this.weight,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (feature.present) {
      map['feature'] = Variable<String>(feature.value);
    }
    if (weight.present) {
      map['weight'] = Variable<double>(weight.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TasteWeightsCompanion(')
          ..write('feature: $feature, ')
          ..write('weight: $weight, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PrefsTable extends Prefs with TableInfo<$PrefsTable, Pref> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PrefsTable(this.attachedDatabase, [this._alias]);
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
  static const String $name = 'prefs';
  @override
  VerificationContext validateIntegrity(Insertable<Pref> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(_keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(_valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  Pref map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Pref(
      key: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}value'])!,
    );
  }

  @override
  $PrefsTable createAlias(String alias) {
    return $PrefsTable(attachedDatabase, alias);
  }
}

class Pref extends DataClass implements Insertable<Pref> {
  final String key;
  final String value;
  const Pref({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  PrefsCompanion toCompanion(bool nullToAbsent) {
    return PrefsCompanion(key: Value(key), value: Value(value));
  }

  factory Pref.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Pref(key: serializer.fromJson<String>(json['key']), value: serializer.fromJson<String>(json['value']));
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{'key': serializer.toJson<String>(key), 'value': serializer.toJson<String>(value)};
  }

  Pref copyWith({String? key, String? value}) => Pref(key: key ?? this.key, value: value ?? this.value);
  Pref copyWithCompanion(PrefsCompanion data) {
    return Pref(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Pref(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Pref && other.key == this.key && other.value == this.value);
}

class PrefsCompanion extends UpdateCompanion<Pref> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const PrefsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PrefsCompanion.insert({required String key, required String value, this.rowid = const Value.absent()})
    : key = Value(key),
      value = Value(value);
  static Insertable<Pref> custom({Expression<String>? key, Expression<String>? value, Expression<int>? rowid}) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PrefsCompanion copyWith({Value<String>? key, Value<String>? value, Value<int>? rowid}) {
    return PrefsCompanion(key: key ?? this.key, value: value ?? this.value, rowid: rowid ?? this.rowid);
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
    return (StringBuffer('PrefsCompanion(')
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
  late final $SavedStoriesTable savedStories = $SavedStoriesTable(this);
  late final $SeenStoriesTable seenStories = $SeenStoriesTable(this);
  late final $TasteWeightsTable tasteWeights = $TasteWeightsTable(this);
  late final $PrefsTable prefs = $PrefsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [savedStories, seenStories, tasteWeights, prefs];
}

typedef $$SavedStoriesTableCreateCompanionBuilder = SavedStoriesCompanion Function({
  required String id,
  required String json,
  required int savedAt,
  Value<int> rowid,
});
typedef $$SavedStoriesTableUpdateCompanionBuilder = SavedStoriesCompanion Function({
  Value<String> id,
  Value<String> json,
  Value<int> savedAt,
  Value<int> rowid,
});

class $$SavedStoriesTableFilterComposer extends Composer<_$AppDatabase, $SavedStoriesTable> {
  $$SavedStoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get json => $composableBuilder(column: $table.json, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get savedAt =>
      $composableBuilder(column: $table.savedAt, builder: (column) => ColumnFilters(column));
}

class $$SavedStoriesTableOrderingComposer extends Composer<_$AppDatabase, $SavedStoriesTable> {
  $$SavedStoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get json =>
      $composableBuilder(column: $table.json, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get savedAt =>
      $composableBuilder(column: $table.savedAt, builder: (column) => ColumnOrderings(column));
}

class $$SavedStoriesTableAnnotationComposer extends Composer<_$AppDatabase, $SavedStoriesTable> {
  $$SavedStoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get json => $composableBuilder(column: $table.json, builder: (column) => column);

  GeneratedColumn<int> get savedAt => $composableBuilder(column: $table.savedAt, builder: (column) => column);
}

class $$SavedStoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SavedStoriesTable,
          SavedStory,
          $$SavedStoriesTableFilterComposer,
          $$SavedStoriesTableOrderingComposer,
          $$SavedStoriesTableAnnotationComposer,
          $$SavedStoriesTableCreateCompanionBuilder,
          $$SavedStoriesTableUpdateCompanionBuilder,
          (SavedStory, BaseReferences<_$AppDatabase, $SavedStoriesTable, SavedStory>),
          SavedStory,
          PrefetchHooks Function()
        > {
  $$SavedStoriesTableTableManager(_$AppDatabase db, $SavedStoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SavedStoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SavedStoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SavedStoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> json = const Value.absent(),
            Value<int> savedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SavedStoriesCompanion(id: id, json: json, savedAt: savedAt, rowid: rowid),
          createCompanionCallback: ({
            required String id,
            required String json,
            required int savedAt,
            Value<int> rowid = const Value.absent(),
          }) => SavedStoriesCompanion.insert(id: id, json: json, savedAt: savedAt, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SavedStoriesTable, SavedStory>(table),
                  BaseReferences<_$AppDatabase, $SavedStoriesTable, SavedStory>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SavedStoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SavedStoriesTable,
      SavedStory,
      $$SavedStoriesTableFilterComposer,
      $$SavedStoriesTableOrderingComposer,
      $$SavedStoriesTableAnnotationComposer,
      $$SavedStoriesTableCreateCompanionBuilder,
      $$SavedStoriesTableUpdateCompanionBuilder,
      (SavedStory, BaseReferences<_$AppDatabase, $SavedStoriesTable, SavedStory>),
      SavedStory,
      PrefetchHooks Function()
    >;
typedef $$SeenStoriesTableCreateCompanionBuilder = SeenStoriesCompanion Function({
  required String id,
  required String action,
  required int seenAt,
  required String titleKey,
  Value<int> rowid,
});
typedef $$SeenStoriesTableUpdateCompanionBuilder = SeenStoriesCompanion Function({
  Value<String> id,
  Value<String> action,
  Value<int> seenAt,
  Value<String> titleKey,
  Value<int> rowid,
});

class $$SeenStoriesTableFilterComposer extends Composer<_$AppDatabase, $SeenStoriesTable> {
  $$SeenStoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get seenAt =>
      $composableBuilder(column: $table.seenAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get titleKey =>
      $composableBuilder(column: $table.titleKey, builder: (column) => ColumnFilters(column));
}

class $$SeenStoriesTableOrderingComposer extends Composer<_$AppDatabase, $SeenStoriesTable> {
  $$SeenStoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get seenAt =>
      $composableBuilder(column: $table.seenAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get titleKey =>
      $composableBuilder(column: $table.titleKey, builder: (column) => ColumnOrderings(column));
}

class $$SeenStoriesTableAnnotationComposer extends Composer<_$AppDatabase, $SeenStoriesTable> {
  $$SeenStoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get action => $composableBuilder(column: $table.action, builder: (column) => column);

  GeneratedColumn<int> get seenAt => $composableBuilder(column: $table.seenAt, builder: (column) => column);

  GeneratedColumn<String> get titleKey => $composableBuilder(column: $table.titleKey, builder: (column) => column);
}

class $$SeenStoriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SeenStoriesTable,
          SeenStory,
          $$SeenStoriesTableFilterComposer,
          $$SeenStoriesTableOrderingComposer,
          $$SeenStoriesTableAnnotationComposer,
          $$SeenStoriesTableCreateCompanionBuilder,
          $$SeenStoriesTableUpdateCompanionBuilder,
          (SeenStory, BaseReferences<_$AppDatabase, $SeenStoriesTable, SeenStory>),
          SeenStory,
          PrefetchHooks Function()
        > {
  $$SeenStoriesTableTableManager(_$AppDatabase db, $SeenStoriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SeenStoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SeenStoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SeenStoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> action = const Value.absent(),
            Value<int> seenAt = const Value.absent(),
            Value<String> titleKey = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SeenStoriesCompanion(id: id, action: action, seenAt: seenAt, titleKey: titleKey, rowid: rowid),
          createCompanionCallback: ({
            required String id,
            required String action,
            required int seenAt,
            required String titleKey,
            Value<int> rowid = const Value.absent(),
          }) => SeenStoriesCompanion.insert(id: id, action: action, seenAt: seenAt, titleKey: titleKey, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SeenStoriesTable, SeenStory>(table),
                  BaseReferences<_$AppDatabase, $SeenStoriesTable, SeenStory>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SeenStoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SeenStoriesTable,
      SeenStory,
      $$SeenStoriesTableFilterComposer,
      $$SeenStoriesTableOrderingComposer,
      $$SeenStoriesTableAnnotationComposer,
      $$SeenStoriesTableCreateCompanionBuilder,
      $$SeenStoriesTableUpdateCompanionBuilder,
      (SeenStory, BaseReferences<_$AppDatabase, $SeenStoriesTable, SeenStory>),
      SeenStory,
      PrefetchHooks Function()
    >;
typedef $$TasteWeightsTableCreateCompanionBuilder = TasteWeightsCompanion Function({
  required String feature,
  required double weight,
  Value<int> rowid,
});
typedef $$TasteWeightsTableUpdateCompanionBuilder = TasteWeightsCompanion Function({
  Value<String> feature,
  Value<double> weight,
  Value<int> rowid,
});

class $$TasteWeightsTableFilterComposer extends Composer<_$AppDatabase, $TasteWeightsTable> {
  $$TasteWeightsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get feature =>
      $composableBuilder(column: $table.feature, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get weight =>
      $composableBuilder(column: $table.weight, builder: (column) => ColumnFilters(column));
}

class $$TasteWeightsTableOrderingComposer extends Composer<_$AppDatabase, $TasteWeightsTable> {
  $$TasteWeightsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get feature =>
      $composableBuilder(column: $table.feature, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get weight =>
      $composableBuilder(column: $table.weight, builder: (column) => ColumnOrderings(column));
}

class $$TasteWeightsTableAnnotationComposer extends Composer<_$AppDatabase, $TasteWeightsTable> {
  $$TasteWeightsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get feature => $composableBuilder(column: $table.feature, builder: (column) => column);

  GeneratedColumn<double> get weight => $composableBuilder(column: $table.weight, builder: (column) => column);
}

class $$TasteWeightsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TasteWeightsTable,
          TasteWeight,
          $$TasteWeightsTableFilterComposer,
          $$TasteWeightsTableOrderingComposer,
          $$TasteWeightsTableAnnotationComposer,
          $$TasteWeightsTableCreateCompanionBuilder,
          $$TasteWeightsTableUpdateCompanionBuilder,
          (TasteWeight, BaseReferences<_$AppDatabase, $TasteWeightsTable, TasteWeight>),
          TasteWeight,
          PrefetchHooks Function()
        > {
  $$TasteWeightsTableTableManager(_$AppDatabase db, $TasteWeightsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$TasteWeightsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$TasteWeightsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$TasteWeightsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> feature = const Value.absent(),
            Value<double> weight = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => TasteWeightsCompanion(feature: feature, weight: weight, rowid: rowid),
          createCompanionCallback: ({
            required String feature,
            required double weight,
            Value<int> rowid = const Value.absent(),
          }) => TasteWeightsCompanion.insert(feature: feature, weight: weight, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TasteWeightsTable, TasteWeight>(table),
                  BaseReferences<_$AppDatabase, $TasteWeightsTable, TasteWeight>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TasteWeightsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TasteWeightsTable,
      TasteWeight,
      $$TasteWeightsTableFilterComposer,
      $$TasteWeightsTableOrderingComposer,
      $$TasteWeightsTableAnnotationComposer,
      $$TasteWeightsTableCreateCompanionBuilder,
      $$TasteWeightsTableUpdateCompanionBuilder,
      (TasteWeight, BaseReferences<_$AppDatabase, $TasteWeightsTable, TasteWeight>),
      TasteWeight,
      PrefetchHooks Function()
    >;
typedef $$PrefsTableCreateCompanionBuilder = PrefsCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$PrefsTableUpdateCompanionBuilder = PrefsCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$PrefsTableFilterComposer extends Composer<_$AppDatabase, $PrefsTable> {
  $$PrefsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnFilters(column));
}

class $$PrefsTableOrderingComposer extends Composer<_$AppDatabase, $PrefsTable> {
  $$PrefsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnOrderings(column));
}

class $$PrefsTableAnnotationComposer extends Composer<_$AppDatabase, $PrefsTable> {
  $$PrefsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key => $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value => $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$PrefsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PrefsTable,
          Pref,
          $$PrefsTableFilterComposer,
          $$PrefsTableOrderingComposer,
          $$PrefsTableAnnotationComposer,
          $$PrefsTableCreateCompanionBuilder,
          $$PrefsTableUpdateCompanionBuilder,
          (Pref, BaseReferences<_$AppDatabase, $PrefsTable, Pref>),
          Pref,
          PrefetchHooks Function()
        > {
  $$PrefsTableTableManager(_$AppDatabase db, $PrefsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PrefsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$PrefsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$PrefsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => PrefsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => PrefsCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PrefsTable, Pref>(table),
                  BaseReferences<_$AppDatabase, $PrefsTable, Pref>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PrefsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PrefsTable,
      Pref,
      $$PrefsTableFilterComposer,
      $$PrefsTableOrderingComposer,
      $$PrefsTableAnnotationComposer,
      $$PrefsTableCreateCompanionBuilder,
      $$PrefsTableUpdateCompanionBuilder,
      (Pref, BaseReferences<_$AppDatabase, $PrefsTable, Pref>),
      Pref,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$SavedStoriesTableTableManager get savedStories => $$SavedStoriesTableTableManager(_db, _db.savedStories);
  $$SeenStoriesTableTableManager get seenStories => $$SeenStoriesTableTableManager(_db, _db.seenStories);
  $$TasteWeightsTableTableManager get tasteWeights => $$TasteWeightsTableTableManager(_db, _db.tasteWeights);
  $$PrefsTableTableManager get prefs => $$PrefsTableTableManager(_db, _db.prefs);
}
