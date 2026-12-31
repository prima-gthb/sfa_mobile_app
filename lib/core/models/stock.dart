import '../utils/json_utils.dart';

class WarehouseInfo {
  const WarehouseInfo({
    required this.name,
    required this.warehouseName,
    this.company,
    this.isVehicle = false,
  });

  final String name;
  final String warehouseName;
  final String? company;
  final bool isVehicle;

  factory WarehouseInfo.fromJson(Map<String, dynamic> json) => WarehouseInfo(
        name: asString(json['name']) ?? '',
        warehouseName: asString(json['warehouse_name']) ?? asString(json['name']) ?? '',
        company: asString(json['company']),
        isVehicle: asBool(json['is_vehicle']) ||
            asString(json['warehouse_type']) == 'Vehicle' ||
            asBool(json['custom_sfa_is_vehicle_warehouse']),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'warehouse_name': warehouseName,
        'company': company,
        'warehouse_type': isVehicle ? 'Vehicle' : null,
        'is_vehicle': isVehicle ? 1 : 0,
      };
}

class ItemBarcodeInfo {
  const ItemBarcodeInfo({required this.barcode, this.barcodeType, this.uom});
  final String barcode;
  final String? barcodeType;
  final String? uom;

  factory ItemBarcodeInfo.fromJson(Map<String, dynamic> json) => ItemBarcodeInfo(
        barcode: asString(json['barcode']) ?? '',
        barcodeType: asString(json['barcode_type']),
        uom: asString(json['uom']),
      );

  Map<String, dynamic> toJson() => {
        'barcode': barcode,
        'barcode_type': barcodeType,
        'uom': uom,
      };
}

class ItemUomInfo {
  const ItemUomInfo({required this.uom, this.conversionFactor = 1});
  final String uom;
  final double conversionFactor;

  factory ItemUomInfo.fromJson(Map<String, dynamic> json) => ItemUomInfo(
        uom: asString(json['uom']) ?? '',
        conversionFactor: asDouble(json['conversion_factor']) ?? 1,
      );

  Map<String, dynamic> toJson() => {
        'uom': uom,
        'conversion_factor': conversionFactor,
      };
}

class PromoRuleInfo {
  const PromoRuleInfo({
    required this.name,
    this.title,
    this.description,
    this.rateOrDiscount,
    this.discountPercentage = 0,
    this.discountAmount = 0,
    this.rate = 0,
    this.minQty,
    this.validFrom,
    this.validUpto,
    this.freeItem,
    this.freeQty,
    this.promotionalScheme,
    this.priceOrProductDiscount,
    this.applyOn,
    this.applicableFor,
  });

  final String name;
  final String? title;
  final String? description;
  final String? rateOrDiscount;
  final double discountPercentage;
  final double discountAmount;
  final double rate;
  final double? minQty;
  final String? validFrom;
  final String? validUpto;
  final String? freeItem;
  final double? freeQty;
  final String? promotionalScheme;
  final String? priceOrProductDiscount;
  final String? applyOn;
  final String? applicableFor;

  factory PromoRuleInfo.fromJson(Map<String, dynamic> json) => PromoRuleInfo(
        name: asString(json['name']) ?? '',
        title: asString(json['title']),
        description: asString(json['description']),
        rateOrDiscount: asString(json['rate_or_discount']),
        discountPercentage: asDouble(json['discount_percentage']) ?? 0,
        discountAmount: asDouble(json['discount_amount']) ?? 0,
        rate: asDouble(json['rate']) ?? 0,
        minQty: asDouble(json['min_qty']),
        validFrom: asString(json['valid_from']),
        validUpto: asString(json['valid_upto']),
        freeItem: asString(json['free_item']),
        freeQty: asDouble(json['free_qty']),
        promotionalScheme: asString(json['promotional_scheme']),
        priceOrProductDiscount: asString(json['price_or_product_discount']),
        applyOn: asString(json['apply_on']),
        applicableFor: asString(json['applicable_for']),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'title': title,
        'description': description,
        'rate_or_discount': rateOrDiscount,
        'discount_percentage': discountPercentage,
        'discount_amount': discountAmount,
        'rate': rate,
        'min_qty': minQty,
        'valid_from': validFrom,
        'valid_upto': validUpto,
        'free_item': freeItem,
        'free_qty': freeQty,
        'promotional_scheme': promotionalScheme,
        'price_or_product_discount': priceOrProductDiscount,
        'apply_on': applyOn,
        'applicable_for': applicableFor,
      };
}

