import 'package:mizanaa/models/input_model.dart';

String _twoDigits(int value) => value.toString().padLeft(2, '0');

DateTime? _parseTimestamp(String? value) {
  if (value == null || value.isEmpty) {
    return null;
  }
  return DateTime.tryParse(value)?.toUtc();
}

bool isRemoteNewer(String? localUpdatedAt, String? remoteUpdatedAt) {
  final remote = _parseTimestamp(remoteUpdatedAt);
  if (remote == null) {
    return false;
  }
  final local = _parseTimestamp(localUpdatedAt);
  return local == null || remote.isAfter(local);
}

bool shouldPushLocal(String? localUpdatedAt, String? remoteUpdatedAt) {
  if (remoteUpdatedAt == null || remoteUpdatedAt.isEmpty) {
    return true;
  }
  return !isRemoteNewer(localUpdatedAt, remoteUpdatedAt);
}

String? remoteUpdatedAt(Map<String, dynamic> data) =>
    data['updatedAt'] as String?;

Map<String, dynamic> transactionToRemote(InputModel model) {
  return {
    'type': model.type,
    'amount': model.amount,
    'category': model.category,
    'categoryId': model.categoryId,
    'description': model.description,
    'date': model.date,
    'time': model.time,
    'occurredAt': model.occurredAt,
    'createdAt': model.createdAt,
    'updatedAt': model.updatedAt,
    'deletedAt': model.deletedAt,
    'currencyCode': model.currencyCode,
    'exchangeRate': model.exchangeRate,
    'rateDate': model.rateDate,
    'baseAmount': model.baseAmount,
    'rateSource': model.rateSource,
    'lat': model.latitude,
    'lng': model.longitude,
    'placeName': model.placeName,
    'placeId': model.placeId,
  };
}

InputModel transactionFromRemote(String id, Map<String, dynamic> data) {
  final occurredAt = data['occurredAt'] as String?;
  final parsedOccurredAt = occurredAt == null
      ? null
      : DateTime.tryParse(occurredAt);
  final localOccurredAt = parsedOccurredAt?.isUtc == true
      ? parsedOccurredAt!.toLocal()
      : parsedOccurredAt;

  final date =
      data['date'] as String? ??
      (localOccurredAt == null
          ? null
          : '${_twoDigits(localOccurredAt.day)}/'
                '${_twoDigits(localOccurredAt.month)}/'
                '${localOccurredAt.year}');
  final time =
      data['time'] as String? ??
      (localOccurredAt == null
          ? null
          : '${_twoDigits(localOccurredAt.hour)}:'
                '${_twoDigits(localOccurredAt.minute)}');

  return InputModel(
    uuid: id,
    type: data['type'] as String?,
    amount: (data['amount'] as num?)?.toDouble(),
    category: data['category'] as String?,
    categoryId: data['categoryId'] as String?,
    description: data['description'] as String?,
    date: date,
    time: time,
    occurredAt: occurredAt,
    createdAt: data['createdAt'] as String?,
    updatedAt: data['updatedAt'] as String?,
    deletedAt: data['deletedAt'] as String?,
    dirty: 0,
    currencyCode: data['currencyCode'] as String?,
    exchangeRate: (data['exchangeRate'] as num?)?.toDouble(),
    rateDate: data['rateDate'] as String?,
    baseAmount: (data['baseAmount'] as num?)?.toDouble(),
    rateSource: data['rateSource'] as String?,
    latitude: (data['lat'] as num?)?.toDouble(),
    longitude: (data['lng'] as num?)?.toDouble(),
    placeName: data['placeName'] as String?,
    placeId: data['placeId'] as String?,
  );
}

Map<String, dynamic> categoryRowToRemote(Map<String, Object?> row) {
  return {
    'name': row['name'],
    'type': row['type'],
    'groupName': row['group_name'],
    'parentId': row['parent_id'],
    'isParent': ((row['is_parent'] as num?)?.toInt() ?? 0) == 1,
    'iconKey': row['icon_key'],
    'iconCodePoint': (row['icon_code_point'] as num?)?.toInt() ?? 0,
    'iconFontPackage': row['icon_font_package'],
    'iconFontFamily': row['icon_font_family'],
    'description': row['description'],
    'sortOrder': (row['sort_order'] as num?)?.toInt() ?? 0,
    'parentOrder': (row['parent_order'] as num?)?.toInt() ?? 0,
    'createdAt': row['created_at'],
    'updatedAt': row['updated_at'],
    'deletedAt': row['deleted_at'],
  };
}

Map<String, Object?> categoryRemoteToLocal(
  String id,
  Map<String, dynamic> data,
) {
  return {
    'id': id,
    'name': data['name'] as String? ?? '',
    'type': data['type'] as String? ?? 'expense',
    'group_name': data['groupName'] as String? ?? 'OtherExpense',
    'parent_id': data['parentId'] as String?,
    'is_parent': data['isParent'] == true ? 1 : 0,
    'icon_key': data['iconKey'] as String?,
    'icon_code_point': (data['iconCodePoint'] as num?)?.toInt() ?? 0,
    'icon_font_package': data['iconFontPackage'] as String?,
    'icon_font_family': data['iconFontFamily'] as String?,
    'description': data['description'] as String?,
    'sort_order': (data['sortOrder'] as num?)?.toInt() ?? 0,
    'parent_order': (data['parentOrder'] as num?)?.toInt() ?? 0,
    'created_at': data['createdAt'] as String? ?? '',
    'updated_at': data['updatedAt'] as String? ?? '',
    'deleted_at': data['deletedAt'] as String?,
    'dirty': 0,
  };
}
