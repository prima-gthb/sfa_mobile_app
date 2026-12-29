String? asString(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

double? asDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

int? asInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

bool asBool(dynamic value) {
  if (value == null) return false;
  if (value is bool) return value;
  if (value is num) return value != 0;
  final text = value.toString().toLowerCase().trim();
  return text == '1' || text == 'true' || text == 'yes' || text == 'on';
}

DateTime? asDateTime(dynamic value) {
  final text = asString(value);
  if (text == null) return null;
  return DateTime.tryParse(text) ?? DateTime.tryParse(text.replaceFirst(' ', 'T'));
}

Map<String, dynamic> asMap(dynamic value) {
  if (value is Map) return value.cast<String, dynamic>();
  return const {};
}

List<dynamic> asList(dynamic value) {
  if (value is List) return value;
  return const [];
}