class PromoFreeItemInfo {
  const PromoFreeItemInfo({
    required this.itemCode,
    this.itemName,
    this.qty = 1,
    this.uom,
    this.conversionFactor = 1,
    this.rate = 0,
    this.pricingRules,
  });

  final String itemCode;
  final String? itemName;
  final double qty;
  final String? uom;
  final double conversionFactor;
  final double rate;
  final String? pricingRules;

  factory PromoFreeItemInfo.fromJson(Map<String, dynamic> json) => PromoFreeItemInfo(
        itemCode: asString(json['item_code']) ?? '',
        itemName: asString(json['item_name']),
        qty: asDouble(json['qty']) ?? 1,
        uom: asString(json['uom']),
        conversionFactor: asDouble(json['conversion_factor']) ?? 1,
        rate: asDouble(json['rate']) ?? 0,
        pricingRules: asString(json['pricing_rules']),
      );

  Map<String, dynamic> toJson() => {
        'item_code': itemCode,
        'item_name': itemName,
        'qty': qty,
        'uom': uom,
        'conversion_factor': conversionFactor,
        'rate': rate,
        'pricing_rules': pricingRules,
      };
}

class PromoInfo {
  const PromoInfo({
    this.hasPromo = false,
    this.rules = const [],
    this.freeItems = const [],
  });

  final bool hasPromo;
  final List<PromoRuleInfo> rules;
  final List<PromoFreeItemInfo> freeItems;

  factory PromoInfo.fromJson(Map<String, dynamic> json) => PromoInfo(
        hasPromo: asBool(json['has_promo']),
        rules: asList(json['rules'])
            .map((e) => PromoRuleInfo.fromJson(asMap(e)))
            .toList(),
        freeItems: asList(json['free_items'])
            .map((e) => PromoFreeItemInfo.fromJson(asMap(e)))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'has_promo': hasPromo,
        'rules': rules.map((e) => e.toJson()).toList(),
        'free_items': freeItems.map((e) => e.toJson()).toList(),
      };
}

class PriceInfo {
  const PriceInfo({
    this.priceList,
    this.priceListCurrency,
    this.currency,
    this.priceListRate = 0,
    this.rate = 0,
    this.discountPercentage = 0,
    this.discountAmount = 0,
    this.pricingRuleFor,
    this.hasPricingRule = false,
    this.uom,
    this.conversionFactor = 1,
    this.stockQty = 0,
  });

  final String? priceList;
  final String? priceListCurrency;
  final String? currency;
  final double priceListRate;
  final double rate;
  final double discountPercentage;
  final double discountAmount;
  final String? pricingRuleFor;
  final bool hasPricingRule;
  final String? uom;
  final double conversionFactor;
  final double stockQty;

  bool get hasDiscount => discountAmount > 0 || discountPercentage > 0;

  factory PriceInfo.fromJson(Map<String, dynamic> json) => PriceInfo(
        priceList: asString(json['price_list']),
        priceListCurrency: asString(json['price_list_currency']),
        currency: asString(json['currency']),
        priceListRate: asDouble(json['price_list_rate']) ?? 0,
        rate: asDouble(json['rate']) ?? 0,
        discountPercentage: asDouble(json['discount_percentage']) ?? 0,
        discountAmount: asDouble(json['discount_amount']) ?? 0,
        pricingRuleFor: asString(json['pricing_rule_for']),
        hasPricingRule: asBool(json['has_pricing_rule']),
        uom: asString(json['uom']),
        conversionFactor: asDouble(json['conversion_factor']) ?? 1,
        stockQty: asDouble(json['stock_qty']) ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'price_list': priceList,
        'price_list_currency': priceListCurrency,
        'currency': currency,
        'price_list_rate': priceListRate,
        'rate': rate,
        'discount_percentage': discountPercentage,
        'discount_amount': discountAmount,
        'pricing_rule_for': pricingRuleFor,
        'has_pricing_rule': hasPricingRule ? 1 : 0,
        'uom': uom,
        'conversion_factor': conversionFactor,
        'stock_qty': stockQty,
      };
}

class StockWarehouseRow {
  const StockWarehouseRow({
    required this.warehouse,
    required this.warehouseName,
    this.company,
    this.actualQty = 0,
    this.reservedQty = 0,
    this.availableQty = 0,
    this.projectedQty = 0,
    this.availableInUom = 0,
    this.uom,
    this.isVehicle = false,
  });

