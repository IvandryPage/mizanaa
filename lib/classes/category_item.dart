class CategoryItem {
  String? id;
  String? iconKey;
  int iconCodePoint;
  String? iconFontPackage;
  String? iconFontFamily;
  String text;
  String? description;
  bool isParent;

  CategoryItem(
    this.iconCodePoint,
    this.iconFontPackage,
    this.iconFontFamily,
    this.text,
    this.description, {
    this.id,
    this.iconKey,
    this.isParent = false,
  });

  factory CategoryItem.fromJson(Map<String, dynamic> json) {
    return CategoryItem(
      json['iconCodePoint'],
      json['iconFontPackage'],
      json['iconFontFamily'],
      json['text'],
      json['description'],
      id: json['id'],
      iconKey: json['iconKey'],
      isParent: json['isParent'] ?? false,
    );
  }

  factory CategoryItem.fromDbMap(Map<String, Object?> map) {
    return CategoryItem(
      (map['icon_code_point'] as num?)?.toInt() ?? 0,
      map['icon_font_package'] as String?,
      map['icon_font_family'] as String?,
      map['name'] as String? ?? '',
      map['description'] as String?,
      id: map['id'] as String?,
      iconKey: map['icon_key'] as String?,
      isParent: ((map['is_parent'] as num?)?.toInt() ?? 0) == 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'iconKey': iconKey,
      'iconCodePoint': iconCodePoint,
      'iconFontPackage': iconFontPackage,
      'iconFontFamily': iconFontFamily,
      'text': text,
      'description': description,
      'isParent': isParent,
    };
  }

  CategoryItem copyWith({
    String? id,
    String? iconKey,
    int? iconCodePoint,
    String? iconFontPackage,
    String? iconFontFamily,
    String? text,
    String? description,
    bool? isParent,
  }) {
    return CategoryItem(
      iconCodePoint ?? this.iconCodePoint,
      iconFontPackage ?? this.iconFontPackage,
      iconFontFamily ?? this.iconFontFamily,
      text ?? this.text,
      description ?? this.description,
      id: id ?? this.id,
      iconKey: iconKey ?? this.iconKey,
      isParent: isParent ?? this.isParent,
    );
  }
}
