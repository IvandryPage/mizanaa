import 'dart:ui';

class InputModel {
  int? id;
  String? uuid;
  String? type;
  double? amount;
  String? category;
  String? categoryId;
  String? description;
  String? date;
  String? time;
  String? occurredAt;
  String? createdAt;
  String? updatedAt;
  String? deletedAt;
  int dirty;
  String? currencyCode;
  double? exchangeRate;
  String? rateDate;
  double? baseAmount;
  String? rateSource;
  double? latitude;
  double? longitude;
  String? placeName;
  String? placeId;
  Color? color;

  InputModel({
    this.id,
    this.uuid,
    this.type,
    this.amount,
    this.category,
    this.categoryId,
    this.description,
    this.date,
    this.time,
    this.occurredAt,
    this.createdAt,
    this.updatedAt,
    this.deletedAt,
    this.dirty = 0,
    this.currencyCode,
    this.exchangeRate,
    this.rateDate,
    this.baseAmount,
    this.rateSource,
    this.latitude,
    this.longitude,
    this.placeName,
    this.placeId,
    this.color,
  });

  Map<String, dynamic> toMap() {
    Map<String, dynamic> map = {
      'id': id,
      'uuid': uuid,
      'type': type,
      'amount': amount,
      'category': category,
      'category_id': categoryId,
      'description': description,
      'date': date,
      'time': time,
      'occurred_at': occurredAt,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'deleted_at': deletedAt,
      'dirty': dirty,
      'currency_code': currencyCode,
      'exchange_rate': exchangeRate,
      'rate_date': rateDate,
      'base_amount': baseAmount,
      'rate_source': rateSource,
      'lat': latitude,
      'lng': longitude,
      'place_name': placeName,
      'place_id': placeId,
    };
    // use for updating - not necessary?
    if (id != null) {
      map['id'] = id;
    }
    return map;
  }

  static InputModel fromMap(Map<String, dynamic> map) {
    return InputModel(
      id: map['id'],
      uuid: map['uuid'],
      type: map['type'],
      amount: (map['amount'] as num?)?.toDouble(),
      category: map['category'],
      categoryId: map['category_id'],
      description: map['description'],
      date: map['date'],
      time: map['time'],
      occurredAt: map['occurred_at'],
      createdAt: map['created_at'],
      updatedAt: map['updated_at'],
      deletedAt: map['deleted_at'],
      dirty: (map['dirty'] as num?)?.toInt() ?? 0,
      currencyCode: map['currency_code'],
      exchangeRate: (map['exchange_rate'] as num?)?.toDouble(),
      rateDate: map['rate_date'],
      baseAmount: (map['base_amount'] as num?)?.toDouble(),
      rateSource: map['rate_source'],
      latitude: (map['lat'] as num?)?.toDouble(),
      longitude: (map['lng'] as num?)?.toDouble(),
      placeName: map['place_name'],
      placeId: map['place_id'],
    );
  }
}