  final String warehouse;
  final String warehouseName;
  final String? company;
  final double actualQty;
  final double reservedQty;
  final double availableQty;
  final double projectedQty;
  final double availableInUom;
  final String? uom;
  final bool isVehicle;

  factory StockWarehouseRow.fromJson(Map<String, dynamic> json) => StockWarehouseRow(
        warehouse: asString(json['warehouse']) ?? '',
        warehouseName:
            asString(json['warehouse_name']) ?? asString(json['warehouse']) ?? '',
        company: asString(json['company']),
        actualQty: asDouble(json['actual_qty']) ?? 0,
        reservedQty: asDouble(json['reserved_qty']) ?? 0,
        availableQty: asDouble(json['available_qty']) ?? 0,
        projectedQty: asDouble(json['projected_qty']) ?? 0,
        availableInUom: asDouble(json['available_in_uom']) ?? 0,
        uom: asString(json['uom']),
        isVehicle: asBool(json['is_vehicle']) ||
            asString(json['warehouse_type']) == 'Vehicle' ||
            asBool(json['custom_sfa_is_vehicle_warehouse']),
      );

  Map<String, dynamic> toJson() => {
        'warehouse': warehouse,
        'warehouse_name': warehouseName,
        'company': company,
        'actual_qty': actualQty,
        'reserved_qty': reservedQty,
        'available_qty': availableQty,
        'projected_qty': projectedQty,
        'available_in_uom': availableInUom,
        'uom': uom,
        'warehouse_type': isVehicle ? 'Vehicle' : null,
        'is_vehicle': isVehicle ? 1 : 0,
      };
}

class StockInfo {
  const StockInfo({
    this.actualQty = 0,
    this.reservedQty = 0,
    this.availableQty = 0,
    this.projectedQty = 0,
    this.byWarehouse = const [],
    this.uom,
    this.conversionFactor = 1,
    this.availableInUom = 0,
  });

  final double actualQty;
  final double reservedQty;
  final double availableQty;
  final double projectedQty;
  final List<StockWarehouseRow> byWarehouse;
  final String? uom;
  final double conversionFactor;
  final double availableInUom;

  factory StockInfo.fromJson(Map<String, dynamic> json) => StockInfo(
        actualQty: asDouble(json['actual_qty']) ?? 0,
        reservedQty: asDouble(json['reserved_qty']) ?? 0,
        availableQty: asDouble(json['available_qty']) ?? 0,
        projectedQty: asDouble(json['projected_qty']) ?? 0,
        byWarehouse: asList(json['by_warehouse'])
            .map((e) => StockWarehouseRow.fromJson(asMap(e)))
            .toList(),
        uom: asString(json['uom']),
        conversionFactor: asDouble(json['conversion_factor']) ?? 1,
        availableInUom: asDouble(json['available_in_uom']) ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'actual_qty': actualQty,
        'reserved_qty': reservedQty,
        'available_qty': availableQty,
        'projected_qty': projectedQty,
        'by_warehouse': byWarehouse.map((e) => e.toJson()).toList(),
        'uom': uom,
        'conversion_factor': conversionFactor,
        'available_in_uom': availableInUom,
      };
}

class StockItem {
  const StockItem({
    required this.itemCode,
    required this.itemName,
    this.itemGroup,
    this.brand,
    this.image,
    this.stockUom,
    this.salesUom,
    this.isStockItem = true,
    this.disabled = false,
    this.hasBatchNo = false,
    this.hasSerialNo = false,
    this.barcodes = const [],
    this.uoms = const [],
    this.customer,
    this.warehouse,
    this.price,
    this.promo = const PromoInfo(),
    this.stock,
  });

  final String itemCode;
  final String itemName;
  final String? itemGroup;
  final String? brand;
  final String? image;
  final String? stockUom;
  final String? salesUom;
  final bool isStockItem;
  final bool disabled;
  final bool hasBatchNo;
  final bool hasSerialNo;
  final List<ItemBarcodeInfo> barcodes;
  final List<ItemUomInfo> uoms;
  final String? customer;
  final String? warehouse;
  final PriceInfo? price;
  final PromoInfo promo;
  final StockInfo? stock;

  String get displayUom => price?.uom ?? salesUom ?? stockUom ?? '';
  double get availableQty => stock?.availableInUom ?? stock?.availableQty ?? 0;

