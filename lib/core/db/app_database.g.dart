// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $CachedOutletsTable extends CachedOutlets
    with TableInfo<$CachedOutletsTable, CachedOutlet> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedOutletsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerServerMeta = const VerificationMeta(
    'ownerServer',
  );
  @override
  late final GeneratedColumn<String> ownerServer = GeneratedColumn<String>(
    'owner_server',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _ownerUserMeta = const VerificationMeta(
    'ownerUser',
  );
  @override
  late final GeneratedColumn<String> ownerUser = GeneratedColumn<String>(
    'owner_user',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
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
  static const VerificationMeta _customerNameMeta = const VerificationMeta(
    'customerName',
  );
  @override
  late final GeneratedColumn<String> customerName = GeneratedColumn<String>(
    'customer_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _territoryMeta = const VerificationMeta(
    'territory',
  );
  @override
  late final GeneratedColumn<String> territory = GeneratedColumn<String>(
    'territory',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mobileNoMeta = const VerificationMeta(
    'mobileNo',
  );
  @override
  late final GeneratedColumn<String> mobileNo = GeneratedColumn<String>(
    'mobile_no',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _latitudeMeta = const VerificationMeta(
    'latitude',
  );
  @override
  late final GeneratedColumn<double> latitude = GeneratedColumn<double>(
    'latitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _longitudeMeta = const VerificationMeta(
    'longitude',
  );
  @override
  late final GeneratedColumn<double> longitude = GeneratedColumn<double>(
    'longitude',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _visitFrequencyMeta = const VerificationMeta(
    'visitFrequency',
  );
  @override
  late final GeneratedColumn<String> visitFrequency = GeneratedColumn<String>(
    'visit_frequency',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _salesPersonMeta = const VerificationMeta(
    'salesPerson',
  );
  @override
  late final GeneratedColumn<String> salesPerson = GeneratedColumn<String>(
    'sales_person',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _imageMeta = const VerificationMeta('image');
  @override
  late final GeneratedColumn<String> image = GeneratedColumn<String>(
    'image',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _defaultPriceListMeta = const VerificationMeta(
    'defaultPriceList',
  );
  @override
  late final GeneratedColumn<String> defaultPriceList = GeneratedColumn<String>(
    'default_price_list',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _paymentTermsMeta = const VerificationMeta(
    'paymentTerms',
  );
  @override
  late final GeneratedColumn<String> paymentTerms = GeneratedColumn<String>(
    'payment_terms',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncCycleIdMeta = const VerificationMeta(
    'syncCycleId',
  );
  @override
  late final GeneratedColumn<String> syncCycleId = GeneratedColumn<String>(
    'sync_cycle_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerServer,
    ownerUser,
    name,
    customerName,
    territory,
    mobileNo,
    latitude,
    longitude,
    visitFrequency,
    salesPerson,
    image,
    defaultPriceList,
    paymentTerms,
    syncCycleId,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_outlets';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedOutlet> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_server')) {
      context.handle(
        _ownerServerMeta,
        ownerServer.isAcceptableOrUnknown(
          data['owner_server']!,
          _ownerServerMeta,
        ),
      );
    }
    if (data.containsKey('owner_user')) {
      context.handle(
        _ownerUserMeta,
        ownerUser.isAcceptableOrUnknown(data['owner_user']!, _ownerUserMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('customer_name')) {
      context.handle(
        _customerNameMeta,
        customerName.isAcceptableOrUnknown(
          data['customer_name']!,
          _customerNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_customerNameMeta);
    }
    if (data.containsKey('territory')) {
      context.handle(
        _territoryMeta,
        territory.isAcceptableOrUnknown(data['territory']!, _territoryMeta),
      );
    }
    if (data.containsKey('mobile_no')) {
      context.handle(
        _mobileNoMeta,
        mobileNo.isAcceptableOrUnknown(data['mobile_no']!, _mobileNoMeta),
      );
    }
    if (data.containsKey('latitude')) {
      context.handle(
        _latitudeMeta,
        latitude.isAcceptableOrUnknown(data['latitude']!, _latitudeMeta),
      );
    }
    if (data.containsKey('longitude')) {
      context.handle(
        _longitudeMeta,
        longitude.isAcceptableOrUnknown(data['longitude']!, _longitudeMeta),
      );
    }
    if (data.containsKey('visit_frequency')) {
      context.handle(
        _visitFrequencyMeta,
        visitFrequency.isAcceptableOrUnknown(
          data['visit_frequency']!,
          _visitFrequencyMeta,
        ),
      );
    }
    if (data.containsKey('sales_person')) {
      context.handle(
        _salesPersonMeta,
        salesPerson.isAcceptableOrUnknown(
          data['sales_person']!,
          _salesPersonMeta,
        ),
      );
    }
    if (data.containsKey('image')) {
      context.handle(
        _imageMeta,
        image.isAcceptableOrUnknown(data['image']!, _imageMeta),
      );
    }
    if (data.containsKey('default_price_list')) {
      context.handle(
        _defaultPriceListMeta,
        defaultPriceList.isAcceptableOrUnknown(
          data['default_price_list']!,
          _defaultPriceListMeta,
        ),
      );
    }
    if (data.containsKey('payment_terms')) {
      context.handle(
        _paymentTermsMeta,
        paymentTerms.isAcceptableOrUnknown(
          data['payment_terms']!,
          _paymentTermsMeta,
        ),
      );
    }
    if (data.containsKey('sync_cycle_id')) {
      context.handle(
        _syncCycleIdMeta,
        syncCycleId.isAcceptableOrUnknown(
          data['sync_cycle_id']!,
          _syncCycleIdMeta,
        ),
      );
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_syncedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerServer, ownerUser, name};
  @override
  CachedOutlet map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedOutlet(
      ownerServer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_server'],
      )!,
      ownerUser: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_user'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      customerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_name'],
      )!,
      territory: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}territory'],
      ),
      mobileNo: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mobile_no'],
      ),
      latitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}latitude'],
      ),
      longitude: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}longitude'],
      ),
      visitFrequency: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}visit_frequency'],
      ),
      salesPerson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sales_person'],
      ),
      image: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image'],
      ),
      defaultPriceList: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}default_price_list'],
      ),
      paymentTerms: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payment_terms'],
      ),
      syncCycleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_cycle_id'],
      ),
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      )!,
    );
  }

  @override
  $CachedOutletsTable createAlias(String alias) {
    return $CachedOutletsTable(attachedDatabase, alias);
  }
}

class CachedOutlet extends DataClass implements Insertable<CachedOutlet> {
  final String ownerServer;
  final String ownerUser;
  final String name;
  final String customerName;
  final String? territory;
  final String? mobileNo;
  final double? latitude;
  final double? longitude;
  final String? visitFrequency;
  final String? salesPerson;
  final String? image;
  final String? defaultPriceList;
  final String? paymentTerms;
  final String? syncCycleId;
  final DateTime syncedAt;
  const CachedOutlet({
    required this.ownerServer,
    required this.ownerUser,
    required this.name,
    required this.customerName,
    this.territory,
    this.mobileNo,
    this.latitude,
    this.longitude,
    this.visitFrequency,
    this.salesPerson,
    this.image,
    this.defaultPriceList,
    this.paymentTerms,
    this.syncCycleId,
    required this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_server'] = Variable<String>(ownerServer);
    map['owner_user'] = Variable<String>(ownerUser);
    map['name'] = Variable<String>(name);
    map['customer_name'] = Variable<String>(customerName);
    if (!nullToAbsent || territory != null) {
      map['territory'] = Variable<String>(territory);
    }
    if (!nullToAbsent || mobileNo != null) {
      map['mobile_no'] = Variable<String>(mobileNo);
    }
    if (!nullToAbsent || latitude != null) {
      map['latitude'] = Variable<double>(latitude);
    }
    if (!nullToAbsent || longitude != null) {
      map['longitude'] = Variable<double>(longitude);
    }
    if (!nullToAbsent || visitFrequency != null) {
      map['visit_frequency'] = Variable<String>(visitFrequency);
    }
    if (!nullToAbsent || salesPerson != null) {
      map['sales_person'] = Variable<String>(salesPerson);
    }
    if (!nullToAbsent || image != null) {
      map['image'] = Variable<String>(image);
    }
    if (!nullToAbsent || defaultPriceList != null) {
      map['default_price_list'] = Variable<String>(defaultPriceList);
    }
    if (!nullToAbsent || paymentTerms != null) {
      map['payment_terms'] = Variable<String>(paymentTerms);
    }
    if (!nullToAbsent || syncCycleId != null) {
      map['sync_cycle_id'] = Variable<String>(syncCycleId);
    }
    map['synced_at'] = Variable<DateTime>(syncedAt);
    return map;
  }

  CachedOutletsCompanion toCompanion(bool nullToAbsent) {
    return CachedOutletsCompanion(
      ownerServer: Value(ownerServer),
      ownerUser: Value(ownerUser),
      name: Value(name),
      customerName: Value(customerName),
      territory: territory == null && nullToAbsent
          ? const Value.absent()
          : Value(territory),
      mobileNo: mobileNo == null && nullToAbsent
          ? const Value.absent()
          : Value(mobileNo),
      latitude: latitude == null && nullToAbsent
          ? const Value.absent()
          : Value(latitude),
      longitude: longitude == null && nullToAbsent
          ? const Value.absent()
          : Value(longitude),
      visitFrequency: visitFrequency == null && nullToAbsent
          ? const Value.absent()
          : Value(visitFrequency),
      salesPerson: salesPerson == null && nullToAbsent
          ? const Value.absent()
          : Value(salesPerson),
      image: image == null && nullToAbsent
          ? const Value.absent()
          : Value(image),
      defaultPriceList: defaultPriceList == null && nullToAbsent
          ? const Value.absent()
          : Value(defaultPriceList),
      paymentTerms: paymentTerms == null && nullToAbsent
          ? const Value.absent()
          : Value(paymentTerms),
      syncCycleId: syncCycleId == null && nullToAbsent
          ? const Value.absent()
          : Value(syncCycleId),
      syncedAt: Value(syncedAt),
    );
  }

  factory CachedOutlet.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedOutlet(
      ownerServer: serializer.fromJson<String>(json['ownerServer']),
      ownerUser: serializer.fromJson<String>(json['ownerUser']),
      name: serializer.fromJson<String>(json['name']),
      customerName: serializer.fromJson<String>(json['customerName']),
      territory: serializer.fromJson<String?>(json['territory']),
      mobileNo: serializer.fromJson<String?>(json['mobileNo']),
      latitude: serializer.fromJson<double?>(json['latitude']),
      longitude: serializer.fromJson<double?>(json['longitude']),
      visitFrequency: serializer.fromJson<String?>(json['visitFrequency']),
      salesPerson: serializer.fromJson<String?>(json['salesPerson']),
      image: serializer.fromJson<String?>(json['image']),
      defaultPriceList: serializer.fromJson<String?>(json['defaultPriceList']),
      paymentTerms: serializer.fromJson<String?>(json['paymentTerms']),
      syncCycleId: serializer.fromJson<String?>(json['syncCycleId']),
      syncedAt: serializer.fromJson<DateTime>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerServer': serializer.toJson<String>(ownerServer),
      'ownerUser': serializer.toJson<String>(ownerUser),
      'name': serializer.toJson<String>(name),
      'customerName': serializer.toJson<String>(customerName),
      'territory': serializer.toJson<String?>(territory),
      'mobileNo': serializer.toJson<String?>(mobileNo),
      'latitude': serializer.toJson<double?>(latitude),
      'longitude': serializer.toJson<double?>(longitude),
      'visitFrequency': serializer.toJson<String?>(visitFrequency),
      'salesPerson': serializer.toJson<String?>(salesPerson),
      'image': serializer.toJson<String?>(image),
      'defaultPriceList': serializer.toJson<String?>(defaultPriceList),
      'paymentTerms': serializer.toJson<String?>(paymentTerms),
      'syncCycleId': serializer.toJson<String?>(syncCycleId),
      'syncedAt': serializer.toJson<DateTime>(syncedAt),
    };
  }

