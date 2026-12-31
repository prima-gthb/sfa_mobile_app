import '../utils/json_utils.dart';

class Outlet {
  const Outlet({
    required this.name,
    required this.customerName,
    this.territory,
    this.customerGroup,
    this.mobileNo,
    this.address,
    this.city,
    this.latitude,
    this.longitude,
    this.visitFrequency,
    this.salesPerson,
    this.image,
    this.defaultPriceList,
    this.paymentTerms,
    this.primaryAddressName,
    this.primaryContactName,
    this.distanceKm,
  });

  final String name;
  final String customerName;
  final String? territory;
  final String? customerGroup;
  final String? mobileNo;
  final String? address;
  final String? city;
  final double? latitude;
  final double? longitude;
  final String? visitFrequency;
  final String? salesPerson;
  final String? image;
  final String? defaultPriceList;
  final String? paymentTerms;
  final String? primaryAddressName;
  final String? primaryContactName;
  final double? distanceKm;

  bool get hasCoordinates =>
      latitude != null &&
      longitude != null &&
      !(latitude == 0 && longitude == 0);

  factory Outlet.fromJson(Map<String, dynamic> json) {
    return Outlet(
      name: asString(json['name']) ?? '',
      customerName: asString(json['customer_name']) ?? asString(json['name']) ?? '',
      territory: asString(json['territory']),
      customerGroup: asString(json['customer_group']),
      mobileNo: asString(json['mobile_no']),
      address: asString(json['address']),
      city: asString(json['city']),
      latitude: asDouble(json['custom_sfa_latitude'] ?? json['latitude']),
      longitude: asDouble(json['custom_sfa_longitude'] ?? json['longitude']),
      visitFrequency: asString(json['custom_sfa_visit_frequency'] ?? json['visit_frequency']),
      salesPerson: asString(json['custom_sfa_sales_person'] ?? json['sales_person']),
      image: asString(json['image']),
      defaultPriceList: asString(json['default_price_list']),
      paymentTerms: asString(json['payment_terms']),
      primaryAddressName: asString(json['customer_primary_address']),
      primaryContactName: asString(json['customer_primary_contact']),
      distanceKm: asDouble(json['distance_km']),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'customer_name': customerName,
        'territory': territory,
        'customer_group': customerGroup,
        'mobile_no': mobileNo,
        'address': address,
        'city': city,
        'custom_sfa_latitude': latitude,
        'custom_sfa_longitude': longitude,
        'custom_sfa_visit_frequency': visitFrequency,
        'custom_sfa_sales_person': salesPerson,
        'image': image,
        'default_price_list': defaultPriceList,
        'payment_terms': paymentTerms,
        'customer_primary_address': primaryAddressName,
        'customer_primary_contact': primaryContactName,
      };

  Outlet copyWith({double? distanceKm}) => Outlet(
        name: name,
        customerName: customerName,
        territory: territory,
        customerGroup: customerGroup,
        mobileNo: mobileNo,
        address: address,
        city: city,
        latitude: latitude,
        longitude: longitude,
        visitFrequency: visitFrequency,
        salesPerson: salesPerson,
        image: image,
        defaultPriceList: defaultPriceList,
        paymentTerms: paymentTerms,
        primaryAddressName: primaryAddressName,
        primaryContactName: primaryContactName,
        distanceKm: distanceKm ?? this.distanceKm,
      );
}

class OutletAddress {
  const OutletAddress({
    this.addressLine1,
    this.addressLine2,
    this.city,
    this.state,
    this.pincode,
    this.country,
    this.phone,
    this.emailId,
  });

  final String? addressLine1;
  final String? addressLine2;
  final String? city;
  final String? state;
  final String? pincode;
  final String? country;
  final String? phone;
  final String? emailId;

  factory OutletAddress.fromJson(Map<String, dynamic> json) => OutletAddress(
        addressLine1: asString(json['address_line1']),
        addressLine2: asString(json['address_line2']),
        city: asString(json['city']),
        state: asString(json['state']),
        pincode: asString(json['pincode']),
        country: asString(json['country']),
        phone: asString(json['phone']),
        emailId: asString(json['email_id']),
      );

  String get singleLine => [
        addressLine1,
        addressLine2,
        city,
        state,
        pincode,
        country,
      ].whereType<String>().where((e) => e.isNotEmpty).join(', ');

  Map<String, dynamic> toJson() => {
        'address_line1': addressLine1,
        'address_line2': addressLine2,
        'city': city,
        'state': state,
        'pincode': pincode,
        'country': country,
        'phone': phone,
        'email_id': emailId,
      };
}

class OutletContact {
  const OutletContact({
    this.name,
    this.fullName,
    this.mobileNo,
    this.phone,
    this.emailId,
  });

  final String? name;
  final String? fullName;
  final String? mobileNo;
  final String? phone;
  final String? emailId;

  factory OutletContact.fromJson(Map<String, dynamic> json) {
    final first = asString(json['first_name']) ?? '';
    final last = asString(json['last_name']) ?? '';
    final full = [first, last].where((e) => e.isNotEmpty).join(' ');
    return OutletContact(
      name: asString(json['name']),
      fullName: asString(json['full_name']) ??
          (full.isEmpty ? asString(json['name']) : full),
      mobileNo: asString(json['mobile_no']),
      phone: asString(json['phone']),
      emailId: asString(json['email_id']),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'full_name': fullName,
        'mobile_no': mobileNo,
        'phone': phone,
        'email_id': emailId,
      };
}

class OutletDetail {
  const OutletDetail({required this.outlet, this.address, this.contact});
  final Outlet outlet;
  final OutletAddress? address;
  final OutletContact? contact;

  factory OutletDetail.fromJson(Map<String, dynamic> json) {
    final outletJson = asMap(json['outlet']);
    final outlet = Outlet.fromJson(outletJson);
    final addressJson = json['address'];
    final contactJson = json['contact'];
    return OutletDetail(
      outlet: outlet,
      address: addressJson is Map ? OutletAddress.fromJson(asMap(addressJson)) : null,
      contact: contactJson is Map ? OutletContact.fromJson(asMap(contactJson)) : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'outlet': outlet.toJson(),
        'address': address?.toJson(),
        'contact': contact?.toJson(),
      };
}