  bool matches(String query) {
    final term = query.trim().toLowerCase();
    if (term.isEmpty) return true;
    if (itemCode.toLowerCase().contains(term)) return true;
    if (itemName.toLowerCase().contains(term)) return true;
    if ((itemGroup ?? '').toLowerCase().contains(term)) return true;
    if ((brand ?? '').toLowerCase().contains(term)) return true;
    return barcodes.any((b) => b.barcode.toLowerCase() == term);
  }

  bool matchesBarcode(String barcode) {
    final term = barcode.trim().toLowerCase();
    if (term.isEmpty) return true;
    return barcodes.any((b) => b.barcode.toLowerCase() == term) ||
        itemCode.toLowerCase() == term;
  }

  StockItem copyWith({
    String? customer,
    bool? disabled,
    PriceInfo? price,
    PromoInfo? promo,
    StockInfo? stock,
  }) =>
      StockItem(
        itemCode: itemCode,
        itemName: itemName,
        itemGroup: itemGroup,
        brand: brand,
        image: image,
        stockUom: stockUom,
        salesUom: salesUom,
        isStockItem: isStockItem,
        disabled: disabled ?? this.disabled,
        hasBatchNo: hasBatchNo,
        hasSerialNo: hasSerialNo,
        barcodes: barcodes,
        uoms: uoms,
        customer: customer ?? this.customer,
        warehouse: warehouse,
        price: price ?? this.price,
        promo: promo ?? this.promo,
        stock: stock ?? this.stock,
      );

  factory StockItem.fromJson(Map<String, dynamic> json) {
    final priceRaw = json['price'];
    final stockRaw = json['stock'];
    return StockItem(
      itemCode: asString(json['item_code']) ?? asString(json['name']) ?? '',
      itemName: asString(json['item_name']) ?? asString(json['item_code']) ?? '',
      itemGroup: asString(json['item_group']),
      brand: asString(json['brand']),
      image: asString(json['image']),
      stockUom: asString(json['stock_uom']),
      salesUom: asString(json['sales_uom']),
      isStockItem: asBool(json['is_stock_item']),
      disabled: asBool(json['disabled']),
      hasBatchNo: asBool(json['has_batch_no']),
      hasSerialNo: asBool(json['has_serial_no']),
      barcodes: asList(json['barcodes'])
          .map((e) => ItemBarcodeInfo.fromJson(asMap(e)))
          .toList(),
      uoms: asList(json['uoms']).map((e) => ItemUomInfo.fromJson(asMap(e))).toList(),
      customer: asString(json['customer']),
      warehouse: asString(json['warehouse']),
      price: priceRaw is Map ? PriceInfo.fromJson(asMap(priceRaw)) : null,
      promo: json['promo'] is Map ? PromoInfo.fromJson(asMap(json['promo'])) : const PromoInfo(),
      stock: stockRaw is Map ? StockInfo.fromJson(asMap(stockRaw)) : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': itemCode,
        'item_code': itemCode,
        'item_name': itemName,
        'item_group': itemGroup,
        'brand': brand,
        'image': image,
        'stock_uom': stockUom,
        'sales_uom': salesUom,
        'is_stock_item': isStockItem ? 1 : 0,
        'disabled': disabled ? 1 : 0,
        'has_batch_no': hasBatchNo ? 1 : 0,
        'has_serial_no': hasSerialNo ? 1 : 0,
        'barcodes': barcodes.map((e) => e.toJson()).toList(),
        'uoms': uoms.map((e) => e.toJson()).toList(),
        'customer': customer,
        'warehouse': warehouse,
        'price': price?.toJson(),
        'promo': promo.toJson(),
        'stock': stock?.toJson(),
      };
}

class StockSearchResult {
  const StockSearchResult({
    required this.items,
    this.customer,
    this.priceList,
    this.warehouse,
    this.warehouses = const [],
    this.serverTime,
    this.syncedAt,
    this.fromCache = false,
  });

  final List<StockItem> items;
  final String? customer;
  final String? priceList;
  final String? warehouse;
  final List<WarehouseInfo> warehouses;
  final DateTime? serverTime;
  final DateTime? syncedAt;
  final bool fromCache;

  bool isStale(int maxAgeHours, {DateTime? now}) {
    if (syncedAt == null || maxAgeHours <= 0) return false;
    final reference = now ?? DateTime.now();
    return reference.difference(syncedAt!).inHours >= maxAgeHours;
  }