  CachedOutlet copyWith({
    String? ownerServer,
    String? ownerUser,
    String? name,
    String? customerName,
    Value<String?> territory = const Value.absent(),
    Value<String?> mobileNo = const Value.absent(),
    Value<double?> latitude = const Value.absent(),
    Value<double?> longitude = const Value.absent(),
    Value<String?> visitFrequency = const Value.absent(),
    Value<String?> salesPerson = const Value.absent(),
    Value<String?> image = const Value.absent(),
    Value<String?> defaultPriceList = const Value.absent(),
    Value<String?> paymentTerms = const Value.absent(),
    Value<String?> syncCycleId = const Value.absent(),
    DateTime? syncedAt,
  }) => CachedOutlet(
    ownerServer: ownerServer ?? this.ownerServer,
    ownerUser: ownerUser ?? this.ownerUser,
    name: name ?? this.name,
    customerName: customerName ?? this.customerName,
    territory: territory.present ? territory.value : this.territory,
    mobileNo: mobileNo.present ? mobileNo.value : this.mobileNo,
    latitude: latitude.present ? latitude.value : this.latitude,
    longitude: longitude.present ? longitude.value : this.longitude,
    visitFrequency: visitFrequency.present
        ? visitFrequency.value
        : this.visitFrequency,
    salesPerson: salesPerson.present ? salesPerson.value : this.salesPerson,
    image: image.present ? image.value : this.image,
    defaultPriceList: defaultPriceList.present
        ? defaultPriceList.value
        : this.defaultPriceList,
    paymentTerms: paymentTerms.present ? paymentTerms.value : this.paymentTerms,
    syncCycleId: syncCycleId.present ? syncCycleId.value : this.syncCycleId,
    syncedAt: syncedAt ?? this.syncedAt,
  );
  CachedOutlet copyWithCompanion(CachedOutletsCompanion data) {
    return CachedOutlet(
      ownerServer: data.ownerServer.present
          ? data.ownerServer.value
          : this.ownerServer,
      ownerUser: data.ownerUser.present ? data.ownerUser.value : this.ownerUser,
      name: data.name.present ? data.name.value : this.name,
      customerName: data.customerName.present
          ? data.customerName.value
          : this.customerName,
      territory: data.territory.present ? data.territory.value : this.territory,
      mobileNo: data.mobileNo.present ? data.mobileNo.value : this.mobileNo,
      latitude: data.latitude.present ? data.latitude.value : this.latitude,
      longitude: data.longitude.present ? data.longitude.value : this.longitude,
      visitFrequency: data.visitFrequency.present
          ? data.visitFrequency.value
          : this.visitFrequency,
      salesPerson: data.salesPerson.present
          ? data.salesPerson.value
          : this.salesPerson,
      image: data.image.present ? data.image.value : this.image,
      defaultPriceList: data.defaultPriceList.present
          ? data.defaultPriceList.value
          : this.defaultPriceList,
      paymentTerms: data.paymentTerms.present
          ? data.paymentTerms.value
          : this.paymentTerms,
      syncCycleId: data.syncCycleId.present
          ? data.syncCycleId.value
          : this.syncCycleId,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedOutlet(')
          ..write('ownerServer: $ownerServer, ')
          ..write('ownerUser: $ownerUser, ')
          ..write('name: $name, ')
          ..write('customerName: $customerName, ')
          ..write('territory: $territory, ')
          ..write('mobileNo: $mobileNo, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('visitFrequency: $visitFrequency, ')
          ..write('salesPerson: $salesPerson, ')
          ..write('image: $image, ')
          ..write('defaultPriceList: $defaultPriceList, ')
          ..write('paymentTerms: $paymentTerms, ')
          ..write('syncCycleId: $syncCycleId, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerServer,
    ownerUser,
    name,
    customerName,
    territory,
    mobileNo,
    latitude,
    longitude,
    visitFrequency,
    salesPerson,
    image,
    defaultPriceList,
    paymentTerms,
    syncCycleId,
    syncedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedOutlet &&
          other.ownerServer == this.ownerServer &&
          other.ownerUser == this.ownerUser &&
          other.name == this.name &&
          other.customerName == this.customerName &&
          other.territory == this.territory &&
          other.mobileNo == this.mobileNo &&
          other.latitude == this.latitude &&
          other.longitude == this.longitude &&
          other.visitFrequency == this.visitFrequency &&
          other.salesPerson == this.salesPerson &&
          other.image == this.image &&
          other.defaultPriceList == this.defaultPriceList &&
          other.paymentTerms == this.paymentTerms &&
          other.syncCycleId == this.syncCycleId &&
          other.syncedAt == this.syncedAt);
}

class CachedOutletsCompanion extends UpdateCompanion<CachedOutlet> {
  final Value<String> ownerServer;
  final Value<String> ownerUser;
  final Value<String> name;
  final Value<String> customerName;
  final Value<String?> territory;
  final Value<String?> mobileNo;
  final Value<double?> latitude;
  final Value<double?> longitude;
  final Value<String?> visitFrequency;
  final Value<String?> salesPerson;
  final Value<String?> image;
  final Value<String?> defaultPriceList;
  final Value<String?> paymentTerms;
  final Value<String?> syncCycleId;
  final Value<DateTime> syncedAt;
  final Value<int> rowid;
  const CachedOutletsCompanion({
    this.ownerServer = const Value.absent(),
    this.ownerUser = const Value.absent(),
    this.name = const Value.absent(),
    this.customerName = const Value.absent(),
    this.territory = const Value.absent(),
    this.mobileNo = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.visitFrequency = const Value.absent(),
    this.salesPerson = const Value.absent(),
    this.image = const Value.absent(),
    this.defaultPriceList = const Value.absent(),
    this.paymentTerms = const Value.absent(),
    this.syncCycleId = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedOutletsCompanion.insert({
    this.ownerServer = const Value.absent(),
    this.ownerUser = const Value.absent(),
    required String name,
    required String customerName,
    this.territory = const Value.absent(),
    this.mobileNo = const Value.absent(),
    this.latitude = const Value.absent(),
    this.longitude = const Value.absent(),
    this.visitFrequency = const Value.absent(),
    this.salesPerson = const Value.absent(),
    this.image = const Value.absent(),
    this.defaultPriceList = const Value.absent(),
    this.paymentTerms = const Value.absent(),
    this.syncCycleId = const Value.absent(),
    required DateTime syncedAt,
    this.rowid = const Value.absent(),
  }) : name = Value(name),
       customerName = Value(customerName),
       syncedAt = Value(syncedAt);
  static Insertable<CachedOutlet> custom({
    Expression<String>? ownerServer,
    Expression<String>? ownerUser,
    Expression<String>? name,
    Expression<String>? customerName,
    Expression<String>? territory,
    Expression<String>? mobileNo,
    Expression<double>? latitude,
    Expression<double>? longitude,
    Expression<String>? visitFrequency,
    Expression<String>? salesPerson,
    Expression<String>? image,
    Expression<String>? defaultPriceList,
    Expression<String>? paymentTerms,
    Expression<String>? syncCycleId,
    Expression<DateTime>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerServer != null) 'owner_server': ownerServer,
      if (ownerUser != null) 'owner_user': ownerUser,
      if (name != null) 'name': name,
      if (customerName != null) 'customer_name': customerName,
      if (territory != null) 'territory': territory,
      if (mobileNo != null) 'mobile_no': mobileNo,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (visitFrequency != null) 'visit_frequency': visitFrequency,
      if (salesPerson != null) 'sales_person': salesPerson,
      if (image != null) 'image': image,
      if (defaultPriceList != null) 'default_price_list': defaultPriceList,
      if (paymentTerms != null) 'payment_terms': paymentTerms,
      if (syncCycleId != null) 'sync_cycle_id': syncCycleId,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedOutletsCompanion copyWith({
    Value<String>? ownerServer,
    Value<String>? ownerUser,
    Value<String>? name,
    Value<String>? customerName,
    Value<String?>? territory,
    Value<String?>? mobileNo,
    Value<double?>? latitude,
    Value<double?>? longitude,
    Value<String?>? visitFrequency,
    Value<String?>? salesPerson,
    Value<String?>? image,
    Value<String?>? defaultPriceList,
    Value<String?>? paymentTerms,
    Value<String?>? syncCycleId,
    Value<DateTime>? syncedAt,
    Value<int>? rowid,
  }) {
    return CachedOutletsCompanion(
      ownerServer: ownerServer ?? this.ownerServer,
      ownerUser: ownerUser ?? this.ownerUser,
      name: name ?? this.name,
      customerName: customerName ?? this.customerName,
      territory: territory ?? this.territory,
      mobileNo: mobileNo ?? this.mobileNo,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      visitFrequency: visitFrequency ?? this.visitFrequency,
      salesPerson: salesPerson ?? this.salesPerson,
      image: image ?? this.image,
      defaultPriceList: defaultPriceList ?? this.defaultPriceList,
      paymentTerms: paymentTerms ?? this.paymentTerms,
      syncCycleId: syncCycleId ?? this.syncCycleId,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerServer.present) {
      map['owner_server'] = Variable<String>(ownerServer.value);
    }
    if (ownerUser.present) {
      map['owner_user'] = Variable<String>(ownerUser.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (customerName.present) {
      map['customer_name'] = Variable<String>(customerName.value);
    }
    if (territory.present) {
      map['territory'] = Variable<String>(territory.value);
    }
    if (mobileNo.present) {
      map['mobile_no'] = Variable<String>(mobileNo.value);
    }
    if (latitude.present) {
      map['latitude'] = Variable<double>(latitude.value);
    }
    if (longitude.present) {
      map['longitude'] = Variable<double>(longitude.value);
    }
    if (visitFrequency.present) {
      map['visit_frequency'] = Variable<String>(visitFrequency.value);
    }
    if (salesPerson.present) {
      map['sales_person'] = Variable<String>(salesPerson.value);
    }
    if (image.present) {
      map['image'] = Variable<String>(image.value);
    }
    if (defaultPriceList.present) {
      map['default_price_list'] = Variable<String>(defaultPriceList.value);
    }
    if (paymentTerms.present) {
      map['payment_terms'] = Variable<String>(paymentTerms.value);
    }
    if (syncCycleId.present) {
      map['sync_cycle_id'] = Variable<String>(syncCycleId.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedOutletsCompanion(')
          ..write('ownerServer: $ownerServer, ')
          ..write('ownerUser: $ownerUser, ')
          ..write('name: $name, ')
          ..write('customerName: $customerName, ')
          ..write('territory: $territory, ')
          ..write('mobileNo: $mobileNo, ')
          ..write('latitude: $latitude, ')
          ..write('longitude: $longitude, ')
          ..write('visitFrequency: $visitFrequency, ')
          ..write('salesPerson: $salesPerson, ')
          ..write('image: $image, ')
          ..write('defaultPriceList: $defaultPriceList, ')
          ..write('paymentTerms: $paymentTerms, ')
          ..write('syncCycleId: $syncCycleId, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedVisitsTable extends CachedVisits
    with TableInfo<$CachedVisitsTable, CachedVisit> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedVisitsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerServerMeta = const VerificationMeta(
    'ownerServer',
  );
  @override
  late final GeneratedColumn<String> ownerServer = GeneratedColumn<String>(
    'owner_server',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _ownerUserMeta = const VerificationMeta(
    'ownerUser',
  );
  @override
  late final GeneratedColumn<String> ownerUser = GeneratedColumn<String>(
    'owner_user',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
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
  static const VerificationMeta _uuidMeta = const VerificationMeta('uuid');
  @override
  late final GeneratedColumn<String> uuid = GeneratedColumn<String>(
    'uuid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _customerMeta = const VerificationMeta(
    'customer',
  );
  @override
  late final GeneratedColumn<String> customer = GeneratedColumn<String>(
    'customer',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _customerNameMeta = const VerificationMeta(
    'customerName',
  );
  @override
  late final GeneratedColumn<String> customerName = GeneratedColumn<String>(
    'customer_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _checkinTimeMeta = const VerificationMeta(
    'checkinTime',
  );
  @override
  late final GeneratedColumn<DateTime> checkinTime = GeneratedColumn<DateTime>(
    'checkin_time',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerServer,
    ownerUser,
    name,
    uuid,
    customer,
    customerName,
    status,
    checkinTime,
    payloadJson,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_visits';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedVisit> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_server')) {
      context.handle(
        _ownerServerMeta,
        ownerServer.isAcceptableOrUnknown(
          data['owner_server']!,
          _ownerServerMeta,
        ),
      );
    }
    if (data.containsKey('owner_user')) {
      context.handle(
        _ownerUserMeta,
        ownerUser.isAcceptableOrUnknown(data['owner_user']!, _ownerUserMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('uuid')) {
      context.handle(
        _uuidMeta,
        uuid.isAcceptableOrUnknown(data['uuid']!, _uuidMeta),
      );
    }
    if (data.containsKey('customer')) {
      context.handle(
        _customerMeta,
        customer.isAcceptableOrUnknown(data['customer']!, _customerMeta),
      );
    }
    if (data.containsKey('customer_name')) {
      context.handle(
        _customerNameMeta,
        customerName.isAcceptableOrUnknown(
          data['customer_name']!,
          _customerNameMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('checkin_time')) {
      context.handle(
        _checkinTimeMeta,
        checkinTime.isAcceptableOrUnknown(
          data['checkin_time']!,
          _checkinTimeMeta,
        ),
      );
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_syncedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerServer, ownerUser, name};
  @override
  CachedVisit map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedVisit(
      ownerServer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_server'],
      )!,
      ownerUser: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_user'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      uuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uuid'],
      ),
      customer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer'],
      ),
      customerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_name'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      ),
      checkinTime: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}checkin_time'],
      ),
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      )!,
    );
  }

  @override
  $CachedVisitsTable createAlias(String alias) {
    return $CachedVisitsTable(attachedDatabase, alias);
  }
}

class CachedVisit extends DataClass implements Insertable<CachedVisit> {
  final String ownerServer;
  final String ownerUser;
  final String name;
  final String? uuid;
  final String? customer;
  final String? customerName;
  final String? status;
  final DateTime? checkinTime;
  final String payloadJson;
  final DateTime syncedAt;
  const CachedVisit({
    required this.ownerServer,
    required this.ownerUser,
    required this.name,
    this.uuid,
    this.customer,
    this.customerName,
    this.status,
    this.checkinTime,
    required this.payloadJson,
    required this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_server'] = Variable<String>(ownerServer);
    map['owner_user'] = Variable<String>(ownerUser);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || uuid != null) {
      map['uuid'] = Variable<String>(uuid);
    }
    if (!nullToAbsent || customer != null) {
      map['customer'] = Variable<String>(customer);
    }
    if (!nullToAbsent || customerName != null) {
      map['customer_name'] = Variable<String>(customerName);
    }
    if (!nullToAbsent || status != null) {
      map['status'] = Variable<String>(status);
    }
    if (!nullToAbsent || checkinTime != null) {
      map['checkin_time'] = Variable<DateTime>(checkinTime);
    }
    map['payload_json'] = Variable<String>(payloadJson);
    map['synced_at'] = Variable<DateTime>(syncedAt);
    return map;
  }

  CachedVisitsCompanion toCompanion(bool nullToAbsent) {
    return CachedVisitsCompanion(
      ownerServer: Value(ownerServer),
      ownerUser: Value(ownerUser),
      name: Value(name),
      uuid: uuid == null && nullToAbsent ? const Value.absent() : Value(uuid),
      customer: customer == null && nullToAbsent
          ? const Value.absent()
          : Value(customer),
      customerName: customerName == null && nullToAbsent
          ? const Value.absent()
          : Value(customerName),
      status: status == null && nullToAbsent
          ? const Value.absent()
          : Value(status),
      checkinTime: checkinTime == null && nullToAbsent
          ? const Value.absent()
          : Value(checkinTime),
      payloadJson: Value(payloadJson),
      syncedAt: Value(syncedAt),
    );
  }

  factory CachedVisit.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedVisit(
      ownerServer: serializer.fromJson<String>(json['ownerServer']),
      ownerUser: serializer.fromJson<String>(json['ownerUser']),
      name: serializer.fromJson<String>(json['name']),
      uuid: serializer.fromJson<String?>(json['uuid']),
      customer: serializer.fromJson<String?>(json['customer']),
      customerName: serializer.fromJson<String?>(json['customerName']),
      status: serializer.fromJson<String?>(json['status']),
      checkinTime: serializer.fromJson<DateTime?>(json['checkinTime']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      syncedAt: serializer.fromJson<DateTime>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerServer': serializer.toJson<String>(ownerServer),
      'ownerUser': serializer.toJson<String>(ownerUser),
      'name': serializer.toJson<String>(name),
      'uuid': serializer.toJson<String?>(uuid),
      'customer': serializer.toJson<String?>(customer),
      'customerName': serializer.toJson<String?>(customerName),
      'status': serializer.toJson<String?>(status),
      'checkinTime': serializer.toJson<DateTime?>(checkinTime),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'syncedAt': serializer.toJson<DateTime>(syncedAt),
    };
  }

  CachedVisit copyWith({
    String? ownerServer,
    String? ownerUser,
    String? name,
    Value<String?> uuid = const Value.absent(),
    Value<String?> customer = const Value.absent(),
    Value<String?> customerName = const Value.absent(),
    Value<String?> status = const Value.absent(),
    Value<DateTime?> checkinTime = const Value.absent(),
    String? payloadJson,
    DateTime? syncedAt,
  }) => CachedVisit(
    ownerServer: ownerServer ?? this.ownerServer,
    ownerUser: ownerUser ?? this.ownerUser,
    name: name ?? this.name,
    uuid: uuid.present ? uuid.value : this.uuid,
    customer: customer.present ? customer.value : this.customer,
    customerName: customerName.present ? customerName.value : this.customerName,
    status: status.present ? status.value : this.status,
    checkinTime: checkinTime.present ? checkinTime.value : this.checkinTime,
    payloadJson: payloadJson ?? this.payloadJson,
    syncedAt: syncedAt ?? this.syncedAt,
  );
  CachedVisit copyWithCompanion(CachedVisitsCompanion data) {
    return CachedVisit(
      ownerServer: data.ownerServer.present
          ? data.ownerServer.value
          : this.ownerServer,
      ownerUser: data.ownerUser.present ? data.ownerUser.value : this.ownerUser,
      name: data.name.present ? data.name.value : this.name,
      uuid: data.uuid.present ? data.uuid.value : this.uuid,
      customer: data.customer.present ? data.customer.value : this.customer,
      customerName: data.customerName.present
          ? data.customerName.value
          : this.customerName,
      status: data.status.present ? data.status.value : this.status,
      checkinTime: data.checkinTime.present
          ? data.checkinTime.value
          : this.checkinTime,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedVisit(')
          ..write('ownerServer: $ownerServer, ')
          ..write('ownerUser: $ownerUser, ')
          ..write('name: $name, ')
          ..write('uuid: $uuid, ')
          ..write('customer: $customer, ')
          ..write('customerName: $customerName, ')
          ..write('status: $status, ')
          ..write('checkinTime: $checkinTime, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerServer,
    ownerUser,
    name,
    uuid,
    customer,
    customerName,
    status,
    checkinTime,
    payloadJson,
    syncedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedVisit &&
          other.ownerServer == this.ownerServer &&
          other.ownerUser == this.ownerUser &&
          other.name == this.name &&
          other.uuid == this.uuid &&
          other.customer == this.customer &&
          other.customerName == this.customerName &&
          other.status == this.status &&
          other.checkinTime == this.checkinTime &&
          other.payloadJson == this.payloadJson &&
          other.syncedAt == this.syncedAt);
}

class CachedVisitsCompanion extends UpdateCompanion<CachedVisit> {
  final Value<String> ownerServer;
  final Value<String> ownerUser;
  final Value<String> name;
  final Value<String?> uuid;
  final Value<String?> customer;
  final Value<String?> customerName;
  final Value<String?> status;
  final Value<DateTime?> checkinTime;
  final Value<String> payloadJson;
  final Value<DateTime> syncedAt;
  final Value<int> rowid;
  const CachedVisitsCompanion({
    this.ownerServer = const Value.absent(),
    this.ownerUser = const Value.absent(),
    this.name = const Value.absent(),
    this.uuid = const Value.absent(),
    this.customer = const Value.absent(),
    this.customerName = const Value.absent(),
    this.status = const Value.absent(),
    this.checkinTime = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedVisitsCompanion.insert({
    this.ownerServer = const Value.absent(),
    this.ownerUser = const Value.absent(),
    required String name,
    this.uuid = const Value.absent(),
    this.customer = const Value.absent(),
    this.customerName = const Value.absent(),
    this.status = const Value.absent(),
    this.checkinTime = const Value.absent(),
    required String payloadJson,
    required DateTime syncedAt,
    this.rowid = const Value.absent(),
  }) : name = Value(name),
       payloadJson = Value(payloadJson),
       syncedAt = Value(syncedAt);
  static Insertable<CachedVisit> custom({
    Expression<String>? ownerServer,
    Expression<String>? ownerUser,
    Expression<String>? name,
    Expression<String>? uuid,
    Expression<String>? customer,
    Expression<String>? customerName,
    Expression<String>? status,
    Expression<DateTime>? checkinTime,
    Expression<String>? payloadJson,
    Expression<DateTime>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerServer != null) 'owner_server': ownerServer,
      if (ownerUser != null) 'owner_user': ownerUser,
      if (name != null) 'name': name,
      if (uuid != null) 'uuid': uuid,
      if (customer != null) 'customer': customer,
      if (customerName != null) 'customer_name': customerName,
      if (status != null) 'status': status,
      if (checkinTime != null) 'checkin_time': checkinTime,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedVisitsCompanion copyWith({
    Value<String>? ownerServer,
    Value<String>? ownerUser,
    Value<String>? name,
    Value<String?>? uuid,
    Value<String?>? customer,
    Value<String?>? customerName,
    Value<String?>? status,
    Value<DateTime?>? checkinTime,
    Value<String>? payloadJson,
    Value<DateTime>? syncedAt,
    Value<int>? rowid,
  }) {
    return CachedVisitsCompanion(
      ownerServer: ownerServer ?? this.ownerServer,
      ownerUser: ownerUser ?? this.ownerUser,
      name: name ?? this.name,
      uuid: uuid ?? this.uuid,
      customer: customer ?? this.customer,
      customerName: customerName ?? this.customerName,
      status: status ?? this.status,
      checkinTime: checkinTime ?? this.checkinTime,
      payloadJson: payloadJson ?? this.payloadJson,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerServer.present) {
      map['owner_server'] = Variable<String>(ownerServer.value);
    }
    if (ownerUser.present) {
      map['owner_user'] = Variable<String>(ownerUser.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (uuid.present) {
      map['uuid'] = Variable<String>(uuid.value);
    }
    if (customer.present) {
      map['customer'] = Variable<String>(customer.value);
    }
    if (customerName.present) {
      map['customer_name'] = Variable<String>(customerName.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (checkinTime.present) {
      map['checkin_time'] = Variable<DateTime>(checkinTime.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedVisitsCompanion(')
          ..write('ownerServer: $ownerServer, ')
          ..write('ownerUser: $ownerUser, ')
          ..write('name: $name, ')
          ..write('uuid: $uuid, ')
          ..write('customer: $customer, ')
          ..write('customerName: $customerName, ')
          ..write('status: $status, ')
          ..write('checkinTime: $checkinTime, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $KvEntriesTable extends KvEntries
    with TableInfo<$KvEntriesTable, KvEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KvEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerServerMeta = const VerificationMeta(
    'ownerServer',
  );
  @override
  late final GeneratedColumn<String> ownerServer = GeneratedColumn<String>(
    'owner_server',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _ownerUserMeta = const VerificationMeta(
    'ownerUser',
  );
  @override
  late final GeneratedColumn<String> ownerUser = GeneratedColumn<String>(
    'owner_user',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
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
    ownerServer,
    ownerUser,
    key,
    value,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'kv_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<KvEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_server')) {
      context.handle(
        _ownerServerMeta,
        ownerServer.isAcceptableOrUnknown(
          data['owner_server']!,
          _ownerServerMeta,
        ),
      );
    }
    if (data.containsKey('owner_user')) {
      context.handle(
        _ownerUserMeta,
        ownerUser.isAcceptableOrUnknown(data['owner_user']!, _ownerUserMeta),
      );
    }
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
  Set<GeneratedColumn> get $primaryKey => {ownerServer, ownerUser, key};
  @override
  KvEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KvEntry(
      ownerServer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_server'],
      )!,
      ownerUser: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_user'],
      )!,
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $KvEntriesTable createAlias(String alias) {
    return $KvEntriesTable(attachedDatabase, alias);
  }
}

class KvEntry extends DataClass implements Insertable<KvEntry> {
  final String ownerServer;
  final String ownerUser;
  final String key;
  final String value;
  final DateTime updatedAt;
  const KvEntry({
    required this.ownerServer,
    required this.ownerUser,
    required this.key,
    required this.value,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_server'] = Variable<String>(ownerServer);
    map['owner_user'] = Variable<String>(ownerUser);
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  KvEntriesCompanion toCompanion(bool nullToAbsent) {
    return KvEntriesCompanion(
      ownerServer: Value(ownerServer),
      ownerUser: Value(ownerUser),
      key: Value(key),
      value: Value(value),
      updatedAt: Value(updatedAt),
    );
  }

  factory KvEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KvEntry(
      ownerServer: serializer.fromJson<String>(json['ownerServer']),
      ownerUser: serializer.fromJson<String>(json['ownerUser']),
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerServer': serializer.toJson<String>(ownerServer),
      'ownerUser': serializer.toJson<String>(ownerUser),
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  KvEntry copyWith({
    String? ownerServer,
    String? ownerUser,
    String? key,
    String? value,
    DateTime? updatedAt,
  }) => KvEntry(
    ownerServer: ownerServer ?? this.ownerServer,
    ownerUser: ownerUser ?? this.ownerUser,
    key: key ?? this.key,
    value: value ?? this.value,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  KvEntry copyWithCompanion(KvEntriesCompanion data) {
    return KvEntry(
      ownerServer: data.ownerServer.present
          ? data.ownerServer.value
          : this.ownerServer,
      ownerUser: data.ownerUser.present ? data.ownerUser.value : this.ownerUser,
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KvEntry(')
          ..write('ownerServer: $ownerServer, ')
          ..write('ownerUser: $ownerUser, ')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(ownerServer, ownerUser, key, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KvEntry &&
          other.ownerServer == this.ownerServer &&
          other.ownerUser == this.ownerUser &&
          other.key == this.key &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class KvEntriesCompanion extends UpdateCompanion<KvEntry> {
  final Value<String> ownerServer;
  final Value<String> ownerUser;
  final Value<String> key;
  final Value<String> value;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const KvEntriesCompanion({
    this.ownerServer = const Value.absent(),
    this.ownerUser = const Value.absent(),
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  KvEntriesCompanion.insert({
    this.ownerServer = const Value.absent(),
    this.ownerUser = const Value.absent(),
    required String key,
    required String value,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value),
       updatedAt = Value(updatedAt);
  static Insertable<KvEntry> custom({
    Expression<String>? ownerServer,
    Expression<String>? ownerUser,
    Expression<String>? key,
    Expression<String>? value,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerServer != null) 'owner_server': ownerServer,
      if (ownerUser != null) 'owner_user': ownerUser,
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  KvEntriesCompanion copyWith({
    Value<String>? ownerServer,
    Value<String>? ownerUser,
    Value<String>? key,
    Value<String>? value,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return KvEntriesCompanion(
      ownerServer: ownerServer ?? this.ownerServer,
      ownerUser: ownerUser ?? this.ownerUser,
      key: key ?? this.key,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerServer.present) {
      map['owner_server'] = Variable<String>(ownerServer.value);
    }
    if (ownerUser.present) {
      map['owner_user'] = Variable<String>(ownerUser.value);
    }
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KvEntriesCompanion(')
          ..write('ownerServer: $ownerServer, ')
          ..write('ownerUser: $ownerUser, ')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedCatalogItemsTable extends CachedCatalogItems
    with TableInfo<$CachedCatalogItemsTable, CachedCatalogItem> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedCatalogItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerServerMeta = const VerificationMeta(
    'ownerServer',
  );
  @override
  late final GeneratedColumn<String> ownerServer = GeneratedColumn<String>(
    'owner_server',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _ownerUserMeta = const VerificationMeta(
    'ownerUser',
  );
  @override
  late final GeneratedColumn<String> ownerUser = GeneratedColumn<String>(
    'owner_user',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _itemCodeMeta = const VerificationMeta(
    'itemCode',
  );
  @override
  late final GeneratedColumn<String> itemCode = GeneratedColumn<String>(
    'item_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemNameMeta = const VerificationMeta(
    'itemName',
  );
  @override
  late final GeneratedColumn<String> itemName = GeneratedColumn<String>(
    'item_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemGroupMeta = const VerificationMeta(
    'itemGroup',
  );
  @override
  late final GeneratedColumn<String> itemGroup = GeneratedColumn<String>(
    'item_group',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _stockUomMeta = const VerificationMeta(
    'stockUom',
  );
  @override
  late final GeneratedColumn<String> stockUom = GeneratedColumn<String>(
    'stock_uom',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _salesUomMeta = const VerificationMeta(
    'salesUom',
  );
  @override
  late final GeneratedColumn<String> salesUom = GeneratedColumn<String>(
    'sales_uom',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isStockItemMeta = const VerificationMeta(
    'isStockItem',
  );
  @override
  late final GeneratedColumn<bool> isStockItem = GeneratedColumn<bool>(
    'is_stock_item',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_stock_item" IN (0, 1))',
    ),
  );
  static const VerificationMeta _disabledMeta = const VerificationMeta(
    'disabled',
  );
  @override
  late final GeneratedColumn<bool> disabled = GeneratedColumn<bool>(
    'disabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("disabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _hasBatchNoMeta = const VerificationMeta(
    'hasBatchNo',
  );
  @override
  late final GeneratedColumn<bool> hasBatchNo = GeneratedColumn<bool>(
    'has_batch_no',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_batch_no" IN (0, 1))',
    ),
  );
  static const VerificationMeta _hasSerialNoMeta = const VerificationMeta(
    'hasSerialNo',
  );
  @override
  late final GeneratedColumn<bool> hasSerialNo = GeneratedColumn<bool>(
    'has_serial_no',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_serial_no" IN (0, 1))',
    ),
  );
  static const VerificationMeta _imageMeta = const VerificationMeta('image');
  @override
  late final GeneratedColumn<String> image = GeneratedColumn<String>(
    'image',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _barcodesJsonMeta = const VerificationMeta(
    'barcodesJson',
  );
  @override
  late final GeneratedColumn<String> barcodesJson = GeneratedColumn<String>(
    'barcodes_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _uomsJsonMeta = const VerificationMeta(
    'uomsJson',
  );
  @override
  late final GeneratedColumn<String> uomsJson = GeneratedColumn<String>(
    'uoms_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerServer,
    ownerUser,
    itemCode,
    itemName,
    itemGroup,
    stockUom,
    salesUom,
    isStockItem,
    disabled,
    hasBatchNo,
    hasSerialNo,
    image,
    barcodesJson,
    uomsJson,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_catalog_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedCatalogItem> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_server')) {
      context.handle(
        _ownerServerMeta,
        ownerServer.isAcceptableOrUnknown(
          data['owner_server']!,
          _ownerServerMeta,
        ),
      );
    }
    if (data.containsKey('owner_user')) {
      context.handle(
        _ownerUserMeta,
        ownerUser.isAcceptableOrUnknown(data['owner_user']!, _ownerUserMeta),
      );
    }
    if (data.containsKey('item_code')) {
      context.handle(
        _itemCodeMeta,
        itemCode.isAcceptableOrUnknown(data['item_code']!, _itemCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_itemCodeMeta);
    }
    if (data.containsKey('item_name')) {
      context.handle(
        _itemNameMeta,
        itemName.isAcceptableOrUnknown(data['item_name']!, _itemNameMeta),
      );
    } else if (isInserting) {
      context.missing(_itemNameMeta);
    }
    if (data.containsKey('item_group')) {
      context.handle(
        _itemGroupMeta,
        itemGroup.isAcceptableOrUnknown(data['item_group']!, _itemGroupMeta),
      );
    }
    if (data.containsKey('stock_uom')) {
      context.handle(
        _stockUomMeta,
        stockUom.isAcceptableOrUnknown(data['stock_uom']!, _stockUomMeta),
      );
    }
    if (data.containsKey('sales_uom')) {
      context.handle(
        _salesUomMeta,
        salesUom.isAcceptableOrUnknown(data['sales_uom']!, _salesUomMeta),
      );
    }
    if (data.containsKey('is_stock_item')) {
      context.handle(
        _isStockItemMeta,
        isStockItem.isAcceptableOrUnknown(
          data['is_stock_item']!,
          _isStockItemMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_isStockItemMeta);
    }
    if (data.containsKey('disabled')) {
      context.handle(
        _disabledMeta,
        disabled.isAcceptableOrUnknown(data['disabled']!, _disabledMeta),
      );
    }
    if (data.containsKey('has_batch_no')) {
      context.handle(
        _hasBatchNoMeta,
        hasBatchNo.isAcceptableOrUnknown(
          data['has_batch_no']!,
          _hasBatchNoMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_hasBatchNoMeta);
    }
    if (data.containsKey('has_serial_no')) {
      context.handle(
        _hasSerialNoMeta,
        hasSerialNo.isAcceptableOrUnknown(
          data['has_serial_no']!,
          _hasSerialNoMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_hasSerialNoMeta);
    }
    if (data.containsKey('image')) {
      context.handle(
        _imageMeta,
        image.isAcceptableOrUnknown(data['image']!, _imageMeta),
      );
    }
    if (data.containsKey('barcodes_json')) {
      context.handle(
        _barcodesJsonMeta,
        barcodesJson.isAcceptableOrUnknown(
          data['barcodes_json']!,
          _barcodesJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_barcodesJsonMeta);
    }
    if (data.containsKey('uoms_json')) {
      context.handle(
        _uomsJsonMeta,
        uomsJson.isAcceptableOrUnknown(data['uoms_json']!, _uomsJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_uomsJsonMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_syncedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerServer, ownerUser, itemCode};
  @override
  CachedCatalogItem map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedCatalogItem(
      ownerServer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_server'],
      )!,
      ownerUser: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_user'],
      )!,
      itemCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_code'],
      )!,
      itemName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_name'],
      )!,
      itemGroup: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_group'],
      ),
      stockUom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}stock_uom'],
      ),
      salesUom: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sales_uom'],
      ),
      isStockItem: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_stock_item'],
      )!,
      disabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}disabled'],
      )!,
      hasBatchNo: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_batch_no'],
      )!,
      hasSerialNo: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_serial_no'],
      )!,
      image: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}image'],
      ),
      barcodesJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}barcodes_json'],
      )!,
      uomsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uoms_json'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      )!,
    );
  }

  @override
  $CachedCatalogItemsTable createAlias(String alias) {
    return $CachedCatalogItemsTable(attachedDatabase, alias);
  }
}

class CachedCatalogItem extends DataClass
    implements Insertable<CachedCatalogItem> {
  final String ownerServer;
  final String ownerUser;
  final String itemCode;
  final String itemName;
  final String? itemGroup;
  final String? stockUom;
  final String? salesUom;
  final bool isStockItem;
  final bool disabled;
  final bool hasBatchNo;
  final bool hasSerialNo;
  final String? image;
  final String barcodesJson;
  final String uomsJson;
  final DateTime syncedAt;
  const CachedCatalogItem({
    required this.ownerServer,
    required this.ownerUser,
    required this.itemCode,
    required this.itemName,
    this.itemGroup,
    this.stockUom,
    this.salesUom,
    required this.isStockItem,
    required this.disabled,
    required this.hasBatchNo,
    required this.hasSerialNo,
    this.image,
    required this.barcodesJson,
    required this.uomsJson,
    required this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_server'] = Variable<String>(ownerServer);
    map['owner_user'] = Variable<String>(ownerUser);
    map['item_code'] = Variable<String>(itemCode);
    map['item_name'] = Variable<String>(itemName);
    if (!nullToAbsent || itemGroup != null) {
      map['item_group'] = Variable<String>(itemGroup);
    }
    if (!nullToAbsent || stockUom != null) {
      map['stock_uom'] = Variable<String>(stockUom);
    }
    if (!nullToAbsent || salesUom != null) {
      map['sales_uom'] = Variable<String>(salesUom);
    }
    map['is_stock_item'] = Variable<bool>(isStockItem);
    map['disabled'] = Variable<bool>(disabled);
    map['has_batch_no'] = Variable<bool>(hasBatchNo);
    map['has_serial_no'] = Variable<bool>(hasSerialNo);
    if (!nullToAbsent || image != null) {
      map['image'] = Variable<String>(image);
    }
    map['barcodes_json'] = Variable<String>(barcodesJson);
    map['uoms_json'] = Variable<String>(uomsJson);
    map['synced_at'] = Variable<DateTime>(syncedAt);
    return map;
  }

  CachedCatalogItemsCompanion toCompanion(bool nullToAbsent) {
    return CachedCatalogItemsCompanion(
      ownerServer: Value(ownerServer),
      ownerUser: Value(ownerUser),
      itemCode: Value(itemCode),
      itemName: Value(itemName),
      itemGroup: itemGroup == null && nullToAbsent
          ? const Value.absent()
          : Value(itemGroup),
      stockUom: stockUom == null && nullToAbsent
          ? const Value.absent()
          : Value(stockUom),
      salesUom: salesUom == null && nullToAbsent
          ? const Value.absent()
          : Value(salesUom),
      isStockItem: Value(isStockItem),
      disabled: Value(disabled),
      hasBatchNo: Value(hasBatchNo),
      hasSerialNo: Value(hasSerialNo),
      image: image == null && nullToAbsent
          ? const Value.absent()
          : Value(image),
      barcodesJson: Value(barcodesJson),
      uomsJson: Value(uomsJson),
      syncedAt: Value(syncedAt),
    );
  }

  factory CachedCatalogItem.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedCatalogItem(
      ownerServer: serializer.fromJson<String>(json['ownerServer']),
      ownerUser: serializer.fromJson<String>(json['ownerUser']),
      itemCode: serializer.fromJson<String>(json['itemCode']),
      itemName: serializer.fromJson<String>(json['itemName']),
      itemGroup: serializer.fromJson<String?>(json['itemGroup']),
      stockUom: serializer.fromJson<String?>(json['stockUom']),
      salesUom: serializer.fromJson<String?>(json['salesUom']),
      isStockItem: serializer.fromJson<bool>(json['isStockItem']),
      disabled: serializer.fromJson<bool>(json['disabled']),
      hasBatchNo: serializer.fromJson<bool>(json['hasBatchNo']),
      hasSerialNo: serializer.fromJson<bool>(json['hasSerialNo']),
      image: serializer.fromJson<String?>(json['image']),
      barcodesJson: serializer.fromJson<String>(json['barcodesJson']),
      uomsJson: serializer.fromJson<String>(json['uomsJson']),
      syncedAt: serializer.fromJson<DateTime>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerServer': serializer.toJson<String>(ownerServer),
      'ownerUser': serializer.toJson<String>(ownerUser),
      'itemCode': serializer.toJson<String>(itemCode),
      'itemName': serializer.toJson<String>(itemName),
      'itemGroup': serializer.toJson<String?>(itemGroup),
      'stockUom': serializer.toJson<String?>(stockUom),
      'salesUom': serializer.toJson<String?>(salesUom),
      'isStockItem': serializer.toJson<bool>(isStockItem),
      'disabled': serializer.toJson<bool>(disabled),
      'hasBatchNo': serializer.toJson<bool>(hasBatchNo),
      'hasSerialNo': serializer.toJson<bool>(hasSerialNo),
      'image': serializer.toJson<String?>(image),
      'barcodesJson': serializer.toJson<String>(barcodesJson),
      'uomsJson': serializer.toJson<String>(uomsJson),
      'syncedAt': serializer.toJson<DateTime>(syncedAt),
    };
  }

  CachedCatalogItem copyWith({
    String? ownerServer,
    String? ownerUser,
    String? itemCode,
    String? itemName,
    Value<String?> itemGroup = const Value.absent(),
    Value<String?> stockUom = const Value.absent(),
    Value<String?> salesUom = const Value.absent(),
    bool? isStockItem,
    bool? disabled,
    bool? hasBatchNo,
    bool? hasSerialNo,
    Value<String?> image = const Value.absent(),
    String? barcodesJson,
    String? uomsJson,
    DateTime? syncedAt,
  }) => CachedCatalogItem(
    ownerServer: ownerServer ?? this.ownerServer,
    ownerUser: ownerUser ?? this.ownerUser,
    itemCode: itemCode ?? this.itemCode,
    itemName: itemName ?? this.itemName,
    itemGroup: itemGroup.present ? itemGroup.value : this.itemGroup,
    stockUom: stockUom.present ? stockUom.value : this.stockUom,
    salesUom: salesUom.present ? salesUom.value : this.salesUom,
    isStockItem: isStockItem ?? this.isStockItem,
    disabled: disabled ?? this.disabled,
    hasBatchNo: hasBatchNo ?? this.hasBatchNo,
    hasSerialNo: hasSerialNo ?? this.hasSerialNo,
    image: image.present ? image.value : this.image,
    barcodesJson: barcodesJson ?? this.barcodesJson,
    uomsJson: uomsJson ?? this.uomsJson,
    syncedAt: syncedAt ?? this.syncedAt,
  );
  CachedCatalogItem copyWithCompanion(CachedCatalogItemsCompanion data) {
    return CachedCatalogItem(
      ownerServer: data.ownerServer.present
          ? data.ownerServer.value
          : this.ownerServer,
      ownerUser: data.ownerUser.present ? data.ownerUser.value : this.ownerUser,
      itemCode: data.itemCode.present ? data.itemCode.value : this.itemCode,
      itemName: data.itemName.present ? data.itemName.value : this.itemName,
      itemGroup: data.itemGroup.present ? data.itemGroup.value : this.itemGroup,
      stockUom: data.stockUom.present ? data.stockUom.value : this.stockUom,
      salesUom: data.salesUom.present ? data.salesUom.value : this.salesUom,
      isStockItem: data.isStockItem.present
          ? data.isStockItem.value
          : this.isStockItem,
      disabled: data.disabled.present ? data.disabled.value : this.disabled,
      hasBatchNo: data.hasBatchNo.present
          ? data.hasBatchNo.value
          : this.hasBatchNo,
      hasSerialNo: data.hasSerialNo.present
          ? data.hasSerialNo.value
          : this.hasSerialNo,
      image: data.image.present ? data.image.value : this.image,
      barcodesJson: data.barcodesJson.present
          ? data.barcodesJson.value
          : this.barcodesJson,
      uomsJson: data.uomsJson.present ? data.uomsJson.value : this.uomsJson,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedCatalogItem(')
          ..write('ownerServer: $ownerServer, ')
          ..write('ownerUser: $ownerUser, ')
          ..write('itemCode: $itemCode, ')
          ..write('itemName: $itemName, ')
          ..write('itemGroup: $itemGroup, ')
          ..write('stockUom: $stockUom, ')
          ..write('salesUom: $salesUom, ')
          ..write('isStockItem: $isStockItem, ')
          ..write('disabled: $disabled, ')
          ..write('hasBatchNo: $hasBatchNo, ')
          ..write('hasSerialNo: $hasSerialNo, ')
          ..write('image: $image, ')
          ..write('barcodesJson: $barcodesJson, ')
          ..write('uomsJson: $uomsJson, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerServer,
    ownerUser,
    itemCode,
    itemName,
    itemGroup,
    stockUom,
    salesUom,
    isStockItem,
    disabled,
    hasBatchNo,
    hasSerialNo,
    image,
    barcodesJson,
    uomsJson,
    syncedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedCatalogItem &&
          other.ownerServer == this.ownerServer &&
          other.ownerUser == this.ownerUser &&
          other.itemCode == this.itemCode &&
          other.itemName == this.itemName &&
          other.itemGroup == this.itemGroup &&
          other.stockUom == this.stockUom &&
          other.salesUom == this.salesUom &&
          other.isStockItem == this.isStockItem &&
          other.disabled == this.disabled &&
          other.hasBatchNo == this.hasBatchNo &&
          other.hasSerialNo == this.hasSerialNo &&
          other.image == this.image &&
          other.barcodesJson == this.barcodesJson &&
          other.uomsJson == this.uomsJson &&
          other.syncedAt == this.syncedAt);
}

class CachedCatalogItemsCompanion extends UpdateCompanion<CachedCatalogItem> {
  final Value<String> ownerServer;
  final Value<String> ownerUser;
  final Value<String> itemCode;
  final Value<String> itemName;
  final Value<String?> itemGroup;
  final Value<String?> stockUom;
  final Value<String?> salesUom;
  final Value<bool> isStockItem;
  final Value<bool> disabled;
  final Value<bool> hasBatchNo;
  final Value<bool> hasSerialNo;
  final Value<String?> image;
  final Value<String> barcodesJson;
  final Value<String> uomsJson;
  final Value<DateTime> syncedAt;
  final Value<int> rowid;
  const CachedCatalogItemsCompanion({
    this.ownerServer = const Value.absent(),
    this.ownerUser = const Value.absent(),
    this.itemCode = const Value.absent(),
    this.itemName = const Value.absent(),
    this.itemGroup = const Value.absent(),
    this.stockUom = const Value.absent(),
    this.salesUom = const Value.absent(),
    this.isStockItem = const Value.absent(),
    this.disabled = const Value.absent(),
    this.hasBatchNo = const Value.absent(),
    this.hasSerialNo = const Value.absent(),
    this.image = const Value.absent(),
    this.barcodesJson = const Value.absent(),
    this.uomsJson = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedCatalogItemsCompanion.insert({
    this.ownerServer = const Value.absent(),
    this.ownerUser = const Value.absent(),
    required String itemCode,
    required String itemName,
    this.itemGroup = const Value.absent(),
    this.stockUom = const Value.absent(),
    this.salesUom = const Value.absent(),
    required bool isStockItem,
    this.disabled = const Value.absent(),
    required bool hasBatchNo,
    required bool hasSerialNo,
    this.image = const Value.absent(),
    required String barcodesJson,
    required String uomsJson,
    required DateTime syncedAt,
    this.rowid = const Value.absent(),
  }) : itemCode = Value(itemCode),
       itemName = Value(itemName),
       isStockItem = Value(isStockItem),
       hasBatchNo = Value(hasBatchNo),
       hasSerialNo = Value(hasSerialNo),
       barcodesJson = Value(barcodesJson),
       uomsJson = Value(uomsJson),
       syncedAt = Value(syncedAt);
  static Insertable<CachedCatalogItem> custom({
    Expression<String>? ownerServer,
    Expression<String>? ownerUser,
    Expression<String>? itemCode,
    Expression<String>? itemName,
    Expression<String>? itemGroup,
    Expression<String>? stockUom,
    Expression<String>? salesUom,
    Expression<bool>? isStockItem,
    Expression<bool>? disabled,
    Expression<bool>? hasBatchNo,
    Expression<bool>? hasSerialNo,
    Expression<String>? image,
    Expression<String>? barcodesJson,
    Expression<String>? uomsJson,
    Expression<DateTime>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerServer != null) 'owner_server': ownerServer,
      if (ownerUser != null) 'owner_user': ownerUser,
      if (itemCode != null) 'item_code': itemCode,
      if (itemName != null) 'item_name': itemName,
      if (itemGroup != null) 'item_group': itemGroup,
      if (stockUom != null) 'stock_uom': stockUom,
      if (salesUom != null) 'sales_uom': salesUom,
      if (isStockItem != null) 'is_stock_item': isStockItem,
      if (disabled != null) 'disabled': disabled,
      if (hasBatchNo != null) 'has_batch_no': hasBatchNo,
      if (hasSerialNo != null) 'has_serial_no': hasSerialNo,
      if (image != null) 'image': image,
      if (barcodesJson != null) 'barcodes_json': barcodesJson,
      if (uomsJson != null) 'uoms_json': uomsJson,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedCatalogItemsCompanion copyWith({
    Value<String>? ownerServer,
    Value<String>? ownerUser,
    Value<String>? itemCode,
    Value<String>? itemName,
    Value<String?>? itemGroup,
    Value<String?>? stockUom,
    Value<String?>? salesUom,
    Value<bool>? isStockItem,
    Value<bool>? disabled,
    Value<bool>? hasBatchNo,
    Value<bool>? hasSerialNo,
    Value<String?>? image,
    Value<String>? barcodesJson,
    Value<String>? uomsJson,
    Value<DateTime>? syncedAt,
    Value<int>? rowid,
  }) {
    return CachedCatalogItemsCompanion(
      ownerServer: ownerServer ?? this.ownerServer,
      ownerUser: ownerUser ?? this.ownerUser,
      itemCode: itemCode ?? this.itemCode,
      itemName: itemName ?? this.itemName,
      itemGroup: itemGroup ?? this.itemGroup,
      stockUom: stockUom ?? this.stockUom,
      salesUom: salesUom ?? this.salesUom,
      isStockItem: isStockItem ?? this.isStockItem,
      disabled: disabled ?? this.disabled,
      hasBatchNo: hasBatchNo ?? this.hasBatchNo,
      hasSerialNo: hasSerialNo ?? this.hasSerialNo,
      image: image ?? this.image,
      barcodesJson: barcodesJson ?? this.barcodesJson,
      uomsJson: uomsJson ?? this.uomsJson,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerServer.present) {
      map['owner_server'] = Variable<String>(ownerServer.value);
    }
    if (ownerUser.present) {
      map['owner_user'] = Variable<String>(ownerUser.value);
    }
    if (itemCode.present) {
      map['item_code'] = Variable<String>(itemCode.value);
    }
    if (itemName.present) {
      map['item_name'] = Variable<String>(itemName.value);
    }
    if (itemGroup.present) {
      map['item_group'] = Variable<String>(itemGroup.value);
    }
    if (stockUom.present) {
      map['stock_uom'] = Variable<String>(stockUom.value);
    }
    if (salesUom.present) {
      map['sales_uom'] = Variable<String>(salesUom.value);
    }
    if (isStockItem.present) {
      map['is_stock_item'] = Variable<bool>(isStockItem.value);
    }
    if (disabled.present) {
      map['disabled'] = Variable<bool>(disabled.value);
    }
    if (hasBatchNo.present) {
      map['has_batch_no'] = Variable<bool>(hasBatchNo.value);
    }
    if (hasSerialNo.present) {
      map['has_serial_no'] = Variable<bool>(hasSerialNo.value);
    }
    if (image.present) {
      map['image'] = Variable<String>(image.value);
    }
    if (barcodesJson.present) {
      map['barcodes_json'] = Variable<String>(barcodesJson.value);
    }
    if (uomsJson.present) {
      map['uoms_json'] = Variable<String>(uomsJson.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedCatalogItemsCompanion(')
          ..write('ownerServer: $ownerServer, ')
          ..write('ownerUser: $ownerUser, ')
          ..write('itemCode: $itemCode, ')
          ..write('itemName: $itemName, ')
          ..write('itemGroup: $itemGroup, ')
          ..write('stockUom: $stockUom, ')
          ..write('salesUom: $salesUom, ')
          ..write('isStockItem: $isStockItem, ')
          ..write('disabled: $disabled, ')
          ..write('hasBatchNo: $hasBatchNo, ')
          ..write('hasSerialNo: $hasSerialNo, ')
          ..write('image: $image, ')
          ..write('barcodesJson: $barcodesJson, ')
          ..write('uomsJson: $uomsJson, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedStockSnapshotsTable extends CachedStockSnapshots
    with TableInfo<$CachedStockSnapshotsTable, CachedStockSnapshot> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedStockSnapshotsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerServerMeta = const VerificationMeta(
    'ownerServer',
  );
  @override
  late final GeneratedColumn<String> ownerServer = GeneratedColumn<String>(
    'owner_server',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _ownerUserMeta = const VerificationMeta(
    'ownerUser',
  );
  @override
  late final GeneratedColumn<String> ownerUser = GeneratedColumn<String>(
    'owner_user',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _itemCodeMeta = const VerificationMeta(
    'itemCode',
  );
  @override
  late final GeneratedColumn<String> itemCode = GeneratedColumn<String>(
    'item_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _warehouseMeta = const VerificationMeta(
    'warehouse',
  );
  @override
  late final GeneratedColumn<String> warehouse = GeneratedColumn<String>(
    'warehouse',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _actualQtyMeta = const VerificationMeta(
    'actualQty',
  );
  @override
  late final GeneratedColumn<double> actualQty = GeneratedColumn<double>(
    'actual_qty',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reservedQtyMeta = const VerificationMeta(
    'reservedQty',
  );
  @override
  late final GeneratedColumn<double> reservedQty = GeneratedColumn<double>(
    'reserved_qty',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _availableQtyMeta = const VerificationMeta(
    'availableQty',
  );
  @override
  late final GeneratedColumn<double> availableQty = GeneratedColumn<double>(
    'available_qty',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _projectedQtyMeta = const VerificationMeta(
    'projectedQty',
  );
  @override
  late final GeneratedColumn<double> projectedQty = GeneratedColumn<double>(
    'projected_qty',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerServer,
    ownerUser,
    itemCode,
    warehouse,
    actualQty,
    reservedQty,
    availableQty,
    projectedQty,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_stock_snapshots';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedStockSnapshot> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_server')) {
      context.handle(
        _ownerServerMeta,
        ownerServer.isAcceptableOrUnknown(
          data['owner_server']!,
          _ownerServerMeta,
        ),
      );
    }
    if (data.containsKey('owner_user')) {
      context.handle(
        _ownerUserMeta,
        ownerUser.isAcceptableOrUnknown(data['owner_user']!, _ownerUserMeta),
      );
    }
    if (data.containsKey('item_code')) {
      context.handle(
        _itemCodeMeta,
        itemCode.isAcceptableOrUnknown(data['item_code']!, _itemCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_itemCodeMeta);
    }
    if (data.containsKey('warehouse')) {
      context.handle(
        _warehouseMeta,
        warehouse.isAcceptableOrUnknown(data['warehouse']!, _warehouseMeta),
      );
    } else if (isInserting) {
      context.missing(_warehouseMeta);
    }
    if (data.containsKey('actual_qty')) {
      context.handle(
        _actualQtyMeta,
        actualQty.isAcceptableOrUnknown(data['actual_qty']!, _actualQtyMeta),
      );
    } else if (isInserting) {
      context.missing(_actualQtyMeta);
    }
    if (data.containsKey('reserved_qty')) {
      context.handle(
        _reservedQtyMeta,
        reservedQty.isAcceptableOrUnknown(
          data['reserved_qty']!,
          _reservedQtyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_reservedQtyMeta);
    }
    if (data.containsKey('available_qty')) {
      context.handle(
        _availableQtyMeta,
        availableQty.isAcceptableOrUnknown(
          data['available_qty']!,
          _availableQtyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_availableQtyMeta);
    }
    if (data.containsKey('projected_qty')) {
      context.handle(
        _projectedQtyMeta,
        projectedQty.isAcceptableOrUnknown(
          data['projected_qty']!,
          _projectedQtyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_projectedQtyMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_syncedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    ownerServer,
    ownerUser,
    itemCode,
    warehouse,
  };
  @override
  CachedStockSnapshot map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedStockSnapshot(
      ownerServer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_server'],
      )!,
      ownerUser: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_user'],
      )!,
      itemCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_code'],
      )!,
      warehouse: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}warehouse'],
      )!,
      actualQty: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}actual_qty'],
      )!,
      reservedQty: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}reserved_qty'],
      )!,
      availableQty: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}available_qty'],
      )!,
      projectedQty: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}projected_qty'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      )!,
    );
  }

  @override
  $CachedStockSnapshotsTable createAlias(String alias) {
    return $CachedStockSnapshotsTable(attachedDatabase, alias);
  }
}

class CachedStockSnapshot extends DataClass
    implements Insertable<CachedStockSnapshot> {
  final String ownerServer;
  final String ownerUser;
  final String itemCode;
  final String warehouse;
  final double actualQty;
  final double reservedQty;
  final double availableQty;
  final double projectedQty;
  final DateTime syncedAt;
  const CachedStockSnapshot({
    required this.ownerServer,
    required this.ownerUser,
    required this.itemCode,
    required this.warehouse,
    required this.actualQty,
    required this.reservedQty,
    required this.availableQty,
    required this.projectedQty,
    required this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_server'] = Variable<String>(ownerServer);
    map['owner_user'] = Variable<String>(ownerUser);
    map['item_code'] = Variable<String>(itemCode);
    map['warehouse'] = Variable<String>(warehouse);
    map['actual_qty'] = Variable<double>(actualQty);
    map['reserved_qty'] = Variable<double>(reservedQty);
    map['available_qty'] = Variable<double>(availableQty);
    map['projected_qty'] = Variable<double>(projectedQty);
    map['synced_at'] = Variable<DateTime>(syncedAt);
    return map;
  }

  CachedStockSnapshotsCompanion toCompanion(bool nullToAbsent) {
    return CachedStockSnapshotsCompanion(
      ownerServer: Value(ownerServer),
      ownerUser: Value(ownerUser),
      itemCode: Value(itemCode),
      warehouse: Value(warehouse),
      actualQty: Value(actualQty),
      reservedQty: Value(reservedQty),
      availableQty: Value(availableQty),
      projectedQty: Value(projectedQty),
      syncedAt: Value(syncedAt),
    );
  }

  factory CachedStockSnapshot.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedStockSnapshot(
      ownerServer: serializer.fromJson<String>(json['ownerServer']),
      ownerUser: serializer.fromJson<String>(json['ownerUser']),
      itemCode: serializer.fromJson<String>(json['itemCode']),
      warehouse: serializer.fromJson<String>(json['warehouse']),
      actualQty: serializer.fromJson<double>(json['actualQty']),
      reservedQty: serializer.fromJson<double>(json['reservedQty']),
      availableQty: serializer.fromJson<double>(json['availableQty']),
      projectedQty: serializer.fromJson<double>(json['projectedQty']),
      syncedAt: serializer.fromJson<DateTime>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerServer': serializer.toJson<String>(ownerServer),
      'ownerUser': serializer.toJson<String>(ownerUser),
      'itemCode': serializer.toJson<String>(itemCode),
      'warehouse': serializer.toJson<String>(warehouse),
      'actualQty': serializer.toJson<double>(actualQty),
      'reservedQty': serializer.toJson<double>(reservedQty),
      'availableQty': serializer.toJson<double>(availableQty),
      'projectedQty': serializer.toJson<double>(projectedQty),
      'syncedAt': serializer.toJson<DateTime>(syncedAt),
    };
  }

  CachedStockSnapshot copyWith({
    String? ownerServer,
    String? ownerUser,
    String? itemCode,
    String? warehouse,
    double? actualQty,
    double? reservedQty,
    double? availableQty,
    double? projectedQty,
    DateTime? syncedAt,
  }) => CachedStockSnapshot(
    ownerServer: ownerServer ?? this.ownerServer,
    ownerUser: ownerUser ?? this.ownerUser,
    itemCode: itemCode ?? this.itemCode,
    warehouse: warehouse ?? this.warehouse,
    actualQty: actualQty ?? this.actualQty,
    reservedQty: reservedQty ?? this.reservedQty,
    availableQty: availableQty ?? this.availableQty,
    projectedQty: projectedQty ?? this.projectedQty,
    syncedAt: syncedAt ?? this.syncedAt,
  );
  CachedStockSnapshot copyWithCompanion(CachedStockSnapshotsCompanion data) {
    return CachedStockSnapshot(
      ownerServer: data.ownerServer.present
          ? data.ownerServer.value
          : this.ownerServer,
      ownerUser: data.ownerUser.present ? data.ownerUser.value : this.ownerUser,
      itemCode: data.itemCode.present ? data.itemCode.value : this.itemCode,
      warehouse: data.warehouse.present ? data.warehouse.value : this.warehouse,
      actualQty: data.actualQty.present ? data.actualQty.value : this.actualQty,
      reservedQty: data.reservedQty.present
          ? data.reservedQty.value
          : this.reservedQty,
      availableQty: data.availableQty.present
          ? data.availableQty.value
          : this.availableQty,
      projectedQty: data.projectedQty.present
          ? data.projectedQty.value
          : this.projectedQty,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedStockSnapshot(')
          ..write('ownerServer: $ownerServer, ')
          ..write('ownerUser: $ownerUser, ')
          ..write('itemCode: $itemCode, ')
          ..write('warehouse: $warehouse, ')
          ..write('actualQty: $actualQty, ')
          ..write('reservedQty: $reservedQty, ')
          ..write('availableQty: $availableQty, ')
          ..write('projectedQty: $projectedQty, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerServer,
    ownerUser,
    itemCode,
    warehouse,
    actualQty,
    reservedQty,
    availableQty,
    projectedQty,
    syncedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedStockSnapshot &&
          other.ownerServer == this.ownerServer &&
          other.ownerUser == this.ownerUser &&
          other.itemCode == this.itemCode &&
          other.warehouse == this.warehouse &&
          other.actualQty == this.actualQty &&
          other.reservedQty == this.reservedQty &&
          other.availableQty == this.availableQty &&
          other.projectedQty == this.projectedQty &&
          other.syncedAt == this.syncedAt);
}

class CachedStockSnapshotsCompanion
    extends UpdateCompanion<CachedStockSnapshot> {
  final Value<String> ownerServer;
  final Value<String> ownerUser;
  final Value<String> itemCode;
  final Value<String> warehouse;
  final Value<double> actualQty;
  final Value<double> reservedQty;
  final Value<double> availableQty;
  final Value<double> projectedQty;
  final Value<DateTime> syncedAt;
  final Value<int> rowid;
  const CachedStockSnapshotsCompanion({
    this.ownerServer = const Value.absent(),
    this.ownerUser = const Value.absent(),
    this.itemCode = const Value.absent(),
    this.warehouse = const Value.absent(),
    this.actualQty = const Value.absent(),
    this.reservedQty = const Value.absent(),
    this.availableQty = const Value.absent(),
    this.projectedQty = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedStockSnapshotsCompanion.insert({
    this.ownerServer = const Value.absent(),
    this.ownerUser = const Value.absent(),
    required String itemCode,
    required String warehouse,
    required double actualQty,
    required double reservedQty,
    required double availableQty,
    required double projectedQty,
    required DateTime syncedAt,
    this.rowid = const Value.absent(),
  }) : itemCode = Value(itemCode),
       warehouse = Value(warehouse),
       actualQty = Value(actualQty),
       reservedQty = Value(reservedQty),
       availableQty = Value(availableQty),
       projectedQty = Value(projectedQty),
       syncedAt = Value(syncedAt);
  static Insertable<CachedStockSnapshot> custom({
    Expression<String>? ownerServer,
    Expression<String>? ownerUser,
    Expression<String>? itemCode,
    Expression<String>? warehouse,
    Expression<double>? actualQty,
    Expression<double>? reservedQty,
    Expression<double>? availableQty,
    Expression<double>? projectedQty,
    Expression<DateTime>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerServer != null) 'owner_server': ownerServer,
      if (ownerUser != null) 'owner_user': ownerUser,
      if (itemCode != null) 'item_code': itemCode,
      if (warehouse != null) 'warehouse': warehouse,
      if (actualQty != null) 'actual_qty': actualQty,
      if (reservedQty != null) 'reserved_qty': reservedQty,
      if (availableQty != null) 'available_qty': availableQty,
      if (projectedQty != null) 'projected_qty': projectedQty,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedStockSnapshotsCompanion copyWith({
    Value<String>? ownerServer,
    Value<String>? ownerUser,
    Value<String>? itemCode,
    Value<String>? warehouse,
    Value<double>? actualQty,
    Value<double>? reservedQty,
    Value<double>? availableQty,
    Value<double>? projectedQty,
    Value<DateTime>? syncedAt,
    Value<int>? rowid,
  }) {
    return CachedStockSnapshotsCompanion(
      ownerServer: ownerServer ?? this.ownerServer,
      ownerUser: ownerUser ?? this.ownerUser,
      itemCode: itemCode ?? this.itemCode,
      warehouse: warehouse ?? this.warehouse,
      actualQty: actualQty ?? this.actualQty,
      reservedQty: reservedQty ?? this.reservedQty,
      availableQty: availableQty ?? this.availableQty,
      projectedQty: projectedQty ?? this.projectedQty,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerServer.present) {
      map['owner_server'] = Variable<String>(ownerServer.value);
    }
    if (ownerUser.present) {
      map['owner_user'] = Variable<String>(ownerUser.value);
    }
    if (itemCode.present) {
      map['item_code'] = Variable<String>(itemCode.value);
    }
    if (warehouse.present) {
      map['warehouse'] = Variable<String>(warehouse.value);
    }
    if (actualQty.present) {
      map['actual_qty'] = Variable<double>(actualQty.value);
    }
    if (reservedQty.present) {
      map['reserved_qty'] = Variable<double>(reservedQty.value);
    }
    if (availableQty.present) {
      map['available_qty'] = Variable<double>(availableQty.value);
    }
    if (projectedQty.present) {
      map['projected_qty'] = Variable<double>(projectedQty.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedStockSnapshotsCompanion(')
          ..write('ownerServer: $ownerServer, ')
          ..write('ownerUser: $ownerUser, ')
          ..write('itemCode: $itemCode, ')
          ..write('warehouse: $warehouse, ')
          ..write('actualQty: $actualQty, ')
          ..write('reservedQty: $reservedQty, ')
          ..write('availableQty: $availableQty, ')
          ..write('projectedQty: $projectedQty, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedWarehousesTable extends CachedWarehouses
    with TableInfo<$CachedWarehousesTable, CachedWarehouse> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedWarehousesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerServerMeta = const VerificationMeta(
    'ownerServer',
  );
  @override
  late final GeneratedColumn<String> ownerServer = GeneratedColumn<String>(
    'owner_server',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _ownerUserMeta = const VerificationMeta(
    'ownerUser',
  );
  @override
  late final GeneratedColumn<String> ownerUser = GeneratedColumn<String>(
    'owner_user',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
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
  static const VerificationMeta _warehouseNameMeta = const VerificationMeta(
    'warehouseName',
  );
  @override
  late final GeneratedColumn<String> warehouseName = GeneratedColumn<String>(
    'warehouse_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _companyMeta = const VerificationMeta(
    'company',
  );
  @override
  late final GeneratedColumn<String> company = GeneratedColumn<String>(
    'company',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isVehicleMeta = const VerificationMeta(
    'isVehicle',
  );
  @override
  late final GeneratedColumn<bool> isVehicle = GeneratedColumn<bool>(
    'is_vehicle',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_vehicle" IN (0, 1))',
    ),
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerServer,
    ownerUser,
    name,
    warehouseName,
    company,
    isVehicle,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_warehouses';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedWarehouse> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_server')) {
      context.handle(
        _ownerServerMeta,
        ownerServer.isAcceptableOrUnknown(
          data['owner_server']!,
          _ownerServerMeta,
        ),
      );
    }
    if (data.containsKey('owner_user')) {
      context.handle(
        _ownerUserMeta,
        ownerUser.isAcceptableOrUnknown(data['owner_user']!, _ownerUserMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('warehouse_name')) {
      context.handle(
        _warehouseNameMeta,
        warehouseName.isAcceptableOrUnknown(
          data['warehouse_name']!,
          _warehouseNameMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_warehouseNameMeta);
    }
    if (data.containsKey('company')) {
      context.handle(
        _companyMeta,
        company.isAcceptableOrUnknown(data['company']!, _companyMeta),
      );
    }
    if (data.containsKey('is_vehicle')) {
      context.handle(
        _isVehicleMeta,
        isVehicle.isAcceptableOrUnknown(data['is_vehicle']!, _isVehicleMeta),
      );
    } else if (isInserting) {
      context.missing(_isVehicleMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_syncedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerServer, ownerUser, name};
  @override
  CachedWarehouse map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedWarehouse(
      ownerServer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_server'],
      )!,
      ownerUser: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_user'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      warehouseName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}warehouse_name'],
      )!,
      company: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}company'],
      ),
      isVehicle: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_vehicle'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      )!,
    );
  }

  @override
  $CachedWarehousesTable createAlias(String alias) {
    return $CachedWarehousesTable(attachedDatabase, alias);
  }
}

class CachedWarehouse extends DataClass implements Insertable<CachedWarehouse> {
  final String ownerServer;
  final String ownerUser;
  final String name;
  final String warehouseName;
  final String? company;
  final bool isVehicle;
  final DateTime syncedAt;
  const CachedWarehouse({
    required this.ownerServer,
    required this.ownerUser,
    required this.name,
    required this.warehouseName,
    this.company,
    required this.isVehicle,
    required this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_server'] = Variable<String>(ownerServer);
    map['owner_user'] = Variable<String>(ownerUser);
    map['name'] = Variable<String>(name);
    map['warehouse_name'] = Variable<String>(warehouseName);
    if (!nullToAbsent || company != null) {
      map['company'] = Variable<String>(company);
    }
    map['is_vehicle'] = Variable<bool>(isVehicle);
    map['synced_at'] = Variable<DateTime>(syncedAt);
    return map;
  }

  CachedWarehousesCompanion toCompanion(bool nullToAbsent) {
    return CachedWarehousesCompanion(
      ownerServer: Value(ownerServer),
      ownerUser: Value(ownerUser),
      name: Value(name),
      warehouseName: Value(warehouseName),
      company: company == null && nullToAbsent
          ? const Value.absent()
          : Value(company),
      isVehicle: Value(isVehicle),
      syncedAt: Value(syncedAt),
    );
  }

  factory CachedWarehouse.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedWarehouse(
      ownerServer: serializer.fromJson<String>(json['ownerServer']),
      ownerUser: serializer.fromJson<String>(json['ownerUser']),
      name: serializer.fromJson<String>(json['name']),
      warehouseName: serializer.fromJson<String>(json['warehouseName']),
      company: serializer.fromJson<String?>(json['company']),
      isVehicle: serializer.fromJson<bool>(json['isVehicle']),
      syncedAt: serializer.fromJson<DateTime>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerServer': serializer.toJson<String>(ownerServer),
      'ownerUser': serializer.toJson<String>(ownerUser),
      'name': serializer.toJson<String>(name),
      'warehouseName': serializer.toJson<String>(warehouseName),
      'company': serializer.toJson<String?>(company),
      'isVehicle': serializer.toJson<bool>(isVehicle),
      'syncedAt': serializer.toJson<DateTime>(syncedAt),
    };
  }

  CachedWarehouse copyWith({
    String? ownerServer,
    String? ownerUser,
    String? name,
    String? warehouseName,
    Value<String?> company = const Value.absent(),
    bool? isVehicle,
    DateTime? syncedAt,
  }) => CachedWarehouse(
    ownerServer: ownerServer ?? this.ownerServer,
    ownerUser: ownerUser ?? this.ownerUser,
    name: name ?? this.name,
    warehouseName: warehouseName ?? this.warehouseName,
    company: company.present ? company.value : this.company,
    isVehicle: isVehicle ?? this.isVehicle,
    syncedAt: syncedAt ?? this.syncedAt,
  );
  CachedWarehouse copyWithCompanion(CachedWarehousesCompanion data) {
    return CachedWarehouse(
      ownerServer: data.ownerServer.present
          ? data.ownerServer.value
          : this.ownerServer,
      ownerUser: data.ownerUser.present ? data.ownerUser.value : this.ownerUser,
      name: data.name.present ? data.name.value : this.name,
      warehouseName: data.warehouseName.present
          ? data.warehouseName.value
          : this.warehouseName,
      company: data.company.present ? data.company.value : this.company,
      isVehicle: data.isVehicle.present ? data.isVehicle.value : this.isVehicle,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedWarehouse(')
          ..write('ownerServer: $ownerServer, ')
          ..write('ownerUser: $ownerUser, ')
          ..write('name: $name, ')
          ..write('warehouseName: $warehouseName, ')
          ..write('company: $company, ')
          ..write('isVehicle: $isVehicle, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerServer,
    ownerUser,
    name,
    warehouseName,
    company,
    isVehicle,
    syncedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedWarehouse &&
          other.ownerServer == this.ownerServer &&
          other.ownerUser == this.ownerUser &&
          other.name == this.name &&
          other.warehouseName == this.warehouseName &&
          other.company == this.company &&
          other.isVehicle == this.isVehicle &&
          other.syncedAt == this.syncedAt);
}

class CachedWarehousesCompanion extends UpdateCompanion<CachedWarehouse> {
  final Value<String> ownerServer;
  final Value<String> ownerUser;
  final Value<String> name;
  final Value<String> warehouseName;
  final Value<String?> company;
  final Value<bool> isVehicle;
  final Value<DateTime> syncedAt;
  final Value<int> rowid;
  const CachedWarehousesCompanion({
    this.ownerServer = const Value.absent(),
    this.ownerUser = const Value.absent(),
    this.name = const Value.absent(),
    this.warehouseName = const Value.absent(),
    this.company = const Value.absent(),
    this.isVehicle = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedWarehousesCompanion.insert({
    this.ownerServer = const Value.absent(),
    this.ownerUser = const Value.absent(),
    required String name,
    required String warehouseName,
    this.company = const Value.absent(),
    required bool isVehicle,
    required DateTime syncedAt,
    this.rowid = const Value.absent(),
  }) : name = Value(name),
       warehouseName = Value(warehouseName),
       isVehicle = Value(isVehicle),
       syncedAt = Value(syncedAt);
  static Insertable<CachedWarehouse> custom({
    Expression<String>? ownerServer,
    Expression<String>? ownerUser,
    Expression<String>? name,
    Expression<String>? warehouseName,
    Expression<String>? company,
    Expression<bool>? isVehicle,
    Expression<DateTime>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerServer != null) 'owner_server': ownerServer,
      if (ownerUser != null) 'owner_user': ownerUser,
      if (name != null) 'name': name,
      if (warehouseName != null) 'warehouse_name': warehouseName,
      if (company != null) 'company': company,
      if (isVehicle != null) 'is_vehicle': isVehicle,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedWarehousesCompanion copyWith({
    Value<String>? ownerServer,
    Value<String>? ownerUser,
    Value<String>? name,
    Value<String>? warehouseName,
    Value<String?>? company,
    Value<bool>? isVehicle,
    Value<DateTime>? syncedAt,
    Value<int>? rowid,
  }) {
    return CachedWarehousesCompanion(
      ownerServer: ownerServer ?? this.ownerServer,
      ownerUser: ownerUser ?? this.ownerUser,
      name: name ?? this.name,
      warehouseName: warehouseName ?? this.warehouseName,
      company: company ?? this.company,
      isVehicle: isVehicle ?? this.isVehicle,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerServer.present) {
      map['owner_server'] = Variable<String>(ownerServer.value);
    }
    if (ownerUser.present) {
      map['owner_user'] = Variable<String>(ownerUser.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (warehouseName.present) {
      map['warehouse_name'] = Variable<String>(warehouseName.value);
    }
    if (company.present) {
      map['company'] = Variable<String>(company.value);
    }
    if (isVehicle.present) {
      map['is_vehicle'] = Variable<bool>(isVehicle.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedWarehousesCompanion(')
          ..write('ownerServer: $ownerServer, ')
          ..write('ownerUser: $ownerUser, ')
          ..write('name: $name, ')
          ..write('warehouseName: $warehouseName, ')
          ..write('company: $company, ')
          ..write('isVehicle: $isVehicle, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedStockOffersTable extends CachedStockOffers
    with TableInfo<$CachedStockOffersTable, CachedStockOffer> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedStockOffersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerServerMeta = const VerificationMeta(
    'ownerServer',
  );
  @override
  late final GeneratedColumn<String> ownerServer = GeneratedColumn<String>(
    'owner_server',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _ownerUserMeta = const VerificationMeta(
    'ownerUser',
  );
  @override
  late final GeneratedColumn<String> ownerUser = GeneratedColumn<String>(
    'owner_user',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _customerMeta = const VerificationMeta(
    'customer',
  );
  @override
  late final GeneratedColumn<String> customer = GeneratedColumn<String>(
    'customer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _itemCodeMeta = const VerificationMeta(
    'itemCode',
  );
  @override
  late final GeneratedColumn<String> itemCode = GeneratedColumn<String>(
    'item_code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _searchTextMeta = const VerificationMeta(
    'searchText',
  );
  @override
  late final GeneratedColumn<String> searchText = GeneratedColumn<String>(
    'search_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _barcodeTextMeta = const VerificationMeta(
    'barcodeText',
  );
  @override
  late final GeneratedColumn<String> barcodeText = GeneratedColumn<String>(
    'barcode_text',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerServer,
    ownerUser,
    customer,
    itemCode,
    searchText,
    barcodeText,
    payloadJson,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_stock_offers';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedStockOffer> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_server')) {
      context.handle(
        _ownerServerMeta,
        ownerServer.isAcceptableOrUnknown(
          data['owner_server']!,
          _ownerServerMeta,
        ),
      );
    }
    if (data.containsKey('owner_user')) {
      context.handle(
        _ownerUserMeta,
        ownerUser.isAcceptableOrUnknown(data['owner_user']!, _ownerUserMeta),
      );
    }
    if (data.containsKey('customer')) {
      context.handle(
        _customerMeta,
        customer.isAcceptableOrUnknown(data['customer']!, _customerMeta),
      );
    } else if (isInserting) {
      context.missing(_customerMeta);
    }
    if (data.containsKey('item_code')) {
      context.handle(
        _itemCodeMeta,
        itemCode.isAcceptableOrUnknown(data['item_code']!, _itemCodeMeta),
      );
    } else if (isInserting) {
      context.missing(_itemCodeMeta);
    }
    if (data.containsKey('search_text')) {
      context.handle(
        _searchTextMeta,
        searchText.isAcceptableOrUnknown(data['search_text']!, _searchTextMeta),
      );
    } else if (isInserting) {
      context.missing(_searchTextMeta);
    }
    if (data.containsKey('barcode_text')) {
      context.handle(
        _barcodeTextMeta,
        barcodeText.isAcceptableOrUnknown(
          data['barcode_text']!,
          _barcodeTextMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_barcodeTextMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_syncedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    ownerServer,
    ownerUser,
    customer,
    itemCode,
  };
  @override
  CachedStockOffer map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedStockOffer(
      ownerServer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_server'],
      )!,
      ownerUser: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_user'],
      )!,
      customer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer'],
      )!,
      itemCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_code'],
      )!,
      searchText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}search_text'],
      )!,
      barcodeText: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}barcode_text'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      )!,
    );
  }

  @override
  $CachedStockOffersTable createAlias(String alias) {
    return $CachedStockOffersTable(attachedDatabase, alias);
  }
}

class CachedStockOffer extends DataClass
    implements Insertable<CachedStockOffer> {
  final String ownerServer;
  final String ownerUser;
  final String customer;
  final String itemCode;
  final String searchText;
  final String barcodeText;
  final String payloadJson;
  final DateTime syncedAt;
  const CachedStockOffer({
    required this.ownerServer,
    required this.ownerUser,
    required this.customer,
    required this.itemCode,
    required this.searchText,
    required this.barcodeText,
    required this.payloadJson,
    required this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_server'] = Variable<String>(ownerServer);
    map['owner_user'] = Variable<String>(ownerUser);
    map['customer'] = Variable<String>(customer);
    map['item_code'] = Variable<String>(itemCode);
    map['search_text'] = Variable<String>(searchText);
    map['barcode_text'] = Variable<String>(barcodeText);
    map['payload_json'] = Variable<String>(payloadJson);
    map['synced_at'] = Variable<DateTime>(syncedAt);
    return map;
  }

  CachedStockOffersCompanion toCompanion(bool nullToAbsent) {
    return CachedStockOffersCompanion(
      ownerServer: Value(ownerServer),
      ownerUser: Value(ownerUser),
      customer: Value(customer),
      itemCode: Value(itemCode),
      searchText: Value(searchText),
      barcodeText: Value(barcodeText),
      payloadJson: Value(payloadJson),
      syncedAt: Value(syncedAt),
    );
  }

  factory CachedStockOffer.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedStockOffer(
      ownerServer: serializer.fromJson<String>(json['ownerServer']),
      ownerUser: serializer.fromJson<String>(json['ownerUser']),
      customer: serializer.fromJson<String>(json['customer']),
      itemCode: serializer.fromJson<String>(json['itemCode']),
      searchText: serializer.fromJson<String>(json['searchText']),
      barcodeText: serializer.fromJson<String>(json['barcodeText']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      syncedAt: serializer.fromJson<DateTime>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerServer': serializer.toJson<String>(ownerServer),
      'ownerUser': serializer.toJson<String>(ownerUser),
      'customer': serializer.toJson<String>(customer),
      'itemCode': serializer.toJson<String>(itemCode),
      'searchText': serializer.toJson<String>(searchText),
      'barcodeText': serializer.toJson<String>(barcodeText),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'syncedAt': serializer.toJson<DateTime>(syncedAt),
    };
  }

  CachedStockOffer copyWith({
    String? ownerServer,
    String? ownerUser,
    String? customer,
    String? itemCode,
    String? searchText,
    String? barcodeText,
    String? payloadJson,
    DateTime? syncedAt,
  }) => CachedStockOffer(
    ownerServer: ownerServer ?? this.ownerServer,
    ownerUser: ownerUser ?? this.ownerUser,
    customer: customer ?? this.customer,
    itemCode: itemCode ?? this.itemCode,
    searchText: searchText ?? this.searchText,
    barcodeText: barcodeText ?? this.barcodeText,
    payloadJson: payloadJson ?? this.payloadJson,
    syncedAt: syncedAt ?? this.syncedAt,
  );
  CachedStockOffer copyWithCompanion(CachedStockOffersCompanion data) {
    return CachedStockOffer(
      ownerServer: data.ownerServer.present
          ? data.ownerServer.value
          : this.ownerServer,
      ownerUser: data.ownerUser.present ? data.ownerUser.value : this.ownerUser,
      customer: data.customer.present ? data.customer.value : this.customer,
      itemCode: data.itemCode.present ? data.itemCode.value : this.itemCode,
      searchText: data.searchText.present
          ? data.searchText.value
          : this.searchText,
      barcodeText: data.barcodeText.present
          ? data.barcodeText.value
          : this.barcodeText,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedStockOffer(')
          ..write('ownerServer: $ownerServer, ')
          ..write('ownerUser: $ownerUser, ')
          ..write('customer: $customer, ')
          ..write('itemCode: $itemCode, ')
          ..write('searchText: $searchText, ')
          ..write('barcodeText: $barcodeText, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerServer,
    ownerUser,
    customer,
    itemCode,
    searchText,
    barcodeText,
    payloadJson,
    syncedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedStockOffer &&
          other.ownerServer == this.ownerServer &&
          other.ownerUser == this.ownerUser &&
          other.customer == this.customer &&
          other.itemCode == this.itemCode &&
          other.searchText == this.searchText &&
          other.barcodeText == this.barcodeText &&
          other.payloadJson == this.payloadJson &&
          other.syncedAt == this.syncedAt);
}

class CachedStockOffersCompanion extends UpdateCompanion<CachedStockOffer> {
  final Value<String> ownerServer;
  final Value<String> ownerUser;
  final Value<String> customer;
  final Value<String> itemCode;
  final Value<String> searchText;
  final Value<String> barcodeText;
  final Value<String> payloadJson;
  final Value<DateTime> syncedAt;
  final Value<int> rowid;
  const CachedStockOffersCompanion({
    this.ownerServer = const Value.absent(),
    this.ownerUser = const Value.absent(),
    this.customer = const Value.absent(),
    this.itemCode = const Value.absent(),
    this.searchText = const Value.absent(),
    this.barcodeText = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedStockOffersCompanion.insert({
    this.ownerServer = const Value.absent(),
    this.ownerUser = const Value.absent(),
    required String customer,
    required String itemCode,
    required String searchText,
    required String barcodeText,
    required String payloadJson,
    required DateTime syncedAt,
    this.rowid = const Value.absent(),
  }) : customer = Value(customer),
       itemCode = Value(itemCode),
       searchText = Value(searchText),
       barcodeText = Value(barcodeText),
       payloadJson = Value(payloadJson),
       syncedAt = Value(syncedAt);
  static Insertable<CachedStockOffer> custom({
    Expression<String>? ownerServer,
    Expression<String>? ownerUser,
    Expression<String>? customer,
    Expression<String>? itemCode,
    Expression<String>? searchText,
    Expression<String>? barcodeText,
    Expression<String>? payloadJson,
    Expression<DateTime>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerServer != null) 'owner_server': ownerServer,
      if (ownerUser != null) 'owner_user': ownerUser,
      if (customer != null) 'customer': customer,
      if (itemCode != null) 'item_code': itemCode,
      if (searchText != null) 'search_text': searchText,
      if (barcodeText != null) 'barcode_text': barcodeText,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedStockOffersCompanion copyWith({
    Value<String>? ownerServer,
    Value<String>? ownerUser,
    Value<String>? customer,
    Value<String>? itemCode,
    Value<String>? searchText,
    Value<String>? barcodeText,
    Value<String>? payloadJson,
    Value<DateTime>? syncedAt,
    Value<int>? rowid,
  }) {
    return CachedStockOffersCompanion(
      ownerServer: ownerServer ?? this.ownerServer,
      ownerUser: ownerUser ?? this.ownerUser,
      customer: customer ?? this.customer,
      itemCode: itemCode ?? this.itemCode,
      searchText: searchText ?? this.searchText,
      barcodeText: barcodeText ?? this.barcodeText,
      payloadJson: payloadJson ?? this.payloadJson,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerServer.present) {
      map['owner_server'] = Variable<String>(ownerServer.value);
    }
    if (ownerUser.present) {
      map['owner_user'] = Variable<String>(ownerUser.value);
    }
    if (customer.present) {
      map['customer'] = Variable<String>(customer.value);
    }
    if (itemCode.present) {
      map['item_code'] = Variable<String>(itemCode.value);
    }
    if (searchText.present) {
      map['search_text'] = Variable<String>(searchText.value);
    }
    if (barcodeText.present) {
      map['barcode_text'] = Variable<String>(barcodeText.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedStockOffersCompanion(')
          ..write('ownerServer: $ownerServer, ')
          ..write('ownerUser: $ownerUser, ')
          ..write('customer: $customer, ')
          ..write('itemCode: $itemCode, ')
          ..write('searchText: $searchText, ')
          ..write('barcodeText: $barcodeText, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedOrdersTable extends CachedOrders
    with TableInfo<$CachedOrdersTable, CachedOrder> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedOrdersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerServerMeta = const VerificationMeta(
    'ownerServer',
  );
  @override
  late final GeneratedColumn<String> ownerServer = GeneratedColumn<String>(
    'owner_server',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _ownerUserMeta = const VerificationMeta(
    'ownerUser',
  );
  @override
  late final GeneratedColumn<String> ownerUser = GeneratedColumn<String>(
    'owner_user',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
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
  static const VerificationMeta _uuidMeta = const VerificationMeta('uuid');
  @override
  late final GeneratedColumn<String> uuid = GeneratedColumn<String>(
    'uuid',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _customerMeta = const VerificationMeta(
    'customer',
  );
  @override
  late final GeneratedColumn<String> customer = GeneratedColumn<String>(
    'customer',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _customerNameMeta = const VerificationMeta(
    'customerName',
  );
  @override
  late final GeneratedColumn<String> customerName = GeneratedColumn<String>(
    'customer_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _workflowStateMeta = const VerificationMeta(
    'workflowState',
  );
  @override
  late final GeneratedColumn<String> workflowState = GeneratedColumn<String>(
    'workflow_state',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _docstatusMeta = const VerificationMeta(
    'docstatus',
  );
  @override
  late final GeneratedColumn<int> docstatus = GeneratedColumn<int>(
    'docstatus',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _grandTotalMeta = const VerificationMeta(
    'grandTotal',
  );
  @override
  late final GeneratedColumn<double> grandTotal = GeneratedColumn<double>(
    'grand_total',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _transactionDateMeta = const VerificationMeta(
    'transactionDate',
  );
  @override
  late final GeneratedColumn<DateTime> transactionDate =
      GeneratedColumn<DateTime>(
        'transaction_date',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerServer,
    ownerUser,
    name,
    uuid,
    customer,
    customerName,
    status,
    workflowState,
    docstatus,
    grandTotal,
    transactionDate,
    payloadJson,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_orders';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedOrder> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_server')) {
      context.handle(
        _ownerServerMeta,
        ownerServer.isAcceptableOrUnknown(
          data['owner_server']!,
          _ownerServerMeta,
        ),
      );
    }
    if (data.containsKey('owner_user')) {
      context.handle(
        _ownerUserMeta,
        ownerUser.isAcceptableOrUnknown(data['owner_user']!, _ownerUserMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('uuid')) {
      context.handle(
        _uuidMeta,
        uuid.isAcceptableOrUnknown(data['uuid']!, _uuidMeta),
      );
    }
    if (data.containsKey('customer')) {
      context.handle(
        _customerMeta,
        customer.isAcceptableOrUnknown(data['customer']!, _customerMeta),
      );
    }
    if (data.containsKey('customer_name')) {
      context.handle(
        _customerNameMeta,
        customerName.isAcceptableOrUnknown(
          data['customer_name']!,
          _customerNameMeta,
        ),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('workflow_state')) {
      context.handle(
        _workflowStateMeta,
        workflowState.isAcceptableOrUnknown(
          data['workflow_state']!,
          _workflowStateMeta,
        ),
      );
    }
    if (data.containsKey('docstatus')) {
      context.handle(
        _docstatusMeta,
        docstatus.isAcceptableOrUnknown(data['docstatus']!, _docstatusMeta),
      );
    } else if (isInserting) {
      context.missing(_docstatusMeta);
    }
    if (data.containsKey('grand_total')) {
      context.handle(
        _grandTotalMeta,
        grandTotal.isAcceptableOrUnknown(data['grand_total']!, _grandTotalMeta),
      );
    } else if (isInserting) {
      context.missing(_grandTotalMeta);
    }
    if (data.containsKey('transaction_date')) {
      context.handle(
        _transactionDateMeta,
        transactionDate.isAcceptableOrUnknown(
          data['transaction_date']!,
          _transactionDateMeta,
        ),
      );
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_syncedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerServer, ownerUser, name};
  @override
  CachedOrder map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedOrder(
      ownerServer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_server'],
      )!,
      ownerUser: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_user'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      uuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uuid'],
      ),
      customer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer'],
      ),
      customerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer_name'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      ),
      workflowState: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}workflow_state'],
      ),
      docstatus: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}docstatus'],
      )!,
      grandTotal: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}grand_total'],
      )!,
      transactionDate: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}transaction_date'],
      ),
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      )!,
    );
  }

  @override
  $CachedOrdersTable createAlias(String alias) {
    return $CachedOrdersTable(attachedDatabase, alias);
  }
}

class CachedOrder extends DataClass implements Insertable<CachedOrder> {
  final String ownerServer;
  final String ownerUser;
  final String name;
  final String? uuid;
  final String? customer;
  final String? customerName;
  final String? status;
  final String? workflowState;
  final int docstatus;
  final double grandTotal;
  final DateTime? transactionDate;
  final String payloadJson;
  final DateTime syncedAt;
  const CachedOrder({
    required this.ownerServer,
    required this.ownerUser,
    required this.name,
    this.uuid,
    this.customer,
    this.customerName,
    this.status,
    this.workflowState,
    required this.docstatus,
    required this.grandTotal,
    this.transactionDate,
    required this.payloadJson,
    required this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_server'] = Variable<String>(ownerServer);
    map['owner_user'] = Variable<String>(ownerUser);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || uuid != null) {
      map['uuid'] = Variable<String>(uuid);
    }
    if (!nullToAbsent || customer != null) {
      map['customer'] = Variable<String>(customer);
    }
    if (!nullToAbsent || customerName != null) {
      map['customer_name'] = Variable<String>(customerName);
    }
    if (!nullToAbsent || status != null) {
      map['status'] = Variable<String>(status);
    }
    if (!nullToAbsent || workflowState != null) {
      map['workflow_state'] = Variable<String>(workflowState);
    }
    map['docstatus'] = Variable<int>(docstatus);
    map['grand_total'] = Variable<double>(grandTotal);
    if (!nullToAbsent || transactionDate != null) {
      map['transaction_date'] = Variable<DateTime>(transactionDate);
    }
    map['payload_json'] = Variable<String>(payloadJson);
    map['synced_at'] = Variable<DateTime>(syncedAt);
    return map;
  }

  CachedOrdersCompanion toCompanion(bool nullToAbsent) {
    return CachedOrdersCompanion(
      ownerServer: Value(ownerServer),
      ownerUser: Value(ownerUser),
      name: Value(name),
      uuid: uuid == null && nullToAbsent ? const Value.absent() : Value(uuid),
      customer: customer == null && nullToAbsent
          ? const Value.absent()
          : Value(customer),
      customerName: customerName == null && nullToAbsent
          ? const Value.absent()
          : Value(customerName),
      status: status == null && nullToAbsent
          ? const Value.absent()
          : Value(status),
      workflowState: workflowState == null && nullToAbsent
          ? const Value.absent()
          : Value(workflowState),
      docstatus: Value(docstatus),
      grandTotal: Value(grandTotal),
      transactionDate: transactionDate == null && nullToAbsent
          ? const Value.absent()
          : Value(transactionDate),
      payloadJson: Value(payloadJson),
      syncedAt: Value(syncedAt),
    );
  }

  factory CachedOrder.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedOrder(
      ownerServer: serializer.fromJson<String>(json['ownerServer']),
      ownerUser: serializer.fromJson<String>(json['ownerUser']),
      name: serializer.fromJson<String>(json['name']),
      uuid: serializer.fromJson<String?>(json['uuid']),
      customer: serializer.fromJson<String?>(json['customer']),
      customerName: serializer.fromJson<String?>(json['customerName']),
      status: serializer.fromJson<String?>(json['status']),
      workflowState: serializer.fromJson<String?>(json['workflowState']),
      docstatus: serializer.fromJson<int>(json['docstatus']),
      grandTotal: serializer.fromJson<double>(json['grandTotal']),
      transactionDate: serializer.fromJson<DateTime?>(json['transactionDate']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      syncedAt: serializer.fromJson<DateTime>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerServer': serializer.toJson<String>(ownerServer),
      'ownerUser': serializer.toJson<String>(ownerUser),
      'name': serializer.toJson<String>(name),
      'uuid': serializer.toJson<String?>(uuid),
      'customer': serializer.toJson<String?>(customer),
      'customerName': serializer.toJson<String?>(customerName),
      'status': serializer.toJson<String?>(status),
      'workflowState': serializer.toJson<String?>(workflowState),
      'docstatus': serializer.toJson<int>(docstatus),
      'grandTotal': serializer.toJson<double>(grandTotal),
      'transactionDate': serializer.toJson<DateTime?>(transactionDate),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'syncedAt': serializer.toJson<DateTime>(syncedAt),
    };
  }

  CachedOrder copyWith({
    String? ownerServer,
    String? ownerUser,
    String? name,
    Value<String?> uuid = const Value.absent(),
    Value<String?> customer = const Value.absent(),
    Value<String?> customerName = const Value.absent(),
    Value<String?> status = const Value.absent(),
    Value<String?> workflowState = const Value.absent(),
    int? docstatus,
    double? grandTotal,
    Value<DateTime?> transactionDate = const Value.absent(),
    String? payloadJson,
    DateTime? syncedAt,
  }) => CachedOrder(
    ownerServer: ownerServer ?? this.ownerServer,
    ownerUser: ownerUser ?? this.ownerUser,
    name: name ?? this.name,
    uuid: uuid.present ? uuid.value : this.uuid,
    customer: customer.present ? customer.value : this.customer,
    customerName: customerName.present ? customerName.value : this.customerName,
    status: status.present ? status.value : this.status,
    workflowState: workflowState.present
        ? workflowState.value
        : this.workflowState,
    docstatus: docstatus ?? this.docstatus,
    grandTotal: grandTotal ?? this.grandTotal,
    transactionDate: transactionDate.present
        ? transactionDate.value
        : this.transactionDate,
    payloadJson: payloadJson ?? this.payloadJson,
    syncedAt: syncedAt ?? this.syncedAt,
  );
  CachedOrder copyWithCompanion(CachedOrdersCompanion data) {
    return CachedOrder(
      ownerServer: data.ownerServer.present
          ? data.ownerServer.value
          : this.ownerServer,
      ownerUser: data.ownerUser.present ? data.ownerUser.value : this.ownerUser,
      name: data.name.present ? data.name.value : this.name,
      uuid: data.uuid.present ? data.uuid.value : this.uuid,
      customer: data.customer.present ? data.customer.value : this.customer,
      customerName: data.customerName.present
          ? data.customerName.value
          : this.customerName,
      status: data.status.present ? data.status.value : this.status,
      workflowState: data.workflowState.present
          ? data.workflowState.value
          : this.workflowState,
      docstatus: data.docstatus.present ? data.docstatus.value : this.docstatus,
      grandTotal: data.grandTotal.present
          ? data.grandTotal.value
          : this.grandTotal,
      transactionDate: data.transactionDate.present
          ? data.transactionDate.value
          : this.transactionDate,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedOrder(')
          ..write('ownerServer: $ownerServer, ')
          ..write('ownerUser: $ownerUser, ')
          ..write('name: $name, ')
          ..write('uuid: $uuid, ')
          ..write('customer: $customer, ')
          ..write('customerName: $customerName, ')
          ..write('status: $status, ')
          ..write('workflowState: $workflowState, ')
          ..write('docstatus: $docstatus, ')
          ..write('grandTotal: $grandTotal, ')
          ..write('transactionDate: $transactionDate, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerServer,
    ownerUser,
    name,
    uuid,
    customer,
    customerName,
    status,
    workflowState,
    docstatus,
    grandTotal,
    transactionDate,
    payloadJson,
    syncedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedOrder &&
          other.ownerServer == this.ownerServer &&
          other.ownerUser == this.ownerUser &&
          other.name == this.name &&
          other.uuid == this.uuid &&
          other.customer == this.customer &&
          other.customerName == this.customerName &&
          other.status == this.status &&
          other.workflowState == this.workflowState &&
          other.docstatus == this.docstatus &&
          other.grandTotal == this.grandTotal &&
          other.transactionDate == this.transactionDate &&
          other.payloadJson == this.payloadJson &&
          other.syncedAt == this.syncedAt);
}

class CachedOrdersCompanion extends UpdateCompanion<CachedOrder> {
  final Value<String> ownerServer;
  final Value<String> ownerUser;
  final Value<String> name;
  final Value<String?> uuid;
  final Value<String?> customer;
  final Value<String?> customerName;
  final Value<String?> status;
  final Value<String?> workflowState;
  final Value<int> docstatus;
  final Value<double> grandTotal;
  final Value<DateTime?> transactionDate;
  final Value<String> payloadJson;
  final Value<DateTime> syncedAt;
  final Value<int> rowid;
  const CachedOrdersCompanion({
    this.ownerServer = const Value.absent(),
    this.ownerUser = const Value.absent(),
    this.name = const Value.absent(),
    this.uuid = const Value.absent(),
    this.customer = const Value.absent(),
    this.customerName = const Value.absent(),
    this.status = const Value.absent(),
    this.workflowState = const Value.absent(),
    this.docstatus = const Value.absent(),
    this.grandTotal = const Value.absent(),
    this.transactionDate = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedOrdersCompanion.insert({
    this.ownerServer = const Value.absent(),
    this.ownerUser = const Value.absent(),
    required String name,
    this.uuid = const Value.absent(),
    this.customer = const Value.absent(),
    this.customerName = const Value.absent(),
    this.status = const Value.absent(),
    this.workflowState = const Value.absent(),
    required int docstatus,
    required double grandTotal,
    this.transactionDate = const Value.absent(),
    required String payloadJson,
    required DateTime syncedAt,
    this.rowid = const Value.absent(),
  }) : name = Value(name),
       docstatus = Value(docstatus),
       grandTotal = Value(grandTotal),
       payloadJson = Value(payloadJson),
       syncedAt = Value(syncedAt);
  static Insertable<CachedOrder> custom({
    Expression<String>? ownerServer,
    Expression<String>? ownerUser,
    Expression<String>? name,
    Expression<String>? uuid,
    Expression<String>? customer,
    Expression<String>? customerName,
    Expression<String>? status,
    Expression<String>? workflowState,
    Expression<int>? docstatus,
    Expression<double>? grandTotal,
    Expression<DateTime>? transactionDate,
    Expression<String>? payloadJson,
    Expression<DateTime>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerServer != null) 'owner_server': ownerServer,
      if (ownerUser != null) 'owner_user': ownerUser,
      if (name != null) 'name': name,
      if (uuid != null) 'uuid': uuid,
      if (customer != null) 'customer': customer,
      if (customerName != null) 'customer_name': customerName,
      if (status != null) 'status': status,
      if (workflowState != null) 'workflow_state': workflowState,
      if (docstatus != null) 'docstatus': docstatus,
      if (grandTotal != null) 'grand_total': grandTotal,
      if (transactionDate != null) 'transaction_date': transactionDate,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedOrdersCompanion copyWith({
    Value<String>? ownerServer,
    Value<String>? ownerUser,
    Value<String>? name,
    Value<String?>? uuid,
    Value<String?>? customer,
    Value<String?>? customerName,
    Value<String?>? status,
    Value<String?>? workflowState,
    Value<int>? docstatus,
    Value<double>? grandTotal,
    Value<DateTime?>? transactionDate,
    Value<String>? payloadJson,
    Value<DateTime>? syncedAt,
    Value<int>? rowid,
  }) {
    return CachedOrdersCompanion(
      ownerServer: ownerServer ?? this.ownerServer,
      ownerUser: ownerUser ?? this.ownerUser,
      name: name ?? this.name,
      uuid: uuid ?? this.uuid,
      customer: customer ?? this.customer,
      customerName: customerName ?? this.customerName,
      status: status ?? this.status,
      workflowState: workflowState ?? this.workflowState,
      docstatus: docstatus ?? this.docstatus,
      grandTotal: grandTotal ?? this.grandTotal,
      transactionDate: transactionDate ?? this.transactionDate,
      payloadJson: payloadJson ?? this.payloadJson,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerServer.present) {
      map['owner_server'] = Variable<String>(ownerServer.value);
    }
    if (ownerUser.present) {
      map['owner_user'] = Variable<String>(ownerUser.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (uuid.present) {
      map['uuid'] = Variable<String>(uuid.value);
    }
    if (customer.present) {
      map['customer'] = Variable<String>(customer.value);
    }
    if (customerName.present) {
      map['customer_name'] = Variable<String>(customerName.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (workflowState.present) {
      map['workflow_state'] = Variable<String>(workflowState.value);
    }
    if (docstatus.present) {
      map['docstatus'] = Variable<int>(docstatus.value);
    }
    if (grandTotal.present) {
      map['grand_total'] = Variable<double>(grandTotal.value);
    }
    if (transactionDate.present) {
      map['transaction_date'] = Variable<DateTime>(transactionDate.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedOrdersCompanion(')
          ..write('ownerServer: $ownerServer, ')
          ..write('ownerUser: $ownerUser, ')
          ..write('name: $name, ')
          ..write('uuid: $uuid, ')
          ..write('customer: $customer, ')
          ..write('customerName: $customerName, ')
          ..write('status: $status, ')
          ..write('workflowState: $workflowState, ')
          ..write('docstatus: $docstatus, ')
          ..write('grandTotal: $grandTotal, ')
          ..write('transactionDate: $transactionDate, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncOutboxEntriesTable extends SyncOutboxEntries
    with TableInfo<$SyncOutboxEntriesTable, SyncOutboxEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncOutboxEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerServerMeta = const VerificationMeta(
    'ownerServer',
  );
  @override
  late final GeneratedColumn<String> ownerServer = GeneratedColumn<String>(
    'owner_server',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _ownerUserMeta = const VerificationMeta(
    'ownerUser',
  );
  @override
  late final GeneratedColumn<String> ownerUser = GeneratedColumn<String>(
    'owner_user',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _opUuidMeta = const VerificationMeta('opUuid');
  @override
  late final GeneratedColumn<String> opUuid = GeneratedColumn<String>(
    'op_uuid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _opTypeMeta = const VerificationMeta('opType');
  @override
  late final GeneratedColumn<String> opType = GeneratedColumn<String>(
    'op_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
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
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverNameMeta = const VerificationMeta(
    'serverName',
  );
  @override
  late final GeneratedColumn<String> serverName = GeneratedColumn<String>(
    'server_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _conflictJsonMeta = const VerificationMeta(
    'conflictJson',
  );
  @override
  late final GeneratedColumn<String> conflictJson = GeneratedColumn<String>(
    'conflict_json',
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
  static const VerificationMeta _nextAttemptAtMeta = const VerificationMeta(
    'nextAttemptAt',
  );
  @override
  late final GeneratedColumn<DateTime> nextAttemptAt =
      GeneratedColumn<DateTime>(
        'next_attempt_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _photoBytesMeta = const VerificationMeta(
    'photoBytes',
  );
  @override
  late final GeneratedColumn<Uint8List> photoBytes = GeneratedColumn<Uint8List>(
    'photo_bytes',
    aliasedName,
    true,
    type: DriftSqlType.blob,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _attachmentNameMeta = const VerificationMeta(
    'attachmentName',
  );
  @override
  late final GeneratedColumn<String> attachmentName = GeneratedColumn<String>(
    'attachment_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _uploadedPhotoUrlMeta = const VerificationMeta(
    'uploadedPhotoUrl',
  );
  @override
  late final GeneratedColumn<String> uploadedPhotoUrl = GeneratedColumn<String>(
    'uploaded_photo_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerServer,
    ownerUser,
    opUuid,
    opType,
    payloadJson,
    status,
    attempts,
    lastError,
    serverName,
    conflictJson,
    createdAt,
    updatedAt,
    nextAttemptAt,
    photoBytes,
    attachmentName,
    uploadedPhotoUrl,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_outbox_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncOutboxEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_server')) {
      context.handle(
        _ownerServerMeta,
        ownerServer.isAcceptableOrUnknown(
          data['owner_server']!,
          _ownerServerMeta,
        ),
      );
    }
    if (data.containsKey('owner_user')) {
      context.handle(
        _ownerUserMeta,
        ownerUser.isAcceptableOrUnknown(data['owner_user']!, _ownerUserMeta),
      );
    }
    if (data.containsKey('op_uuid')) {
      context.handle(
        _opUuidMeta,
        opUuid.isAcceptableOrUnknown(data['op_uuid']!, _opUuidMeta),
      );
    } else if (isInserting) {
      context.missing(_opUuidMeta);
    }
    if (data.containsKey('op_type')) {
      context.handle(
        _opTypeMeta,
        opType.isAcceptableOrUnknown(data['op_type']!, _opTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_opTypeMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    } else if (isInserting) {
      context.missing(_attemptsMeta);
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    if (data.containsKey('server_name')) {
      context.handle(
        _serverNameMeta,
        serverName.isAcceptableOrUnknown(data['server_name']!, _serverNameMeta),
      );
    }
    if (data.containsKey('conflict_json')) {
      context.handle(
        _conflictJsonMeta,
        conflictJson.isAcceptableOrUnknown(
          data['conflict_json']!,
          _conflictJsonMeta,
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
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('next_attempt_at')) {
      context.handle(
        _nextAttemptAtMeta,
        nextAttemptAt.isAcceptableOrUnknown(
          data['next_attempt_at']!,
          _nextAttemptAtMeta,
        ),
      );
    }
    if (data.containsKey('photo_bytes')) {
      context.handle(
        _photoBytesMeta,
        photoBytes.isAcceptableOrUnknown(data['photo_bytes']!, _photoBytesMeta),
      );
    }
    if (data.containsKey('attachment_name')) {
      context.handle(
        _attachmentNameMeta,
        attachmentName.isAcceptableOrUnknown(
          data['attachment_name']!,
          _attachmentNameMeta,
        ),
      );
    }
    if (data.containsKey('uploaded_photo_url')) {
      context.handle(
        _uploadedPhotoUrlMeta,
        uploadedPhotoUrl.isAcceptableOrUnknown(
          data['uploaded_photo_url']!,
          _uploadedPhotoUrlMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerServer, ownerUser, opUuid};
  @override
  SyncOutboxEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncOutboxEntry(
      ownerServer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_server'],
      )!,
      ownerUser: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_user'],
      )!,
      opUuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op_uuid'],
      )!,
      opType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}op_type'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      serverName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_name'],
      ),
      conflictJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}conflict_json'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      nextAttemptAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_attempt_at'],
      ),
      photoBytes: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}photo_bytes'],
      ),
      attachmentName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attachment_name'],
      ),
      uploadedPhotoUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uploaded_photo_url'],
      ),
    );
  }

  @override
  $SyncOutboxEntriesTable createAlias(String alias) {
    return $SyncOutboxEntriesTable(attachedDatabase, alias);
  }
}

class SyncOutboxEntry extends DataClass implements Insertable<SyncOutboxEntry> {
  final String ownerServer;
  final String ownerUser;
  final String opUuid;
  final String opType;
  final String payloadJson;
  final String status;
  final int attempts;
  final String? lastError;
  final String? serverName;
  final String? conflictJson;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? nextAttemptAt;
  final Uint8List? photoBytes;
  final String? attachmentName;
  final String? uploadedPhotoUrl;
  const SyncOutboxEntry({
    required this.ownerServer,
    required this.ownerUser,
    required this.opUuid,
    required this.opType,
    required this.payloadJson,
    required this.status,
    required this.attempts,
    this.lastError,
    this.serverName,
    this.conflictJson,
    required this.createdAt,
    required this.updatedAt,
    this.nextAttemptAt,
    this.photoBytes,
    this.attachmentName,
    this.uploadedPhotoUrl,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_server'] = Variable<String>(ownerServer);
    map['owner_user'] = Variable<String>(ownerUser);
    map['op_uuid'] = Variable<String>(opUuid);
    map['op_type'] = Variable<String>(opType);
    map['payload_json'] = Variable<String>(payloadJson);
    map['status'] = Variable<String>(status);
    map['attempts'] = Variable<int>(attempts);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    if (!nullToAbsent || serverName != null) {
      map['server_name'] = Variable<String>(serverName);
    }
    if (!nullToAbsent || conflictJson != null) {
      map['conflict_json'] = Variable<String>(conflictJson);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || nextAttemptAt != null) {
      map['next_attempt_at'] = Variable<DateTime>(nextAttemptAt);
    }
    if (!nullToAbsent || photoBytes != null) {
      map['photo_bytes'] = Variable<Uint8List>(photoBytes);
    }
    if (!nullToAbsent || attachmentName != null) {
      map['attachment_name'] = Variable<String>(attachmentName);
    }
    if (!nullToAbsent || uploadedPhotoUrl != null) {
      map['uploaded_photo_url'] = Variable<String>(uploadedPhotoUrl);
    }
    return map;
  }

  SyncOutboxEntriesCompanion toCompanion(bool nullToAbsent) {
    return SyncOutboxEntriesCompanion(
      ownerServer: Value(ownerServer),
      ownerUser: Value(ownerUser),
      opUuid: Value(opUuid),
      opType: Value(opType),
      payloadJson: Value(payloadJson),
      status: Value(status),
      attempts: Value(attempts),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      serverName: serverName == null && nullToAbsent
          ? const Value.absent()
          : Value(serverName),
      conflictJson: conflictJson == null && nullToAbsent
          ? const Value.absent()
          : Value(conflictJson),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
      nextAttemptAt: nextAttemptAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextAttemptAt),
      photoBytes: photoBytes == null && nullToAbsent
          ? const Value.absent()
          : Value(photoBytes),
      attachmentName: attachmentName == null && nullToAbsent
          ? const Value.absent()
          : Value(attachmentName),
      uploadedPhotoUrl: uploadedPhotoUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(uploadedPhotoUrl),
    );
  }

  factory SyncOutboxEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncOutboxEntry(
      ownerServer: serializer.fromJson<String>(json['ownerServer']),
      ownerUser: serializer.fromJson<String>(json['ownerUser']),
      opUuid: serializer.fromJson<String>(json['opUuid']),
      opType: serializer.fromJson<String>(json['opType']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      status: serializer.fromJson<String>(json['status']),
      attempts: serializer.fromJson<int>(json['attempts']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      serverName: serializer.fromJson<String?>(json['serverName']),
      conflictJson: serializer.fromJson<String?>(json['conflictJson']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      nextAttemptAt: serializer.fromJson<DateTime?>(json['nextAttemptAt']),
      photoBytes: serializer.fromJson<Uint8List?>(json['photoBytes']),
      attachmentName: serializer.fromJson<String?>(json['attachmentName']),
      uploadedPhotoUrl: serializer.fromJson<String?>(json['uploadedPhotoUrl']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerServer': serializer.toJson<String>(ownerServer),
      'ownerUser': serializer.toJson<String>(ownerUser),
      'opUuid': serializer.toJson<String>(opUuid),
      'opType': serializer.toJson<String>(opType),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'status': serializer.toJson<String>(status),
      'attempts': serializer.toJson<int>(attempts),
      'lastError': serializer.toJson<String?>(lastError),
      'serverName': serializer.toJson<String?>(serverName),
      'conflictJson': serializer.toJson<String?>(conflictJson),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'nextAttemptAt': serializer.toJson<DateTime?>(nextAttemptAt),
      'photoBytes': serializer.toJson<Uint8List?>(photoBytes),
      'attachmentName': serializer.toJson<String?>(attachmentName),
      'uploadedPhotoUrl': serializer.toJson<String?>(uploadedPhotoUrl),
    };
  }

  SyncOutboxEntry copyWith({
    String? ownerServer,
    String? ownerUser,
    String? opUuid,
    String? opType,
    String? payloadJson,
    String? status,
    int? attempts,
    Value<String?> lastError = const Value.absent(),
    Value<String?> serverName = const Value.absent(),
    Value<String?> conflictJson = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
    Value<DateTime?> nextAttemptAt = const Value.absent(),
    Value<Uint8List?> photoBytes = const Value.absent(),
    Value<String?> attachmentName = const Value.absent(),
    Value<String?> uploadedPhotoUrl = const Value.absent(),
  }) => SyncOutboxEntry(
    ownerServer: ownerServer ?? this.ownerServer,
    ownerUser: ownerUser ?? this.ownerUser,
    opUuid: opUuid ?? this.opUuid,
    opType: opType ?? this.opType,
    payloadJson: payloadJson ?? this.payloadJson,
    status: status ?? this.status,
    attempts: attempts ?? this.attempts,
    lastError: lastError.present ? lastError.value : this.lastError,
    serverName: serverName.present ? serverName.value : this.serverName,
    conflictJson: conflictJson.present ? conflictJson.value : this.conflictJson,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    nextAttemptAt: nextAttemptAt.present
        ? nextAttemptAt.value
        : this.nextAttemptAt,
    photoBytes: photoBytes.present ? photoBytes.value : this.photoBytes,
    attachmentName: attachmentName.present
        ? attachmentName.value
        : this.attachmentName,
    uploadedPhotoUrl: uploadedPhotoUrl.present
        ? uploadedPhotoUrl.value
        : this.uploadedPhotoUrl,
  );
  SyncOutboxEntry copyWithCompanion(SyncOutboxEntriesCompanion data) {
    return SyncOutboxEntry(
      ownerServer: data.ownerServer.present
          ? data.ownerServer.value
          : this.ownerServer,
      ownerUser: data.ownerUser.present ? data.ownerUser.value : this.ownerUser,
      opUuid: data.opUuid.present ? data.opUuid.value : this.opUuid,
      opType: data.opType.present ? data.opType.value : this.opType,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      status: data.status.present ? data.status.value : this.status,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      serverName: data.serverName.present
          ? data.serverName.value
          : this.serverName,
      conflictJson: data.conflictJson.present
          ? data.conflictJson.value
          : this.conflictJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      nextAttemptAt: data.nextAttemptAt.present
          ? data.nextAttemptAt.value
          : this.nextAttemptAt,
      photoBytes: data.photoBytes.present
          ? data.photoBytes.value
          : this.photoBytes,
      attachmentName: data.attachmentName.present
          ? data.attachmentName.value
          : this.attachmentName,
      uploadedPhotoUrl: data.uploadedPhotoUrl.present
          ? data.uploadedPhotoUrl.value
          : this.uploadedPhotoUrl,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxEntry(')
          ..write('ownerServer: $ownerServer, ')
          ..write('ownerUser: $ownerUser, ')
          ..write('opUuid: $opUuid, ')
          ..write('opType: $opType, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('status: $status, ')
          ..write('attempts: $attempts, ')
          ..write('lastError: $lastError, ')
          ..write('serverName: $serverName, ')
          ..write('conflictJson: $conflictJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('photoBytes: $photoBytes, ')
          ..write('attachmentName: $attachmentName, ')
          ..write('uploadedPhotoUrl: $uploadedPhotoUrl')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    ownerServer,
    ownerUser,
    opUuid,
    opType,
    payloadJson,
    status,
    attempts,
    lastError,
    serverName,
    conflictJson,
    createdAt,
    updatedAt,
    nextAttemptAt,
    $driftBlobEquality.hash(photoBytes),
    attachmentName,
    uploadedPhotoUrl,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncOutboxEntry &&
          other.ownerServer == this.ownerServer &&
          other.ownerUser == this.ownerUser &&
          other.opUuid == this.opUuid &&
          other.opType == this.opType &&
          other.payloadJson == this.payloadJson &&
          other.status == this.status &&
          other.attempts == this.attempts &&
          other.lastError == this.lastError &&
          other.serverName == this.serverName &&
          other.conflictJson == this.conflictJson &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.nextAttemptAt == this.nextAttemptAt &&
          $driftBlobEquality.equals(other.photoBytes, this.photoBytes) &&
          other.attachmentName == this.attachmentName &&
          other.uploadedPhotoUrl == this.uploadedPhotoUrl);
}

class SyncOutboxEntriesCompanion extends UpdateCompanion<SyncOutboxEntry> {
  final Value<String> ownerServer;
  final Value<String> ownerUser;
  final Value<String> opUuid;
  final Value<String> opType;
  final Value<String> payloadJson;
  final Value<String> status;
  final Value<int> attempts;
  final Value<String?> lastError;
  final Value<String?> serverName;
  final Value<String?> conflictJson;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<DateTime?> nextAttemptAt;
  final Value<Uint8List?> photoBytes;
  final Value<String?> attachmentName;
  final Value<String?> uploadedPhotoUrl;
  final Value<int> rowid;
  const SyncOutboxEntriesCompanion({
    this.ownerServer = const Value.absent(),
    this.ownerUser = const Value.absent(),
    this.opUuid = const Value.absent(),
    this.opType = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.status = const Value.absent(),
    this.attempts = const Value.absent(),
    this.lastError = const Value.absent(),
    this.serverName = const Value.absent(),
    this.conflictJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.nextAttemptAt = const Value.absent(),
    this.photoBytes = const Value.absent(),
    this.attachmentName = const Value.absent(),
    this.uploadedPhotoUrl = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncOutboxEntriesCompanion.insert({
    this.ownerServer = const Value.absent(),
    this.ownerUser = const Value.absent(),
    required String opUuid,
    required String opType,
    required String payloadJson,
    required String status,
    required int attempts,
    this.lastError = const Value.absent(),
    this.serverName = const Value.absent(),
    this.conflictJson = const Value.absent(),
    required DateTime createdAt,
    required DateTime updatedAt,
    this.nextAttemptAt = const Value.absent(),
    this.photoBytes = const Value.absent(),
    this.attachmentName = const Value.absent(),
    this.uploadedPhotoUrl = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : opUuid = Value(opUuid),
       opType = Value(opType),
       payloadJson = Value(payloadJson),
       status = Value(status),
       attempts = Value(attempts),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<SyncOutboxEntry> custom({
    Expression<String>? ownerServer,
    Expression<String>? ownerUser,
    Expression<String>? opUuid,
    Expression<String>? opType,
    Expression<String>? payloadJson,
    Expression<String>? status,
    Expression<int>? attempts,
    Expression<String>? lastError,
    Expression<String>? serverName,
    Expression<String>? conflictJson,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<DateTime>? nextAttemptAt,
    Expression<Uint8List>? photoBytes,
    Expression<String>? attachmentName,
    Expression<String>? uploadedPhotoUrl,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerServer != null) 'owner_server': ownerServer,
      if (ownerUser != null) 'owner_user': ownerUser,
      if (opUuid != null) 'op_uuid': opUuid,
      if (opType != null) 'op_type': opType,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (status != null) 'status': status,
      if (attempts != null) 'attempts': attempts,
      if (lastError != null) 'last_error': lastError,
      if (serverName != null) 'server_name': serverName,
      if (conflictJson != null) 'conflict_json': conflictJson,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (nextAttemptAt != null) 'next_attempt_at': nextAttemptAt,
      if (photoBytes != null) 'photo_bytes': photoBytes,
      if (attachmentName != null) 'attachment_name': attachmentName,
      if (uploadedPhotoUrl != null) 'uploaded_photo_url': uploadedPhotoUrl,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncOutboxEntriesCompanion copyWith({
    Value<String>? ownerServer,
    Value<String>? ownerUser,
    Value<String>? opUuid,
    Value<String>? opType,
    Value<String>? payloadJson,
    Value<String>? status,
    Value<int>? attempts,
    Value<String?>? lastError,
    Value<String?>? serverName,
    Value<String?>? conflictJson,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<DateTime?>? nextAttemptAt,
    Value<Uint8List?>? photoBytes,
    Value<String?>? attachmentName,
    Value<String?>? uploadedPhotoUrl,
    Value<int>? rowid,
  }) {
    return SyncOutboxEntriesCompanion(
      ownerServer: ownerServer ?? this.ownerServer,
      ownerUser: ownerUser ?? this.ownerUser,
      opUuid: opUuid ?? this.opUuid,
      opType: opType ?? this.opType,
      payloadJson: payloadJson ?? this.payloadJson,
      status: status ?? this.status,
      attempts: attempts ?? this.attempts,
      lastError: lastError ?? this.lastError,
      serverName: serverName ?? this.serverName,
      conflictJson: conflictJson ?? this.conflictJson,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
      photoBytes: photoBytes ?? this.photoBytes,
      attachmentName: attachmentName ?? this.attachmentName,
      uploadedPhotoUrl: uploadedPhotoUrl ?? this.uploadedPhotoUrl,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerServer.present) {
      map['owner_server'] = Variable<String>(ownerServer.value);
    }
    if (ownerUser.present) {
      map['owner_user'] = Variable<String>(ownerUser.value);
    }
    if (opUuid.present) {
      map['op_uuid'] = Variable<String>(opUuid.value);
    }
    if (opType.present) {
      map['op_type'] = Variable<String>(opType.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (serverName.present) {
      map['server_name'] = Variable<String>(serverName.value);
    }
    if (conflictJson.present) {
      map['conflict_json'] = Variable<String>(conflictJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (nextAttemptAt.present) {
      map['next_attempt_at'] = Variable<DateTime>(nextAttemptAt.value);
    }
    if (photoBytes.present) {
      map['photo_bytes'] = Variable<Uint8List>(photoBytes.value);
    }
    if (attachmentName.present) {
      map['attachment_name'] = Variable<String>(attachmentName.value);
    }
    if (uploadedPhotoUrl.present) {
      map['uploaded_photo_url'] = Variable<String>(uploadedPhotoUrl.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxEntriesCompanion(')
          ..write('ownerServer: $ownerServer, ')
          ..write('ownerUser: $ownerUser, ')
          ..write('opUuid: $opUuid, ')
          ..write('opType: $opType, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('status: $status, ')
          ..write('attempts: $attempts, ')
          ..write('lastError: $lastError, ')
          ..write('serverName: $serverName, ')
          ..write('conflictJson: $conflictJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('nextAttemptAt: $nextAttemptAt, ')
          ..write('photoBytes: $photoBytes, ')
          ..write('attachmentName: $attachmentName, ')
          ..write('uploadedPhotoUrl: $uploadedPhotoUrl, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedOutletDetailsTable extends CachedOutletDetails
    with TableInfo<$CachedOutletDetailsTable, CachedOutletDetail> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedOutletDetailsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerServerMeta = const VerificationMeta(
    'ownerServer',
  );
  @override
  late final GeneratedColumn<String> ownerServer = GeneratedColumn<String>(
    'owner_server',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _ownerUserMeta = const VerificationMeta(
    'ownerUser',
  );
  @override
  late final GeneratedColumn<String> ownerUser = GeneratedColumn<String>(
    'owner_user',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _customerMeta = const VerificationMeta(
    'customer',
  );
  @override
  late final GeneratedColumn<String> customer = GeneratedColumn<String>(
    'customer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerServer,
    ownerUser,
    customer,
    payloadJson,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_outlet_details';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedOutletDetail> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_server')) {
      context.handle(
        _ownerServerMeta,
        ownerServer.isAcceptableOrUnknown(
          data['owner_server']!,
          _ownerServerMeta,
        ),
      );
    }
    if (data.containsKey('owner_user')) {
      context.handle(
        _ownerUserMeta,
        ownerUser.isAcceptableOrUnknown(data['owner_user']!, _ownerUserMeta),
      );
    }
    if (data.containsKey('customer')) {
      context.handle(
        _customerMeta,
        customer.isAcceptableOrUnknown(data['customer']!, _customerMeta),
      );
    } else if (isInserting) {
      context.missing(_customerMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_syncedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerServer, ownerUser, customer};
  @override
  CachedOutletDetail map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedOutletDetail(
      ownerServer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_server'],
      )!,
      ownerUser: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_user'],
      )!,
      customer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}customer'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      )!,
    );
  }

  @override
  $CachedOutletDetailsTable createAlias(String alias) {
    return $CachedOutletDetailsTable(attachedDatabase, alias);
  }
}

class CachedOutletDetail extends DataClass
    implements Insertable<CachedOutletDetail> {
  final String ownerServer;
  final String ownerUser;
  final String customer;
  final String payloadJson;
  final DateTime syncedAt;
  const CachedOutletDetail({
    required this.ownerServer,
    required this.ownerUser,
    required this.customer,
    required this.payloadJson,
    required this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_server'] = Variable<String>(ownerServer);
    map['owner_user'] = Variable<String>(ownerUser);
    map['customer'] = Variable<String>(customer);
    map['payload_json'] = Variable<String>(payloadJson);
    map['synced_at'] = Variable<DateTime>(syncedAt);
    return map;
  }

  CachedOutletDetailsCompanion toCompanion(bool nullToAbsent) {
    return CachedOutletDetailsCompanion(
      ownerServer: Value(ownerServer),
      ownerUser: Value(ownerUser),
      customer: Value(customer),
      payloadJson: Value(payloadJson),
      syncedAt: Value(syncedAt),
    );
  }

  factory CachedOutletDetail.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedOutletDetail(
      ownerServer: serializer.fromJson<String>(json['ownerServer']),
      ownerUser: serializer.fromJson<String>(json['ownerUser']),
      customer: serializer.fromJson<String>(json['customer']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      syncedAt: serializer.fromJson<DateTime>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerServer': serializer.toJson<String>(ownerServer),
      'ownerUser': serializer.toJson<String>(ownerUser),
      'customer': serializer.toJson<String>(customer),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'syncedAt': serializer.toJson<DateTime>(syncedAt),
    };
  }

  CachedOutletDetail copyWith({
    String? ownerServer,
    String? ownerUser,
    String? customer,
    String? payloadJson,
    DateTime? syncedAt,
  }) => CachedOutletDetail(
    ownerServer: ownerServer ?? this.ownerServer,
    ownerUser: ownerUser ?? this.ownerUser,
    customer: customer ?? this.customer,
    payloadJson: payloadJson ?? this.payloadJson,
    syncedAt: syncedAt ?? this.syncedAt,
  );
  CachedOutletDetail copyWithCompanion(CachedOutletDetailsCompanion data) {
    return CachedOutletDetail(
      ownerServer: data.ownerServer.present
          ? data.ownerServer.value
          : this.ownerServer,
      ownerUser: data.ownerUser.present ? data.ownerUser.value : this.ownerUser,
      customer: data.customer.present ? data.customer.value : this.customer,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedOutletDetail(')
          ..write('ownerServer: $ownerServer, ')
          ..write('ownerUser: $ownerUser, ')
          ..write('customer: $customer, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(ownerServer, ownerUser, customer, payloadJson, syncedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedOutletDetail &&
          other.ownerServer == this.ownerServer &&
          other.ownerUser == this.ownerUser &&
          other.customer == this.customer &&
          other.payloadJson == this.payloadJson &&
          other.syncedAt == this.syncedAt);
}

class CachedOutletDetailsCompanion extends UpdateCompanion<CachedOutletDetail> {
  final Value<String> ownerServer;
  final Value<String> ownerUser;
  final Value<String> customer;
  final Value<String> payloadJson;
  final Value<DateTime> syncedAt;
  final Value<int> rowid;
  const CachedOutletDetailsCompanion({
    this.ownerServer = const Value.absent(),
    this.ownerUser = const Value.absent(),
    this.customer = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedOutletDetailsCompanion.insert({
    this.ownerServer = const Value.absent(),
    this.ownerUser = const Value.absent(),
    required String customer,
    required String payloadJson,
    required DateTime syncedAt,
    this.rowid = const Value.absent(),
  }) : customer = Value(customer),
       payloadJson = Value(payloadJson),
       syncedAt = Value(syncedAt);
  static Insertable<CachedOutletDetail> custom({
    Expression<String>? ownerServer,
    Expression<String>? ownerUser,
    Expression<String>? customer,
    Expression<String>? payloadJson,
    Expression<DateTime>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerServer != null) 'owner_server': ownerServer,
      if (ownerUser != null) 'owner_user': ownerUser,
      if (customer != null) 'customer': customer,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedOutletDetailsCompanion copyWith({
    Value<String>? ownerServer,
    Value<String>? ownerUser,
    Value<String>? customer,
    Value<String>? payloadJson,
    Value<DateTime>? syncedAt,
    Value<int>? rowid,
  }) {
    return CachedOutletDetailsCompanion(
      ownerServer: ownerServer ?? this.ownerServer,
      ownerUser: ownerUser ?? this.ownerUser,
      customer: customer ?? this.customer,
      payloadJson: payloadJson ?? this.payloadJson,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerServer.present) {
      map['owner_server'] = Variable<String>(ownerServer.value);
    }
    if (ownerUser.present) {
      map['owner_user'] = Variable<String>(ownerUser.value);
    }
    if (customer.present) {
      map['customer'] = Variable<String>(customer.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedOutletDetailsCompanion(')
          ..write('ownerServer: $ownerServer, ')
          ..write('ownerUser: $ownerUser, ')
          ..write('customer: $customer, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedTodayRoutesTable extends CachedTodayRoutes
    with TableInfo<$CachedTodayRoutesTable, CachedTodayRoute> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedTodayRoutesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerServerMeta = const VerificationMeta(
    'ownerServer',
  );
  @override
  late final GeneratedColumn<String> ownerServer = GeneratedColumn<String>(
    'owner_server',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _ownerUserMeta = const VerificationMeta(
    'ownerUser',
  );
  @override
  late final GeneratedColumn<String> ownerUser = GeneratedColumn<String>(
    'owner_user',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _dateKeyMeta = const VerificationMeta(
    'dateKey',
  );
  @override
  late final GeneratedColumn<String> dateKey = GeneratedColumn<String>(
    'date_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadJsonMeta = const VerificationMeta(
    'payloadJson',
  );
  @override
  late final GeneratedColumn<String> payloadJson = GeneratedColumn<String>(
    'payload_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta(
    'syncedAt',
  );
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerServer,
    ownerUser,
    dateKey,
    payloadJson,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_today_routes';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedTodayRoute> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_server')) {
      context.handle(
        _ownerServerMeta,
        ownerServer.isAcceptableOrUnknown(
          data['owner_server']!,
          _ownerServerMeta,
        ),
      );
    }
    if (data.containsKey('owner_user')) {
      context.handle(
        _ownerUserMeta,
        ownerUser.isAcceptableOrUnknown(data['owner_user']!, _ownerUserMeta),
      );
    }
    if (data.containsKey('date_key')) {
      context.handle(
        _dateKeyMeta,
        dateKey.isAcceptableOrUnknown(data['date_key']!, _dateKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_dateKeyMeta);
    }
    if (data.containsKey('payload_json')) {
      context.handle(
        _payloadJsonMeta,
        payloadJson.isAcceptableOrUnknown(
          data['payload_json']!,
          _payloadJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_payloadJsonMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_syncedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {ownerServer, ownerUser, dateKey};
  @override
  CachedTodayRoute map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedTodayRoute(
      ownerServer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_server'],
      )!,
      ownerUser: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_user'],
      )!,
      dateKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date_key'],
      )!,
      payloadJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload_json'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      )!,
    );
  }

  @override
  $CachedTodayRoutesTable createAlias(String alias) {
    return $CachedTodayRoutesTable(attachedDatabase, alias);
  }
}

class CachedTodayRoute extends DataClass
    implements Insertable<CachedTodayRoute> {
  final String ownerServer;
  final String ownerUser;
  final String dateKey;
  final String payloadJson;
  final DateTime syncedAt;
  const CachedTodayRoute({
    required this.ownerServer,
    required this.ownerUser,
    required this.dateKey,
    required this.payloadJson,
    required this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_server'] = Variable<String>(ownerServer);
    map['owner_user'] = Variable<String>(ownerUser);
    map['date_key'] = Variable<String>(dateKey);
    map['payload_json'] = Variable<String>(payloadJson);
    map['synced_at'] = Variable<DateTime>(syncedAt);
    return map;
  }

  CachedTodayRoutesCompanion toCompanion(bool nullToAbsent) {
    return CachedTodayRoutesCompanion(
      ownerServer: Value(ownerServer),
      ownerUser: Value(ownerUser),
      dateKey: Value(dateKey),
      payloadJson: Value(payloadJson),
      syncedAt: Value(syncedAt),
    );
  }

  factory CachedTodayRoute.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedTodayRoute(
      ownerServer: serializer.fromJson<String>(json['ownerServer']),
      ownerUser: serializer.fromJson<String>(json['ownerUser']),
      dateKey: serializer.fromJson<String>(json['dateKey']),
      payloadJson: serializer.fromJson<String>(json['payloadJson']),
      syncedAt: serializer.fromJson<DateTime>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'ownerServer': serializer.toJson<String>(ownerServer),
      'ownerUser': serializer.toJson<String>(ownerUser),
      'dateKey': serializer.toJson<String>(dateKey),
      'payloadJson': serializer.toJson<String>(payloadJson),
      'syncedAt': serializer.toJson<DateTime>(syncedAt),
    };
  }

  CachedTodayRoute copyWith({
    String? ownerServer,
    String? ownerUser,
    String? dateKey,
    String? payloadJson,
    DateTime? syncedAt,
  }) => CachedTodayRoute(
    ownerServer: ownerServer ?? this.ownerServer,
    ownerUser: ownerUser ?? this.ownerUser,
    dateKey: dateKey ?? this.dateKey,
    payloadJson: payloadJson ?? this.payloadJson,
    syncedAt: syncedAt ?? this.syncedAt,
  );
  CachedTodayRoute copyWithCompanion(CachedTodayRoutesCompanion data) {
    return CachedTodayRoute(
      ownerServer: data.ownerServer.present
          ? data.ownerServer.value
          : this.ownerServer,
      ownerUser: data.ownerUser.present ? data.ownerUser.value : this.ownerUser,
      dateKey: data.dateKey.present ? data.dateKey.value : this.dateKey,
      payloadJson: data.payloadJson.present
          ? data.payloadJson.value
          : this.payloadJson,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedTodayRoute(')
          ..write('ownerServer: $ownerServer, ')
          ..write('ownerUser: $ownerUser, ')
          ..write('dateKey: $dateKey, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(ownerServer, ownerUser, dateKey, payloadJson, syncedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedTodayRoute &&
          other.ownerServer == this.ownerServer &&
          other.ownerUser == this.ownerUser &&
          other.dateKey == this.dateKey &&
          other.payloadJson == this.payloadJson &&
          other.syncedAt == this.syncedAt);
}

class CachedTodayRoutesCompanion extends UpdateCompanion<CachedTodayRoute> {
  final Value<String> ownerServer;
  final Value<String> ownerUser;
  final Value<String> dateKey;
  final Value<String> payloadJson;
  final Value<DateTime> syncedAt;
  final Value<int> rowid;
  const CachedTodayRoutesCompanion({
    this.ownerServer = const Value.absent(),
    this.ownerUser = const Value.absent(),
    this.dateKey = const Value.absent(),
    this.payloadJson = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedTodayRoutesCompanion.insert({
    this.ownerServer = const Value.absent(),
    this.ownerUser = const Value.absent(),
    required String dateKey,
    required String payloadJson,
    required DateTime syncedAt,
    this.rowid = const Value.absent(),
  }) : dateKey = Value(dateKey),
       payloadJson = Value(payloadJson),
       syncedAt = Value(syncedAt);
  static Insertable<CachedTodayRoute> custom({
    Expression<String>? ownerServer,
    Expression<String>? ownerUser,
    Expression<String>? dateKey,
    Expression<String>? payloadJson,
    Expression<DateTime>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (ownerServer != null) 'owner_server': ownerServer,
      if (ownerUser != null) 'owner_user': ownerUser,
      if (dateKey != null) 'date_key': dateKey,
      if (payloadJson != null) 'payload_json': payloadJson,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedTodayRoutesCompanion copyWith({
    Value<String>? ownerServer,
    Value<String>? ownerUser,
    Value<String>? dateKey,
    Value<String>? payloadJson,
    Value<DateTime>? syncedAt,
    Value<int>? rowid,
  }) {
    return CachedTodayRoutesCompanion(
      ownerServer: ownerServer ?? this.ownerServer,
      ownerUser: ownerUser ?? this.ownerUser,
      dateKey: dateKey ?? this.dateKey,
      payloadJson: payloadJson ?? this.payloadJson,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerServer.present) {
      map['owner_server'] = Variable<String>(ownerServer.value);
    }
    if (ownerUser.present) {
      map['owner_user'] = Variable<String>(ownerUser.value);
    }
    if (dateKey.present) {
      map['date_key'] = Variable<String>(dateKey.value);
    }
    if (payloadJson.present) {
      map['payload_json'] = Variable<String>(payloadJson.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedTodayRoutesCompanion(')
          ..write('ownerServer: $ownerServer, ')
          ..write('ownerUser: $ownerUser, ')
          ..write('dateKey: $dateKey, ')
          ..write('payloadJson: $payloadJson, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $CachedOutletsTable cachedOutlets = $CachedOutletsTable(this);
  late final $CachedVisitsTable cachedVisits = $CachedVisitsTable(this);
  late final $KvEntriesTable kvEntries = $KvEntriesTable(this);
  late final $CachedCatalogItemsTable cachedCatalogItems =
      $CachedCatalogItemsTable(this);
  late final $CachedStockSnapshotsTable cachedStockSnapshots =
      $CachedStockSnapshotsTable(this);
  late final $CachedWarehousesTable cachedWarehouses = $CachedWarehousesTable(
    this,
  );
  late final $CachedStockOffersTable cachedStockOffers =
      $CachedStockOffersTable(this);
  late final $CachedOrdersTable cachedOrders = $CachedOrdersTable(this);
  late final $SyncOutboxEntriesTable syncOutboxEntries =
      $SyncOutboxEntriesTable(this);
  late final $CachedOutletDetailsTable cachedOutletDetails =
      $CachedOutletDetailsTable(this);
  late final $CachedTodayRoutesTable cachedTodayRoutes =
      $CachedTodayRoutesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    cachedOutlets,
    cachedVisits,
    kvEntries,
    cachedCatalogItems,
    cachedStockSnapshots,
    cachedWarehouses,
    cachedStockOffers,
    cachedOrders,
    syncOutboxEntries,
    cachedOutletDetails,
    cachedTodayRoutes,
  ];
}

typedef $$CachedOutletsTableCreateCompanionBuilder =
    CachedOutletsCompanion Function({
      Value<String> ownerServer,
      Value<String> ownerUser,
      required String name,
      required String customerName,
      Value<String?> territory,
      Value<String?> mobileNo,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<String?> visitFrequency,
      Value<String?> salesPerson,
      Value<String?> image,
      Value<String?> defaultPriceList,
      Value<String?> paymentTerms,
      Value<String?> syncCycleId,
      required DateTime syncedAt,
      Value<int> rowid,
    });
typedef $$CachedOutletsTableUpdateCompanionBuilder =
    CachedOutletsCompanion Function({
      Value<String> ownerServer,
      Value<String> ownerUser,
      Value<String> name,
      Value<String> customerName,
      Value<String?> territory,
      Value<String?> mobileNo,
      Value<double?> latitude,
      Value<double?> longitude,
      Value<String?> visitFrequency,
      Value<String?> salesPerson,
      Value<String?> image,
      Value<String?> defaultPriceList,
      Value<String?> paymentTerms,
      Value<String?> syncCycleId,
      Value<DateTime> syncedAt,
      Value<int> rowid,
    });

class $$CachedOutletsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedOutletsTable> {
  $$CachedOutletsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerUser => $composableBuilder(
    column: $table.ownerUser,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get territory => $composableBuilder(
    column: $table.territory,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mobileNo => $composableBuilder(
    column: $table.mobileNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get visitFrequency => $composableBuilder(
    column: $table.visitFrequency,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get salesPerson => $composableBuilder(
    column: $table.salesPerson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get image => $composableBuilder(
    column: $table.image,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get defaultPriceList => $composableBuilder(
    column: $table.defaultPriceList,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get paymentTerms => $composableBuilder(
    column: $table.paymentTerms,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get syncCycleId => $composableBuilder(
    column: $table.syncCycleId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedOutletsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedOutletsTable> {
  $$CachedOutletsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerUser => $composableBuilder(
    column: $table.ownerUser,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get territory => $composableBuilder(
    column: $table.territory,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mobileNo => $composableBuilder(
    column: $table.mobileNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get latitude => $composableBuilder(
    column: $table.latitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get longitude => $composableBuilder(
    column: $table.longitude,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get visitFrequency => $composableBuilder(
    column: $table.visitFrequency,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get salesPerson => $composableBuilder(
    column: $table.salesPerson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get image => $composableBuilder(
    column: $table.image,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get defaultPriceList => $composableBuilder(
    column: $table.defaultPriceList,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get paymentTerms => $composableBuilder(
    column: $table.paymentTerms,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get syncCycleId => $composableBuilder(
    column: $table.syncCycleId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedOutletsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedOutletsTable> {
  $$CachedOutletsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerUser =>
      $composableBuilder(column: $table.ownerUser, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get territory =>
      $composableBuilder(column: $table.territory, builder: (column) => column);

  GeneratedColumn<String> get mobileNo =>
      $composableBuilder(column: $table.mobileNo, builder: (column) => column);

  GeneratedColumn<double> get latitude =>
      $composableBuilder(column: $table.latitude, builder: (column) => column);

  GeneratedColumn<double> get longitude =>
      $composableBuilder(column: $table.longitude, builder: (column) => column);

  GeneratedColumn<String> get visitFrequency => $composableBuilder(
    column: $table.visitFrequency,
    builder: (column) => column,
  );

  GeneratedColumn<String> get salesPerson => $composableBuilder(
    column: $table.salesPerson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get image =>
      $composableBuilder(column: $table.image, builder: (column) => column);

  GeneratedColumn<String> get defaultPriceList => $composableBuilder(
    column: $table.defaultPriceList,
    builder: (column) => column,
  );

  GeneratedColumn<String> get paymentTerms => $composableBuilder(
    column: $table.paymentTerms,
    builder: (column) => column,
  );

  GeneratedColumn<String> get syncCycleId => $composableBuilder(
    column: $table.syncCycleId,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);
}

class $$CachedOutletsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedOutletsTable,
          CachedOutlet,
          $$CachedOutletsTableFilterComposer,
          $$CachedOutletsTableOrderingComposer,
          $$CachedOutletsTableAnnotationComposer,
          $$CachedOutletsTableCreateCompanionBuilder,
          $$CachedOutletsTableUpdateCompanionBuilder,
          (
            CachedOutlet,
            BaseReferences<_$AppDatabase, $CachedOutletsTable, CachedOutlet>,
          ),
          CachedOutlet,
          PrefetchHooks Function()
        > {
  $$CachedOutletsTableTableManager(_$AppDatabase db, $CachedOutletsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedOutletsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedOutletsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedOutletsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> ownerServer = const Value.absent(),
                Value<String> ownerUser = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> customerName = const Value.absent(),
                Value<String?> territory = const Value.absent(),
                Value<String?> mobileNo = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<String?> visitFrequency = const Value.absent(),
                Value<String?> salesPerson = const Value.absent(),
                Value<String?> image = const Value.absent(),
                Value<String?> defaultPriceList = const Value.absent(),
                Value<String?> paymentTerms = const Value.absent(),
                Value<String?> syncCycleId = const Value.absent(),
                Value<DateTime> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedOutletsCompanion(
                ownerServer: ownerServer,
                ownerUser: ownerUser,
                name: name,
                customerName: customerName,
                territory: territory,
                mobileNo: mobileNo,
                latitude: latitude,
                longitude: longitude,
                visitFrequency: visitFrequency,
                salesPerson: salesPerson,
                image: image,
                defaultPriceList: defaultPriceList,
                paymentTerms: paymentTerms,
                syncCycleId: syncCycleId,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> ownerServer = const Value.absent(),
                Value<String> ownerUser = const Value.absent(),
                required String name,
                required String customerName,
                Value<String?> territory = const Value.absent(),
                Value<String?> mobileNo = const Value.absent(),
                Value<double?> latitude = const Value.absent(),
                Value<double?> longitude = const Value.absent(),
                Value<String?> visitFrequency = const Value.absent(),
                Value<String?> salesPerson = const Value.absent(),
                Value<String?> image = const Value.absent(),
                Value<String?> defaultPriceList = const Value.absent(),
                Value<String?> paymentTerms = const Value.absent(),
                Value<String?> syncCycleId = const Value.absent(),
                required DateTime syncedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedOutletsCompanion.insert(
                ownerServer: ownerServer,
                ownerUser: ownerUser,
                name: name,
                customerName: customerName,
                territory: territory,
                mobileNo: mobileNo,
                latitude: latitude,
                longitude: longitude,
                visitFrequency: visitFrequency,
                salesPerson: salesPerson,
                image: image,
                defaultPriceList: defaultPriceList,
                paymentTerms: paymentTerms,
                syncCycleId: syncCycleId,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedOutletsTable, CachedOutlet>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedOutletsTable,
                    CachedOutlet
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedOutletsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedOutletsTable,
      CachedOutlet,
      $$CachedOutletsTableFilterComposer,
      $$CachedOutletsTableOrderingComposer,
      $$CachedOutletsTableAnnotationComposer,
      $$CachedOutletsTableCreateCompanionBuilder,
      $$CachedOutletsTableUpdateCompanionBuilder,
      (
        CachedOutlet,
        BaseReferences<_$AppDatabase, $CachedOutletsTable, CachedOutlet>,
      ),
      CachedOutlet,
      PrefetchHooks Function()
    >;
typedef $$CachedVisitsTableCreateCompanionBuilder =
    CachedVisitsCompanion Function({
      Value<String> ownerServer,
      Value<String> ownerUser,
      required String name,
      Value<String?> uuid,
      Value<String?> customer,
      Value<String?> customerName,
      Value<String?> status,
      Value<DateTime?> checkinTime,
      required String payloadJson,
      required DateTime syncedAt,
      Value<int> rowid,
    });
typedef $$CachedVisitsTableUpdateCompanionBuilder =
    CachedVisitsCompanion Function({
      Value<String> ownerServer,
      Value<String> ownerUser,
      Value<String> name,
      Value<String?> uuid,
      Value<String?> customer,
      Value<String?> customerName,
      Value<String?> status,
      Value<DateTime?> checkinTime,
      Value<String> payloadJson,
      Value<DateTime> syncedAt,
      Value<int> rowid,
    });

class $$CachedVisitsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedVisitsTable> {
  $$CachedVisitsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerUser => $composableBuilder(
    column: $table.ownerUser,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uuid => $composableBuilder(
    column: $table.uuid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customer => $composableBuilder(
    column: $table.customer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get checkinTime => $composableBuilder(
    column: $table.checkinTime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedVisitsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedVisitsTable> {
  $$CachedVisitsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerUser => $composableBuilder(
    column: $table.ownerUser,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uuid => $composableBuilder(
    column: $table.uuid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customer => $composableBuilder(
    column: $table.customer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get checkinTime => $composableBuilder(
    column: $table.checkinTime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedVisitsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedVisitsTable> {
  $$CachedVisitsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerUser =>
      $composableBuilder(column: $table.ownerUser, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get uuid =>
      $composableBuilder(column: $table.uuid, builder: (column) => column);

  GeneratedColumn<String> get customer =>
      $composableBuilder(column: $table.customer, builder: (column) => column);

  GeneratedColumn<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get checkinTime => $composableBuilder(
    column: $table.checkinTime,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);
}

class $$CachedVisitsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedVisitsTable,
          CachedVisit,
          $$CachedVisitsTableFilterComposer,
          $$CachedVisitsTableOrderingComposer,
          $$CachedVisitsTableAnnotationComposer,
          $$CachedVisitsTableCreateCompanionBuilder,
          $$CachedVisitsTableUpdateCompanionBuilder,
          (
            CachedVisit,
            BaseReferences<_$AppDatabase, $CachedVisitsTable, CachedVisit>,
          ),
          CachedVisit,
          PrefetchHooks Function()
        > {
  $$CachedVisitsTableTableManager(_$AppDatabase db, $CachedVisitsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedVisitsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedVisitsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedVisitsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> ownerServer = const Value.absent(),
                Value<String> ownerUser = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> uuid = const Value.absent(),
                Value<String?> customer = const Value.absent(),
                Value<String?> customerName = const Value.absent(),
                Value<String?> status = const Value.absent(),
                Value<DateTime?> checkinTime = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<DateTime> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedVisitsCompanion(
                ownerServer: ownerServer,
                ownerUser: ownerUser,
                name: name,
                uuid: uuid,
                customer: customer,
                customerName: customerName,
                status: status,
                checkinTime: checkinTime,
                payloadJson: payloadJson,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> ownerServer = const Value.absent(),
                Value<String> ownerUser = const Value.absent(),
                required String name,
                Value<String?> uuid = const Value.absent(),
                Value<String?> customer = const Value.absent(),
                Value<String?> customerName = const Value.absent(),
                Value<String?> status = const Value.absent(),
                Value<DateTime?> checkinTime = const Value.absent(),
                required String payloadJson,
                required DateTime syncedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedVisitsCompanion.insert(
                ownerServer: ownerServer,
                ownerUser: ownerUser,
                name: name,
                uuid: uuid,
                customer: customer,
                customerName: customerName,
                status: status,
                checkinTime: checkinTime,
                payloadJson: payloadJson,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedVisitsTable, CachedVisit>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedVisitsTable,
                    CachedVisit
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedVisitsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedVisitsTable,
      CachedVisit,
      $$CachedVisitsTableFilterComposer,
      $$CachedVisitsTableOrderingComposer,
      $$CachedVisitsTableAnnotationComposer,
      $$CachedVisitsTableCreateCompanionBuilder,
      $$CachedVisitsTableUpdateCompanionBuilder,
      (
        CachedVisit,
        BaseReferences<_$AppDatabase, $CachedVisitsTable, CachedVisit>,
      ),
      CachedVisit,
      PrefetchHooks Function()
    >;
typedef $$KvEntriesTableCreateCompanionBuilder = KvEntriesCompanion Function({
  Value<String> ownerServer,
  Value<String> ownerUser,
  required String key,
  required String value,
  required DateTime updatedAt,
  Value<int> rowid,
});
typedef $$KvEntriesTableUpdateCompanionBuilder = KvEntriesCompanion Function({
  Value<String> ownerServer,
  Value<String> ownerUser,
  Value<String> key,
  Value<String> value,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

class $$KvEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $KvEntriesTable> {
  $$KvEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerUser => $composableBuilder(
    column: $table.ownerUser,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$KvEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $KvEntriesTable> {
  $$KvEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerUser => $composableBuilder(
    column: $table.ownerUser,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$KvEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $KvEntriesTable> {
  $$KvEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerUser =>
      $composableBuilder(column: $table.ownerUser, builder: (column) => column);

  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$KvEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $KvEntriesTable,
          KvEntry,
          $$KvEntriesTableFilterComposer,
          $$KvEntriesTableOrderingComposer,
          $$KvEntriesTableAnnotationComposer,
          $$KvEntriesTableCreateCompanionBuilder,
          $$KvEntriesTableUpdateCompanionBuilder,
          (KvEntry, BaseReferences<_$AppDatabase, $KvEntriesTable, KvEntry>),
          KvEntry,
          PrefetchHooks Function()
        > {
  $$KvEntriesTableTableManager(_$AppDatabase db, $KvEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$KvEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$KvEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$KvEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> ownerServer = const Value.absent(),
                Value<String> ownerUser = const Value.absent(),
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => KvEntriesCompanion(
                ownerServer: ownerServer,
                ownerUser: ownerUser,
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> ownerServer = const Value.absent(),
                Value<String> ownerUser = const Value.absent(),
                required String key,
                required String value,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => KvEntriesCompanion.insert(
                ownerServer: ownerServer,
                ownerUser: ownerUser,
                key: key,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$KvEntriesTable, KvEntry>(table),
                  BaseReferences<_$AppDatabase, $KvEntriesTable, KvEntry>(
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

typedef $$KvEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $KvEntriesTable,
      KvEntry,
      $$KvEntriesTableFilterComposer,
      $$KvEntriesTableOrderingComposer,
      $$KvEntriesTableAnnotationComposer,
      $$KvEntriesTableCreateCompanionBuilder,
      $$KvEntriesTableUpdateCompanionBuilder,
      (KvEntry, BaseReferences<_$AppDatabase, $KvEntriesTable, KvEntry>),
      KvEntry,
      PrefetchHooks Function()
    >;
typedef $$CachedCatalogItemsTableCreateCompanionBuilder =
    CachedCatalogItemsCompanion Function({
      Value<String> ownerServer,
      Value<String> ownerUser,
      required String itemCode,
      required String itemName,
      Value<String?> itemGroup,
      Value<String?> stockUom,
      Value<String?> salesUom,
      required bool isStockItem,
      Value<bool> disabled,
      required bool hasBatchNo,
      required bool hasSerialNo,
      Value<String?> image,
      required String barcodesJson,
      required String uomsJson,
      required DateTime syncedAt,
      Value<int> rowid,
    });
typedef $$CachedCatalogItemsTableUpdateCompanionBuilder =
    CachedCatalogItemsCompanion Function({
      Value<String> ownerServer,
      Value<String> ownerUser,
      Value<String> itemCode,
      Value<String> itemName,
      Value<String?> itemGroup,
      Value<String?> stockUom,
      Value<String?> salesUom,
      Value<bool> isStockItem,
      Value<bool> disabled,
      Value<bool> hasBatchNo,
      Value<bool> hasSerialNo,
      Value<String?> image,
      Value<String> barcodesJson,
      Value<String> uomsJson,
      Value<DateTime> syncedAt,
      Value<int> rowid,
    });

class $$CachedCatalogItemsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedCatalogItemsTable> {
  $$CachedCatalogItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerUser => $composableBuilder(
    column: $table.ownerUser,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemCode => $composableBuilder(
    column: $table.itemCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemName => $composableBuilder(
    column: $table.itemName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemGroup => $composableBuilder(
    column: $table.itemGroup,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get stockUom => $composableBuilder(
    column: $table.stockUom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get salesUom => $composableBuilder(
    column: $table.salesUom,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isStockItem => $composableBuilder(
    column: $table.isStockItem,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get disabled => $composableBuilder(
    column: $table.disabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasBatchNo => $composableBuilder(
    column: $table.hasBatchNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasSerialNo => $composableBuilder(
    column: $table.hasSerialNo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get image => $composableBuilder(
    column: $table.image,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get barcodesJson => $composableBuilder(
    column: $table.barcodesJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uomsJson => $composableBuilder(
    column: $table.uomsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedCatalogItemsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedCatalogItemsTable> {
  $$CachedCatalogItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerUser => $composableBuilder(
    column: $table.ownerUser,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemCode => $composableBuilder(
    column: $table.itemCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemName => $composableBuilder(
    column: $table.itemName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemGroup => $composableBuilder(
    column: $table.itemGroup,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get stockUom => $composableBuilder(
    column: $table.stockUom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get salesUom => $composableBuilder(
    column: $table.salesUom,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isStockItem => $composableBuilder(
    column: $table.isStockItem,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get disabled => $composableBuilder(
    column: $table.disabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasBatchNo => $composableBuilder(
    column: $table.hasBatchNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasSerialNo => $composableBuilder(
    column: $table.hasSerialNo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get image => $composableBuilder(
    column: $table.image,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get barcodesJson => $composableBuilder(
    column: $table.barcodesJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uomsJson => $composableBuilder(
    column: $table.uomsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedCatalogItemsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedCatalogItemsTable> {
  $$CachedCatalogItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerUser =>
      $composableBuilder(column: $table.ownerUser, builder: (column) => column);

  GeneratedColumn<String> get itemCode =>
      $composableBuilder(column: $table.itemCode, builder: (column) => column);

  GeneratedColumn<String> get itemName =>
      $composableBuilder(column: $table.itemName, builder: (column) => column);

  GeneratedColumn<String> get itemGroup =>
      $composableBuilder(column: $table.itemGroup, builder: (column) => column);

  GeneratedColumn<String> get stockUom =>
      $composableBuilder(column: $table.stockUom, builder: (column) => column);

  GeneratedColumn<String> get salesUom =>
      $composableBuilder(column: $table.salesUom, builder: (column) => column);

  GeneratedColumn<bool> get isStockItem => $composableBuilder(
    column: $table.isStockItem,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get disabled =>
      $composableBuilder(column: $table.disabled, builder: (column) => column);

  GeneratedColumn<bool> get hasBatchNo => $composableBuilder(
    column: $table.hasBatchNo,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get hasSerialNo => $composableBuilder(
    column: $table.hasSerialNo,
    builder: (column) => column,
  );

  GeneratedColumn<String> get image =>
      $composableBuilder(column: $table.image, builder: (column) => column);

  GeneratedColumn<String> get barcodesJson => $composableBuilder(
    column: $table.barcodesJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get uomsJson =>
      $composableBuilder(column: $table.uomsJson, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);
}

class $$CachedCatalogItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedCatalogItemsTable,
          CachedCatalogItem,
          $$CachedCatalogItemsTableFilterComposer,
          $$CachedCatalogItemsTableOrderingComposer,
          $$CachedCatalogItemsTableAnnotationComposer,
          $$CachedCatalogItemsTableCreateCompanionBuilder,
          $$CachedCatalogItemsTableUpdateCompanionBuilder,
          (
            CachedCatalogItem,
            BaseReferences<
              _$AppDatabase,
              $CachedCatalogItemsTable,
              CachedCatalogItem
            >,
          ),
          CachedCatalogItem,
          PrefetchHooks Function()
        > {
  $$CachedCatalogItemsTableTableManager(
    _$AppDatabase db,
    $CachedCatalogItemsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedCatalogItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedCatalogItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedCatalogItemsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> ownerServer = const Value.absent(),
                Value<String> ownerUser = const Value.absent(),
                Value<String> itemCode = const Value.absent(),
                Value<String> itemName = const Value.absent(),
                Value<String?> itemGroup = const Value.absent(),
                Value<String?> stockUom = const Value.absent(),
                Value<String?> salesUom = const Value.absent(),
                Value<bool> isStockItem = const Value.absent(),
                Value<bool> disabled = const Value.absent(),
                Value<bool> hasBatchNo = const Value.absent(),
                Value<bool> hasSerialNo = const Value.absent(),
                Value<String?> image = const Value.absent(),
                Value<String> barcodesJson = const Value.absent(),
                Value<String> uomsJson = const Value.absent(),
                Value<DateTime> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedCatalogItemsCompanion(
                ownerServer: ownerServer,
                ownerUser: ownerUser,
                itemCode: itemCode,
                itemName: itemName,
                itemGroup: itemGroup,
                stockUom: stockUom,
                salesUom: salesUom,
                isStockItem: isStockItem,
                disabled: disabled,
                hasBatchNo: hasBatchNo,
                hasSerialNo: hasSerialNo,
                image: image,
                barcodesJson: barcodesJson,
                uomsJson: uomsJson,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> ownerServer = const Value.absent(),
                Value<String> ownerUser = const Value.absent(),
                required String itemCode,
                required String itemName,
                Value<String?> itemGroup = const Value.absent(),
                Value<String?> stockUom = const Value.absent(),
                Value<String?> salesUom = const Value.absent(),
                required bool isStockItem,
                Value<bool> disabled = const Value.absent(),
                required bool hasBatchNo,
                required bool hasSerialNo,
                Value<String?> image = const Value.absent(),
                required String barcodesJson,
                required String uomsJson,
                required DateTime syncedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedCatalogItemsCompanion.insert(
                ownerServer: ownerServer,
                ownerUser: ownerUser,
                itemCode: itemCode,
                itemName: itemName,
                itemGroup: itemGroup,
                stockUom: stockUom,
                salesUom: salesUom,
                isStockItem: isStockItem,
                disabled: disabled,
                hasBatchNo: hasBatchNo,
                hasSerialNo: hasSerialNo,
                image: image,
                barcodesJson: barcodesJson,
                uomsJson: uomsJson,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedCatalogItemsTable, CachedCatalogItem>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedCatalogItemsTable,
                    CachedCatalogItem
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedCatalogItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedCatalogItemsTable,
      CachedCatalogItem,
      $$CachedCatalogItemsTableFilterComposer,
      $$CachedCatalogItemsTableOrderingComposer,
      $$CachedCatalogItemsTableAnnotationComposer,
      $$CachedCatalogItemsTableCreateCompanionBuilder,
      $$CachedCatalogItemsTableUpdateCompanionBuilder,
      (
        CachedCatalogItem,
        BaseReferences<
          _$AppDatabase,
          $CachedCatalogItemsTable,
          CachedCatalogItem
        >,
      ),
      CachedCatalogItem,
      PrefetchHooks Function()
    >;
typedef $$CachedStockSnapshotsTableCreateCompanionBuilder =
    CachedStockSnapshotsCompanion Function({
      Value<String> ownerServer,
      Value<String> ownerUser,
      required String itemCode,
      required String warehouse,
      required double actualQty,
      required double reservedQty,
      required double availableQty,
      required double projectedQty,
      required DateTime syncedAt,
      Value<int> rowid,
    });
typedef $$CachedStockSnapshotsTableUpdateCompanionBuilder =
    CachedStockSnapshotsCompanion Function({
      Value<String> ownerServer,
      Value<String> ownerUser,
      Value<String> itemCode,
      Value<String> warehouse,
      Value<double> actualQty,
      Value<double> reservedQty,
      Value<double> availableQty,
      Value<double> projectedQty,
      Value<DateTime> syncedAt,
      Value<int> rowid,
    });

class $$CachedStockSnapshotsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedStockSnapshotsTable> {
  $$CachedStockSnapshotsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerUser => $composableBuilder(
    column: $table.ownerUser,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemCode => $composableBuilder(
    column: $table.itemCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get warehouse => $composableBuilder(
    column: $table.warehouse,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get actualQty => $composableBuilder(
    column: $table.actualQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get reservedQty => $composableBuilder(
    column: $table.reservedQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get availableQty => $composableBuilder(
    column: $table.availableQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get projectedQty => $composableBuilder(
    column: $table.projectedQty,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedStockSnapshotsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedStockSnapshotsTable> {
  $$CachedStockSnapshotsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerUser => $composableBuilder(
    column: $table.ownerUser,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemCode => $composableBuilder(
    column: $table.itemCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get warehouse => $composableBuilder(
    column: $table.warehouse,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get actualQty => $composableBuilder(
    column: $table.actualQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get reservedQty => $composableBuilder(
    column: $table.reservedQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get availableQty => $composableBuilder(
    column: $table.availableQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get projectedQty => $composableBuilder(
    column: $table.projectedQty,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedStockSnapshotsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedStockSnapshotsTable> {
  $$CachedStockSnapshotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerUser =>
      $composableBuilder(column: $table.ownerUser, builder: (column) => column);

  GeneratedColumn<String> get itemCode =>
      $composableBuilder(column: $table.itemCode, builder: (column) => column);

  GeneratedColumn<String> get warehouse =>
      $composableBuilder(column: $table.warehouse, builder: (column) => column);

  GeneratedColumn<double> get actualQty =>
      $composableBuilder(column: $table.actualQty, builder: (column) => column);

  GeneratedColumn<double> get reservedQty => $composableBuilder(
    column: $table.reservedQty,
    builder: (column) => column,
  );

  GeneratedColumn<double> get availableQty => $composableBuilder(
    column: $table.availableQty,
    builder: (column) => column,
  );

  GeneratedColumn<double> get projectedQty => $composableBuilder(
    column: $table.projectedQty,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);
}

class $$CachedStockSnapshotsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedStockSnapshotsTable,
          CachedStockSnapshot,
          $$CachedStockSnapshotsTableFilterComposer,
          $$CachedStockSnapshotsTableOrderingComposer,
          $$CachedStockSnapshotsTableAnnotationComposer,
          $$CachedStockSnapshotsTableCreateCompanionBuilder,
          $$CachedStockSnapshotsTableUpdateCompanionBuilder,
          (
            CachedStockSnapshot,
            BaseReferences<
              _$AppDatabase,
              $CachedStockSnapshotsTable,
              CachedStockSnapshot
            >,
          ),
          CachedStockSnapshot,
          PrefetchHooks Function()
        > {
  $$CachedStockSnapshotsTableTableManager(
    _$AppDatabase db,
    $CachedStockSnapshotsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedStockSnapshotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedStockSnapshotsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedStockSnapshotsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> ownerServer = const Value.absent(),
                Value<String> ownerUser = const Value.absent(),
                Value<String> itemCode = const Value.absent(),
                Value<String> warehouse = const Value.absent(),
                Value<double> actualQty = const Value.absent(),
                Value<double> reservedQty = const Value.absent(),
                Value<double> availableQty = const Value.absent(),
                Value<double> projectedQty = const Value.absent(),
                Value<DateTime> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedStockSnapshotsCompanion(
                ownerServer: ownerServer,
                ownerUser: ownerUser,
                itemCode: itemCode,
                warehouse: warehouse,
                actualQty: actualQty,
                reservedQty: reservedQty,
                availableQty: availableQty,
                projectedQty: projectedQty,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> ownerServer = const Value.absent(),
                Value<String> ownerUser = const Value.absent(),
                required String itemCode,
                required String warehouse,
                required double actualQty,
                required double reservedQty,
                required double availableQty,
                required double projectedQty,
                required DateTime syncedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedStockSnapshotsCompanion.insert(
                ownerServer: ownerServer,
                ownerUser: ownerUser,
                itemCode: itemCode,
                warehouse: warehouse,
                actualQty: actualQty,
                reservedQty: reservedQty,
                availableQty: availableQty,
                projectedQty: projectedQty,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedStockSnapshotsTable, CachedStockSnapshot>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedStockSnapshotsTable,
                    CachedStockSnapshot
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedStockSnapshotsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedStockSnapshotsTable,
      CachedStockSnapshot,
      $$CachedStockSnapshotsTableFilterComposer,
      $$CachedStockSnapshotsTableOrderingComposer,
      $$CachedStockSnapshotsTableAnnotationComposer,
      $$CachedStockSnapshotsTableCreateCompanionBuilder,
      $$CachedStockSnapshotsTableUpdateCompanionBuilder,
      (
        CachedStockSnapshot,
        BaseReferences<
          _$AppDatabase,
          $CachedStockSnapshotsTable,
          CachedStockSnapshot
        >,
      ),
      CachedStockSnapshot,
      PrefetchHooks Function()
    >;
typedef $$CachedWarehousesTableCreateCompanionBuilder =
    CachedWarehousesCompanion Function({
      Value<String> ownerServer,
      Value<String> ownerUser,
      required String name,
      required String warehouseName,
      Value<String?> company,
      required bool isVehicle,
      required DateTime syncedAt,
      Value<int> rowid,
    });
typedef $$CachedWarehousesTableUpdateCompanionBuilder =
    CachedWarehousesCompanion Function({
      Value<String> ownerServer,
      Value<String> ownerUser,
      Value<String> name,
      Value<String> warehouseName,
      Value<String?> company,
      Value<bool> isVehicle,
      Value<DateTime> syncedAt,
      Value<int> rowid,
    });

class $$CachedWarehousesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedWarehousesTable> {
  $$CachedWarehousesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerUser => $composableBuilder(
    column: $table.ownerUser,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get warehouseName => $composableBuilder(
    column: $table.warehouseName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get company => $composableBuilder(
    column: $table.company,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isVehicle => $composableBuilder(
    column: $table.isVehicle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedWarehousesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedWarehousesTable> {
  $$CachedWarehousesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerUser => $composableBuilder(
    column: $table.ownerUser,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get warehouseName => $composableBuilder(
    column: $table.warehouseName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get company => $composableBuilder(
    column: $table.company,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isVehicle => $composableBuilder(
    column: $table.isVehicle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedWarehousesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedWarehousesTable> {
  $$CachedWarehousesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerUser =>
      $composableBuilder(column: $table.ownerUser, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get warehouseName => $composableBuilder(
    column: $table.warehouseName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get company =>
      $composableBuilder(column: $table.company, builder: (column) => column);

  GeneratedColumn<bool> get isVehicle =>
      $composableBuilder(column: $table.isVehicle, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);
}

class $$CachedWarehousesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedWarehousesTable,
          CachedWarehouse,
          $$CachedWarehousesTableFilterComposer,
          $$CachedWarehousesTableOrderingComposer,
          $$CachedWarehousesTableAnnotationComposer,
          $$CachedWarehousesTableCreateCompanionBuilder,
          $$CachedWarehousesTableUpdateCompanionBuilder,
          (
            CachedWarehouse,
            BaseReferences<
              _$AppDatabase,
              $CachedWarehousesTable,
              CachedWarehouse
            >,
          ),
          CachedWarehouse,
          PrefetchHooks Function()
        > {
  $$CachedWarehousesTableTableManager(
    _$AppDatabase db,
    $CachedWarehousesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedWarehousesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedWarehousesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedWarehousesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> ownerServer = const Value.absent(),
                Value<String> ownerUser = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> warehouseName = const Value.absent(),
                Value<String?> company = const Value.absent(),
                Value<bool> isVehicle = const Value.absent(),
                Value<DateTime> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedWarehousesCompanion(
                ownerServer: ownerServer,
                ownerUser: ownerUser,
                name: name,
                warehouseName: warehouseName,
                company: company,
                isVehicle: isVehicle,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> ownerServer = const Value.absent(),
                Value<String> ownerUser = const Value.absent(),
                required String name,
                required String warehouseName,
                Value<String?> company = const Value.absent(),
                required bool isVehicle,
                required DateTime syncedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedWarehousesCompanion.insert(
                ownerServer: ownerServer,
                ownerUser: ownerUser,
                name: name,
                warehouseName: warehouseName,
                company: company,
                isVehicle: isVehicle,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedWarehousesTable, CachedWarehouse>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedWarehousesTable,
                    CachedWarehouse
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedWarehousesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedWarehousesTable,
      CachedWarehouse,
      $$CachedWarehousesTableFilterComposer,
      $$CachedWarehousesTableOrderingComposer,
      $$CachedWarehousesTableAnnotationComposer,
      $$CachedWarehousesTableCreateCompanionBuilder,
      $$CachedWarehousesTableUpdateCompanionBuilder,
      (
        CachedWarehouse,
        BaseReferences<_$AppDatabase, $CachedWarehousesTable, CachedWarehouse>,
      ),
      CachedWarehouse,
      PrefetchHooks Function()
    >;
typedef $$CachedStockOffersTableCreateCompanionBuilder =
    CachedStockOffersCompanion Function({
      Value<String> ownerServer,
      Value<String> ownerUser,
      required String customer,
      required String itemCode,
      required String searchText,
      required String barcodeText,
      required String payloadJson,
      required DateTime syncedAt,
      Value<int> rowid,
    });
typedef $$CachedStockOffersTableUpdateCompanionBuilder =
    CachedStockOffersCompanion Function({
      Value<String> ownerServer,
      Value<String> ownerUser,
      Value<String> customer,
      Value<String> itemCode,
      Value<String> searchText,
      Value<String> barcodeText,
      Value<String> payloadJson,
      Value<DateTime> syncedAt,
      Value<int> rowid,
    });

class $$CachedStockOffersTableFilterComposer
    extends Composer<_$AppDatabase, $CachedStockOffersTable> {
  $$CachedStockOffersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerUser => $composableBuilder(
    column: $table.ownerUser,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customer => $composableBuilder(
    column: $table.customer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get itemCode => $composableBuilder(
    column: $table.itemCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get barcodeText => $composableBuilder(
    column: $table.barcodeText,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedStockOffersTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedStockOffersTable> {
  $$CachedStockOffersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerUser => $composableBuilder(
    column: $table.ownerUser,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customer => $composableBuilder(
    column: $table.customer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get itemCode => $composableBuilder(
    column: $table.itemCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get barcodeText => $composableBuilder(
    column: $table.barcodeText,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedStockOffersTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedStockOffersTable> {
  $$CachedStockOffersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerUser =>
      $composableBuilder(column: $table.ownerUser, builder: (column) => column);

  GeneratedColumn<String> get customer =>
      $composableBuilder(column: $table.customer, builder: (column) => column);

  GeneratedColumn<String> get itemCode =>
      $composableBuilder(column: $table.itemCode, builder: (column) => column);

  GeneratedColumn<String> get searchText => $composableBuilder(
    column: $table.searchText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get barcodeText => $composableBuilder(
    column: $table.barcodeText,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);
}

class $$CachedStockOffersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedStockOffersTable,
          CachedStockOffer,
          $$CachedStockOffersTableFilterComposer,
          $$CachedStockOffersTableOrderingComposer,
          $$CachedStockOffersTableAnnotationComposer,
          $$CachedStockOffersTableCreateCompanionBuilder,
          $$CachedStockOffersTableUpdateCompanionBuilder,
          (
            CachedStockOffer,
            BaseReferences<
              _$AppDatabase,
              $CachedStockOffersTable,
              CachedStockOffer
            >,
          ),
          CachedStockOffer,
          PrefetchHooks Function()
        > {
  $$CachedStockOffersTableTableManager(
    _$AppDatabase db,
    $CachedStockOffersTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedStockOffersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedStockOffersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedStockOffersTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> ownerServer = const Value.absent(),
                Value<String> ownerUser = const Value.absent(),
                Value<String> customer = const Value.absent(),
                Value<String> itemCode = const Value.absent(),
                Value<String> searchText = const Value.absent(),
                Value<String> barcodeText = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<DateTime> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedStockOffersCompanion(
                ownerServer: ownerServer,
                ownerUser: ownerUser,
                customer: customer,
                itemCode: itemCode,
                searchText: searchText,
                barcodeText: barcodeText,
                payloadJson: payloadJson,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> ownerServer = const Value.absent(),
                Value<String> ownerUser = const Value.absent(),
                required String customer,
                required String itemCode,
                required String searchText,
                required String barcodeText,
                required String payloadJson,
                required DateTime syncedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedStockOffersCompanion.insert(
                ownerServer: ownerServer,
                ownerUser: ownerUser,
                customer: customer,
                itemCode: itemCode,
                searchText: searchText,
                barcodeText: barcodeText,
                payloadJson: payloadJson,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedStockOffersTable, CachedStockOffer>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedStockOffersTable,
                    CachedStockOffer
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedStockOffersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedStockOffersTable,
      CachedStockOffer,
      $$CachedStockOffersTableFilterComposer,
      $$CachedStockOffersTableOrderingComposer,
      $$CachedStockOffersTableAnnotationComposer,
      $$CachedStockOffersTableCreateCompanionBuilder,
      $$CachedStockOffersTableUpdateCompanionBuilder,
      (
        CachedStockOffer,
        BaseReferences<
          _$AppDatabase,
          $CachedStockOffersTable,
          CachedStockOffer
        >,
      ),
      CachedStockOffer,
      PrefetchHooks Function()
    >;
typedef $$CachedOrdersTableCreateCompanionBuilder =
    CachedOrdersCompanion Function({
      Value<String> ownerServer,
      Value<String> ownerUser,
      required String name,
      Value<String?> uuid,
      Value<String?> customer,
      Value<String?> customerName,
      Value<String?> status,
      Value<String?> workflowState,
      required int docstatus,
      required double grandTotal,
      Value<DateTime?> transactionDate,
      required String payloadJson,
      required DateTime syncedAt,
      Value<int> rowid,
    });
typedef $$CachedOrdersTableUpdateCompanionBuilder =
    CachedOrdersCompanion Function({
      Value<String> ownerServer,
      Value<String> ownerUser,
      Value<String> name,
      Value<String?> uuid,
      Value<String?> customer,
      Value<String?> customerName,
      Value<String?> status,
      Value<String?> workflowState,
      Value<int> docstatus,
      Value<double> grandTotal,
      Value<DateTime?> transactionDate,
      Value<String> payloadJson,
      Value<DateTime> syncedAt,
      Value<int> rowid,
    });

class $$CachedOrdersTableFilterComposer
    extends Composer<_$AppDatabase, $CachedOrdersTable> {
  $$CachedOrdersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerUser => $composableBuilder(
    column: $table.ownerUser,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uuid => $composableBuilder(
    column: $table.uuid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customer => $composableBuilder(
    column: $table.customer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get workflowState => $composableBuilder(
    column: $table.workflowState,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get docstatus => $composableBuilder(
    column: $table.docstatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get grandTotal => $composableBuilder(
    column: $table.grandTotal,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get transactionDate => $composableBuilder(
    column: $table.transactionDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedOrdersTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedOrdersTable> {
  $$CachedOrdersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerUser => $composableBuilder(
    column: $table.ownerUser,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uuid => $composableBuilder(
    column: $table.uuid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customer => $composableBuilder(
    column: $table.customer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get workflowState => $composableBuilder(
    column: $table.workflowState,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get docstatus => $composableBuilder(
    column: $table.docstatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get grandTotal => $composableBuilder(
    column: $table.grandTotal,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get transactionDate => $composableBuilder(
    column: $table.transactionDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedOrdersTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedOrdersTable> {
  $$CachedOrdersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerUser =>
      $composableBuilder(column: $table.ownerUser, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get uuid =>
      $composableBuilder(column: $table.uuid, builder: (column) => column);

  GeneratedColumn<String> get customer =>
      $composableBuilder(column: $table.customer, builder: (column) => column);

  GeneratedColumn<String> get customerName => $composableBuilder(
    column: $table.customerName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get workflowState => $composableBuilder(
    column: $table.workflowState,
    builder: (column) => column,
  );

  GeneratedColumn<int> get docstatus =>
      $composableBuilder(column: $table.docstatus, builder: (column) => column);

  GeneratedColumn<double> get grandTotal => $composableBuilder(
    column: $table.grandTotal,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get transactionDate => $composableBuilder(
    column: $table.transactionDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);
}

class $$CachedOrdersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedOrdersTable,
          CachedOrder,
          $$CachedOrdersTableFilterComposer,
          $$CachedOrdersTableOrderingComposer,
          $$CachedOrdersTableAnnotationComposer,
          $$CachedOrdersTableCreateCompanionBuilder,
          $$CachedOrdersTableUpdateCompanionBuilder,
          (
            CachedOrder,
            BaseReferences<_$AppDatabase, $CachedOrdersTable, CachedOrder>,
          ),
          CachedOrder,
          PrefetchHooks Function()
        > {
  $$CachedOrdersTableTableManager(_$AppDatabase db, $CachedOrdersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedOrdersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedOrdersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedOrdersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> ownerServer = const Value.absent(),
                Value<String> ownerUser = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> uuid = const Value.absent(),
                Value<String?> customer = const Value.absent(),
                Value<String?> customerName = const Value.absent(),
                Value<String?> status = const Value.absent(),
                Value<String?> workflowState = const Value.absent(),
                Value<int> docstatus = const Value.absent(),
                Value<double> grandTotal = const Value.absent(),
                Value<DateTime?> transactionDate = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<DateTime> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedOrdersCompanion(
                ownerServer: ownerServer,
                ownerUser: ownerUser,
                name: name,
                uuid: uuid,
                customer: customer,
                customerName: customerName,
                status: status,
                workflowState: workflowState,
                docstatus: docstatus,
                grandTotal: grandTotal,
                transactionDate: transactionDate,
                payloadJson: payloadJson,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> ownerServer = const Value.absent(),
                Value<String> ownerUser = const Value.absent(),
                required String name,
                Value<String?> uuid = const Value.absent(),
                Value<String?> customer = const Value.absent(),
                Value<String?> customerName = const Value.absent(),
                Value<String?> status = const Value.absent(),
                Value<String?> workflowState = const Value.absent(),
                required int docstatus,
                required double grandTotal,
                Value<DateTime?> transactionDate = const Value.absent(),
                required String payloadJson,
                required DateTime syncedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedOrdersCompanion.insert(
                ownerServer: ownerServer,
                ownerUser: ownerUser,
                name: name,
                uuid: uuid,
                customer: customer,
                customerName: customerName,
                status: status,
                workflowState: workflowState,
                docstatus: docstatus,
                grandTotal: grandTotal,
                transactionDate: transactionDate,
                payloadJson: payloadJson,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedOrdersTable, CachedOrder>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedOrdersTable,
                    CachedOrder
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedOrdersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedOrdersTable,
      CachedOrder,
      $$CachedOrdersTableFilterComposer,
      $$CachedOrdersTableOrderingComposer,
      $$CachedOrdersTableAnnotationComposer,
      $$CachedOrdersTableCreateCompanionBuilder,
      $$CachedOrdersTableUpdateCompanionBuilder,
      (
        CachedOrder,
        BaseReferences<_$AppDatabase, $CachedOrdersTable, CachedOrder>,
      ),
      CachedOrder,
      PrefetchHooks Function()
    >;
typedef $$SyncOutboxEntriesTableCreateCompanionBuilder =
    SyncOutboxEntriesCompanion Function({
      Value<String> ownerServer,
      Value<String> ownerUser,
      required String opUuid,
      required String opType,
      required String payloadJson,
      required String status,
      required int attempts,
      Value<String?> lastError,
      Value<String?> serverName,
      Value<String?> conflictJson,
      required DateTime createdAt,
      required DateTime updatedAt,
      Value<DateTime?> nextAttemptAt,
      Value<Uint8List?> photoBytes,
      Value<String?> attachmentName,
      Value<String?> uploadedPhotoUrl,
      Value<int> rowid,
    });
typedef $$SyncOutboxEntriesTableUpdateCompanionBuilder =
    SyncOutboxEntriesCompanion Function({
      Value<String> ownerServer,
      Value<String> ownerUser,
      Value<String> opUuid,
      Value<String> opType,
      Value<String> payloadJson,
      Value<String> status,
      Value<int> attempts,
      Value<String?> lastError,
      Value<String?> serverName,
      Value<String?> conflictJson,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<DateTime?> nextAttemptAt,
      Value<Uint8List?> photoBytes,
      Value<String?> attachmentName,
      Value<String?> uploadedPhotoUrl,
      Value<int> rowid,
    });

class $$SyncOutboxEntriesTableFilterComposer
    extends Composer<_$AppDatabase, $SyncOutboxEntriesTable> {
  $$SyncOutboxEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerUser => $composableBuilder(
    column: $table.ownerUser,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get opUuid => $composableBuilder(
    column: $table.opUuid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get opType => $composableBuilder(
    column: $table.opType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverName => $composableBuilder(
    column: $table.serverName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get conflictJson => $composableBuilder(
    column: $table.conflictJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get photoBytes => $composableBuilder(
    column: $table.photoBytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get attachmentName => $composableBuilder(
    column: $table.attachmentName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uploadedPhotoUrl => $composableBuilder(
    column: $table.uploadedPhotoUrl,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SyncOutboxEntriesTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncOutboxEntriesTable> {
  $$SyncOutboxEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerUser => $composableBuilder(
    column: $table.ownerUser,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get opUuid => $composableBuilder(
    column: $table.opUuid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get opType => $composableBuilder(
    column: $table.opType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverName => $composableBuilder(
    column: $table.serverName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get conflictJson => $composableBuilder(
    column: $table.conflictJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get photoBytes => $composableBuilder(
    column: $table.photoBytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attachmentName => $composableBuilder(
    column: $table.attachmentName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uploadedPhotoUrl => $composableBuilder(
    column: $table.uploadedPhotoUrl,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SyncOutboxEntriesTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncOutboxEntriesTable> {
  $$SyncOutboxEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerUser =>
      $composableBuilder(column: $table.ownerUser, builder: (column) => column);

  GeneratedColumn<String> get opUuid =>
      $composableBuilder(column: $table.opUuid, builder: (column) => column);

  GeneratedColumn<String> get opType =>
      $composableBuilder(column: $table.opType, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<String> get serverName => $composableBuilder(
    column: $table.serverName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get conflictJson => $composableBuilder(
    column: $table.conflictJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get nextAttemptAt => $composableBuilder(
    column: $table.nextAttemptAt,
    builder: (column) => column,
  );

  GeneratedColumn<Uint8List> get photoBytes => $composableBuilder(
    column: $table.photoBytes,
    builder: (column) => column,
  );

  GeneratedColumn<String> get attachmentName => $composableBuilder(
    column: $table.attachmentName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get uploadedPhotoUrl => $composableBuilder(
    column: $table.uploadedPhotoUrl,
    builder: (column) => column,
  );
}

class $$SyncOutboxEntriesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncOutboxEntriesTable,
          SyncOutboxEntry,
          $$SyncOutboxEntriesTableFilterComposer,
          $$SyncOutboxEntriesTableOrderingComposer,
          $$SyncOutboxEntriesTableAnnotationComposer,
          $$SyncOutboxEntriesTableCreateCompanionBuilder,
          $$SyncOutboxEntriesTableUpdateCompanionBuilder,
          (
            SyncOutboxEntry,
            BaseReferences<
              _$AppDatabase,
              $SyncOutboxEntriesTable,
              SyncOutboxEntry
            >,
          ),
          SyncOutboxEntry,
          PrefetchHooks Function()
        > {
  $$SyncOutboxEntriesTableTableManager(
    _$AppDatabase db,
    $SyncOutboxEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncOutboxEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncOutboxEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncOutboxEntriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> ownerServer = const Value.absent(),
                Value<String> ownerUser = const Value.absent(),
                Value<String> opUuid = const Value.absent(),
                Value<String> opType = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<String?> serverName = const Value.absent(),
                Value<String?> conflictJson = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<DateTime?> nextAttemptAt = const Value.absent(),
                Value<Uint8List?> photoBytes = const Value.absent(),
                Value<String?> attachmentName = const Value.absent(),
                Value<String?> uploadedPhotoUrl = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncOutboxEntriesCompanion(
                ownerServer: ownerServer,
                ownerUser: ownerUser,
                opUuid: opUuid,
                opType: opType,
                payloadJson: payloadJson,
                status: status,
                attempts: attempts,
                lastError: lastError,
                serverName: serverName,
                conflictJson: conflictJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
                nextAttemptAt: nextAttemptAt,
                photoBytes: photoBytes,
                attachmentName: attachmentName,
                uploadedPhotoUrl: uploadedPhotoUrl,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> ownerServer = const Value.absent(),
                Value<String> ownerUser = const Value.absent(),
                required String opUuid,
                required String opType,
                required String payloadJson,
                required String status,
                required int attempts,
                Value<String?> lastError = const Value.absent(),
                Value<String?> serverName = const Value.absent(),
                Value<String?> conflictJson = const Value.absent(),
                required DateTime createdAt,
                required DateTime updatedAt,
                Value<DateTime?> nextAttemptAt = const Value.absent(),
                Value<Uint8List?> photoBytes = const Value.absent(),
                Value<String?> attachmentName = const Value.absent(),
                Value<String?> uploadedPhotoUrl = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncOutboxEntriesCompanion.insert(
                ownerServer: ownerServer,
                ownerUser: ownerUser,
                opUuid: opUuid,
                opType: opType,
                payloadJson: payloadJson,
                status: status,
                attempts: attempts,
                lastError: lastError,
                serverName: serverName,
                conflictJson: conflictJson,
                createdAt: createdAt,
                updatedAt: updatedAt,
                nextAttemptAt: nextAttemptAt,
                photoBytes: photoBytes,
                attachmentName: attachmentName,
                uploadedPhotoUrl: uploadedPhotoUrl,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncOutboxEntriesTable, SyncOutboxEntry>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $SyncOutboxEntriesTable,
                    SyncOutboxEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncOutboxEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncOutboxEntriesTable,
      SyncOutboxEntry,
      $$SyncOutboxEntriesTableFilterComposer,
      $$SyncOutboxEntriesTableOrderingComposer,
      $$SyncOutboxEntriesTableAnnotationComposer,
      $$SyncOutboxEntriesTableCreateCompanionBuilder,
      $$SyncOutboxEntriesTableUpdateCompanionBuilder,
      (
        SyncOutboxEntry,
        BaseReferences<_$AppDatabase, $SyncOutboxEntriesTable, SyncOutboxEntry>,
      ),
      SyncOutboxEntry,
      PrefetchHooks Function()
    >;
typedef $$CachedOutletDetailsTableCreateCompanionBuilder =
    CachedOutletDetailsCompanion Function({
      Value<String> ownerServer,
      Value<String> ownerUser,
      required String customer,
      required String payloadJson,
      required DateTime syncedAt,
      Value<int> rowid,
    });
typedef $$CachedOutletDetailsTableUpdateCompanionBuilder =
    CachedOutletDetailsCompanion Function({
      Value<String> ownerServer,
      Value<String> ownerUser,
      Value<String> customer,
      Value<String> payloadJson,
      Value<DateTime> syncedAt,
      Value<int> rowid,
    });

class $$CachedOutletDetailsTableFilterComposer
    extends Composer<_$AppDatabase, $CachedOutletDetailsTable> {
  $$CachedOutletDetailsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerUser => $composableBuilder(
    column: $table.ownerUser,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get customer => $composableBuilder(
    column: $table.customer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedOutletDetailsTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedOutletDetailsTable> {
  $$CachedOutletDetailsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerUser => $composableBuilder(
    column: $table.ownerUser,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get customer => $composableBuilder(
    column: $table.customer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedOutletDetailsTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedOutletDetailsTable> {
  $$CachedOutletDetailsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerUser =>
      $composableBuilder(column: $table.ownerUser, builder: (column) => column);

  GeneratedColumn<String> get customer =>
      $composableBuilder(column: $table.customer, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);
}

class $$CachedOutletDetailsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedOutletDetailsTable,
          CachedOutletDetail,
          $$CachedOutletDetailsTableFilterComposer,
          $$CachedOutletDetailsTableOrderingComposer,
          $$CachedOutletDetailsTableAnnotationComposer,
          $$CachedOutletDetailsTableCreateCompanionBuilder,
          $$CachedOutletDetailsTableUpdateCompanionBuilder,
          (
            CachedOutletDetail,
            BaseReferences<
              _$AppDatabase,
              $CachedOutletDetailsTable,
              CachedOutletDetail
            >,
          ),
          CachedOutletDetail,
          PrefetchHooks Function()
        > {
  $$CachedOutletDetailsTableTableManager(
    _$AppDatabase db,
    $CachedOutletDetailsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedOutletDetailsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedOutletDetailsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$CachedOutletDetailsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> ownerServer = const Value.absent(),
                Value<String> ownerUser = const Value.absent(),
                Value<String> customer = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<DateTime> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedOutletDetailsCompanion(
                ownerServer: ownerServer,
                ownerUser: ownerUser,
                customer: customer,
                payloadJson: payloadJson,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> ownerServer = const Value.absent(),
                Value<String> ownerUser = const Value.absent(),
                required String customer,
                required String payloadJson,
                required DateTime syncedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedOutletDetailsCompanion.insert(
                ownerServer: ownerServer,
                ownerUser: ownerUser,
                customer: customer,
                payloadJson: payloadJson,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedOutletDetailsTable, CachedOutletDetail>(
                    table,
                  ),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedOutletDetailsTable,
                    CachedOutletDetail
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedOutletDetailsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedOutletDetailsTable,
      CachedOutletDetail,
      $$CachedOutletDetailsTableFilterComposer,
      $$CachedOutletDetailsTableOrderingComposer,
      $$CachedOutletDetailsTableAnnotationComposer,
      $$CachedOutletDetailsTableCreateCompanionBuilder,
      $$CachedOutletDetailsTableUpdateCompanionBuilder,
      (
        CachedOutletDetail,
        BaseReferences<
          _$AppDatabase,
          $CachedOutletDetailsTable,
          CachedOutletDetail
        >,
      ),
      CachedOutletDetail,
      PrefetchHooks Function()
    >;
typedef $$CachedTodayRoutesTableCreateCompanionBuilder =
    CachedTodayRoutesCompanion Function({
      Value<String> ownerServer,
      Value<String> ownerUser,
      required String dateKey,
      required String payloadJson,
      required DateTime syncedAt,
      Value<int> rowid,
    });
typedef $$CachedTodayRoutesTableUpdateCompanionBuilder =
    CachedTodayRoutesCompanion Function({
      Value<String> ownerServer,
      Value<String> ownerUser,
      Value<String> dateKey,
      Value<String> payloadJson,
      Value<DateTime> syncedAt,
      Value<int> rowid,
    });

class $$CachedTodayRoutesTableFilterComposer
    extends Composer<_$AppDatabase, $CachedTodayRoutesTable> {
  $$CachedTodayRoutesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerUser => $composableBuilder(
    column: $table.ownerUser,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get dateKey => $composableBuilder(
    column: $table.dateKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedTodayRoutesTableOrderingComposer
    extends Composer<_$AppDatabase, $CachedTodayRoutesTable> {
  $$CachedTodayRoutesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerUser => $composableBuilder(
    column: $table.ownerUser,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get dateKey => $composableBuilder(
    column: $table.dateKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get syncedAt => $composableBuilder(
    column: $table.syncedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedTodayRoutesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CachedTodayRoutesTable> {
  $$CachedTodayRoutesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerServer => $composableBuilder(
    column: $table.ownerServer,
    builder: (column) => column,
  );

  GeneratedColumn<String> get ownerUser =>
      $composableBuilder(column: $table.ownerUser, builder: (column) => column);

  GeneratedColumn<String> get dateKey =>
      $composableBuilder(column: $table.dateKey, builder: (column) => column);

  GeneratedColumn<String> get payloadJson => $composableBuilder(
    column: $table.payloadJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);
}

class $$CachedTodayRoutesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CachedTodayRoutesTable,
          CachedTodayRoute,
          $$CachedTodayRoutesTableFilterComposer,
          $$CachedTodayRoutesTableOrderingComposer,
          $$CachedTodayRoutesTableAnnotationComposer,
          $$CachedTodayRoutesTableCreateCompanionBuilder,
          $$CachedTodayRoutesTableUpdateCompanionBuilder,
          (
            CachedTodayRoute,
            BaseReferences<
              _$AppDatabase,
              $CachedTodayRoutesTable,
              CachedTodayRoute
            >,
          ),
          CachedTodayRoute,
          PrefetchHooks Function()
        > {
  $$CachedTodayRoutesTableTableManager(
    _$AppDatabase db,
    $CachedTodayRoutesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedTodayRoutesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedTodayRoutesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedTodayRoutesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> ownerServer = const Value.absent(),
                Value<String> ownerUser = const Value.absent(),
                Value<String> dateKey = const Value.absent(),
                Value<String> payloadJson = const Value.absent(),
                Value<DateTime> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedTodayRoutesCompanion(
                ownerServer: ownerServer,
                ownerUser: ownerUser,
                dateKey: dateKey,
                payloadJson: payloadJson,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                Value<String> ownerServer = const Value.absent(),
                Value<String> ownerUser = const Value.absent(),
                required String dateKey,
                required String payloadJson,
                required DateTime syncedAt,
                Value<int> rowid = const Value.absent(),
              }) => CachedTodayRoutesCompanion.insert(
                ownerServer: ownerServer,
                ownerUser: ownerUser,
                dateKey: dateKey,
                payloadJson: payloadJson,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CachedTodayRoutesTable, CachedTodayRoute>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $CachedTodayRoutesTable,
                    CachedTodayRoute
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedTodayRoutesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CachedTodayRoutesTable,
      CachedTodayRoute,
      $$CachedTodayRoutesTableFilterComposer,
      $$CachedTodayRoutesTableOrderingComposer,
      $$CachedTodayRoutesTableAnnotationComposer,
      $$CachedTodayRoutesTableCreateCompanionBuilder,
      $$CachedTodayRoutesTableUpdateCompanionBuilder,
      (
        CachedTodayRoute,
        BaseReferences<
          _$AppDatabase,
          $CachedTodayRoutesTable,
          CachedTodayRoute
        >,
      ),
      CachedTodayRoute,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$CachedOutletsTableTableManager get cachedOutlets =>
      $$CachedOutletsTableTableManager(_db, _db.cachedOutlets);
  $$CachedVisitsTableTableManager get cachedVisits =>
      $$CachedVisitsTableTableManager(_db, _db.cachedVisits);
  $$KvEntriesTableTableManager get kvEntries =>
      $$KvEntriesTableTableManager(_db, _db.kvEntries);
  $$CachedCatalogItemsTableTableManager get cachedCatalogItems =>
      $$CachedCatalogItemsTableTableManager(_db, _db.cachedCatalogItems);
  $$CachedStockSnapshotsTableTableManager get cachedStockSnapshots =>
      $$CachedStockSnapshotsTableTableManager(_db, _db.cachedStockSnapshots);
  $$CachedWarehousesTableTableManager get cachedWarehouses =>
      $$CachedWarehousesTableTableManager(_db, _db.cachedWarehouses);
  $$CachedStockOffersTableTableManager get cachedStockOffers =>
      $$CachedStockOffersTableTableManager(_db, _db.cachedStockOffers);
  $$CachedOrdersTableTableManager get cachedOrders =>
      $$CachedOrdersTableTableManager(_db, _db.cachedOrders);
  $$SyncOutboxEntriesTableTableManager get syncOutboxEntries =>
      $$SyncOutboxEntriesTableTableManager(_db, _db.syncOutboxEntries);
  $$CachedOutletDetailsTableTableManager get cachedOutletDetails =>
      $$CachedOutletDetailsTableTableManager(_db, _db.cachedOutletDetails);
  $$CachedTodayRoutesTableTableManager get cachedTodayRoutes =>
      $$CachedTodayRoutesTableTableManager(_db, _db.cachedTodayRoutes);
}
