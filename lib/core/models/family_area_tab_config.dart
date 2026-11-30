enum FamilyAreaTabType {
  area(key: 'area', filterByValue: 1),
  nativePlace(key: 'native_place', filterByValue: 2);

  const FamilyAreaTabType({
    required this.key,
    required this.filterByValue,
  });

  final String key;
  final int filterByValue;

  static FamilyAreaTabType? fromKey(String? rawKey) {
    final normalized = rawKey?.trim().toLowerCase();
    for (final value in values) {
      if (value.key == normalized) return value;
    }
    return null;
  }
}

class FamilyAreaTabItem {
  const FamilyAreaTabItem({
    required this.type,
    required this.isVisible,
    required this.sortOrder,
  });

  final FamilyAreaTabType type;
  final bool isVisible;
  final int sortOrder;

  static FamilyAreaTabItem? fromJson(Map<String, dynamic> json) {
    final type = FamilyAreaTabType.fromKey(json['key'] as String?);
    if (type == null) return null;

    final isVisible = json['isVisible'] is bool ? json['isVisible'] as bool : true;
    final rawOrder = json['sortOrder'];
    final sortOrder = rawOrder is int
        ? rawOrder
        : int.tryParse(rawOrder?.toString() ?? '') ?? 999;

    return FamilyAreaTabItem(
      type: type,
      isVisible: isVisible,
      sortOrder: sortOrder,
    );
  }
}

class FamilyAreaTabsConfig {
  static List<FamilyAreaTabItem> defaultTabs() {
    return const [
      FamilyAreaTabItem(
        type: FamilyAreaTabType.area,
        isVisible: true,
        sortOrder: 1,
      ),
      FamilyAreaTabItem(
        type: FamilyAreaTabType.nativePlace,
        isVisible: true,
        sortOrder: 2,
      ),
    ];
  }

  /// Parses `data.tabs`, filters out hidden tabs (`isVisible == false`),
  /// and sorts the visible tabs by `sortOrder`.
  ///
  /// Falls back to [defaultTabs] only when `tabs` is missing or invalid.
  static List<FamilyAreaTabItem> parseVisibleSortedTabs(
    Map<String, dynamic> json,
  ) {
    final data = json['data'];
    if (data is! Map<String, dynamic>) return defaultTabs();

    final rawTabs = data['tabs'];
    if (rawTabs is! List) return defaultTabs();

    final parsed = <FamilyAreaTabItem>[];
    final seenTypes = <FamilyAreaTabType>{};
    for (final item in rawTabs) {
      if (item is! Map<String, dynamic>) continue;
      final tab = FamilyAreaTabItem.fromJson(item);
      if (tab == null || !seenTypes.add(tab.type)) continue;
      parsed.add(tab);
    }

    if (parsed.isEmpty) return defaultTabs();

    final visibleTabs = parsed.where((t) => t.isVisible).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return visibleTabs;
  }
}