  factory StockSearchResult.fromJson(Map<String, dynamic> json) => StockSearchResult(
        items: asList(json['items']).map((e) => StockItem.fromJson(asMap(e))).toList(),
        customer: asString(json['customer']),
        priceList: asString(json['price_list']),
        warehouse: asString(json['warehouse']),
        warehouses: asList(json['warehouses'])
            .map((e) => WarehouseInfo.fromJson(asMap(e)))
            .toList(),
        serverTime: asDateTime(json['server_time']),
        syncedAt: asDateTime(json['synced_at']) ?? asDateTime(json['server_time']),
      );
}

class CatalogItem {
  const CatalogItem({
    required this.itemCode,
    required this.itemName,
    this.itemGroup,
    this.stockUom,
    this.salesUom,
    this.isStockItem = true,
    this.disabled = false,
    this.hasBatchNo = false,
    this.hasSerialNo = false,
    this.image,
    this.barcodes = const [],
    this.uoms = const [],
  });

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
  final List<ItemBarcodeInfo> barcodes;
  final List<ItemUomInfo> uoms;

  String get searchText => '$itemCode $itemName ${itemGroup ?? ''}'.toLowerCase();
  String get barcodeText => barcodes.map((e) => e.barcode).join(' ').toLowerCase();

  factory CatalogItem.fromJson(Map<String, dynamic> json) => CatalogItem(
        itemCode: asString(json['item_code']) ?? asString(json['name']) ?? '',
        itemName: asString(json['item_name']) ?? '',
        itemGroup: asString(json['item_group']),
        stockUom: asString(json['stock_uom']),
        salesUom: asString(json['sales_uom']),
        isStockItem: asBool(json['is_stock_item']),
        disabled: asBool(json['disabled']),
        hasBatchNo: asBool(json['has_batch_no']),
        hasSerialNo: asBool(json['has_serial_no']),
        image: asString(json['image']),
        barcodes: asList(json['barcodes'])
            .map((e) => ItemBarcodeInfo.fromJson(asMap(e)))
            .toList(),
        uoms: asList(json['uoms']).map((e) => ItemUomInfo.fromJson(asMap(e))).toList(),
      );

  Map<String, dynamic> toJson() => {
        'name': itemCode,
        'item_code': itemCode,
        'item_name': itemName,
        'item_group': itemGroup,
        'stock_uom': stockUom,
        'sales_uom': salesUom,
        'is_stock_item': isStockItem ? 1 : 0,
        'disabled': disabled ? 1 : 0,
        'has_batch_no': hasBatchNo ? 1 : 0,
        'has_serial_no': hasSerialNo ? 1 : 0,
        'image': image,
        'barcodes': barcodes.map((e) => e.toJson()).toList(),
        'uoms': uoms.map((e) => e.toJson()).toList(),
      };

  bool matches(String query) {
    final term = query.trim().toLowerCase();
    if (term.isEmpty) return true;
    return searchText.contains(term) || barcodeText.contains(term);
  }

  StockItem toStockItem({
    String? customer,
    StockInfo? stock,
    List<WarehouseInfo> warehouses = const [],
  }) =>
      StockItem(
        itemCode: itemCode,
        itemName: itemName,
        itemGroup: itemGroup,
        image: image,
        stockUom: stockUom,
        salesUom: salesUom,
        isStockItem: isStockItem,
        disabled: disabled,
        hasBatchNo: hasBatchNo,
        hasSerialNo: hasSerialNo,
        barcodes: barcodes,
        uoms: uoms,
        customer: customer,
        stock: stock,
      );
}

class StockSnapshotRow {
  const StockSnapshotRow({
    required this.itemCode,
    required this.warehouse,
    this.actualQty = 0,
    this.reservedQty = 0,
    this.availableQty = 0,
    this.projectedQty = 0,
  });

  final String itemCode;
  final String warehouse;
  final double actualQty;
  final double reservedQty;
  final double availableQty;
  final double projectedQty;

  factory StockSnapshotRow.fromJson(Map<String, dynamic> json) => StockSnapshotRow(
        itemCode: asString(json['item_code']) ?? '',
        warehouse: asString(json['warehouse']) ?? '',
        actualQty: asDouble(json['actual_qty']) ?? 0,
        reservedQty: asDouble(json['reserved_qty']) ?? 0,
        availableQty: asDouble(json['available_qty']) ?? 0,
        projectedQty: asDouble(json['projected_qty']) ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'item_code': itemCode,
        'warehouse': warehouse,
        'actual_qty': actualQty,
        'reserved_qty': reservedQty,
        'available_qty': availableQty,
        'projected_qty': projectedQty,
      };
}
