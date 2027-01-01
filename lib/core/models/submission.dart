import '../utils/json_utils.dart';

enum SubmissionKind { outletRequest, geoTags }

class SubmissionItem {
  const SubmissionItem({
    required this.name,
    required this.kind,
    required this.title,
    required this.status,
    this.uuid,
    this.subtitle,
    this.reviewNotes,
    this.reviewedBy,
    this.reviewedAt,
    this.createdAt,
    this.isLocal = false,
    this.localError,
  });

  final String name;
  final String? uuid;
  final SubmissionKind kind;
  final String title;
  final String? subtitle;
  final String status;
  final String? reviewNotes;
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final DateTime? createdAt;
  final bool isLocal;
  final String? localError;

  bool get isPending => status == 'Pending';

  factory SubmissionItem.fromOutletRequestJson(Map<String, dynamic> json) {
    final address = [
      asString(json['address_line1']),
      asString(json['city']),
    ].whereType<String>().where((e) => e.trim().isNotEmpty).join(', ');
    return SubmissionItem(
      name: asString(json['name']) ?? asString(json['uuid']) ?? '',
      uuid: asString(json['uuid']),
      kind: SubmissionKind.outletRequest,
      title: asString(json['prospect_name']) ?? '-',
      subtitle: address.isEmpty ? asString(json['territory']) : address,
      status: asString(json['status']) ?? 'Pending',
      reviewNotes: asString(json['review_notes']),
      reviewedBy: asString(json['reviewed_by']),
      reviewedAt: asDateTime(json['reviewed_at']),
      createdAt: asDateTime(json['creation']),
    );
  }

  factory SubmissionItem.fromGeoTagJson(Map<String, dynamic> json) {
    final lat = asDouble(json['latitude']);
    final lng = asDouble(json['longitude']);
    final coords = lat == null || lng == null
        ? null
        : '${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}';
    final type = asString(json['request_type']);
    final subtitle = [type, coords].whereType<String>().join(' • ');
    return SubmissionItem(
      name: asString(json['name']) ?? asString(json['uuid']) ?? '',
      uuid: asString(json['uuid']),
      kind: SubmissionKind.geoTags,
      title: asString(json['customer_name']) ??
          asString(json['customer']) ??
          '-',
      subtitle: subtitle.isEmpty ? null : subtitle,
      status: asString(json['status']) ?? 'Pending',
      reviewNotes: asString(json['review_notes']),
      reviewedBy: asString(json['reviewed_by']),
      reviewedAt: asDateTime(json['reviewed_at']),
      createdAt: asDateTime(json['creation']),
    );
  }

  factory SubmissionItem.fromJson(Map<String, dynamic> json) {
    final kind = asString(json['kind']) == 'geoTags'
        ? SubmissionKind.geoTags
        : SubmissionKind.outletRequest;
    return SubmissionItem(
      name: asString(json['name']) ?? '',
      uuid: asString(json['uuid']),
      kind: kind,
      title: asString(json['title']) ?? '-',
      subtitle: asString(json['subtitle']),
      status: asString(json['status']) ?? 'Pending',
      reviewNotes: asString(json['review_notes']),
      reviewedBy: asString(json['reviewed_by']),
      reviewedAt: asDateTime(json['reviewed_at']),
      createdAt: asDateTime(json['creation']),
      isLocal: asBool(json['is_local']),
      localError: asString(json['local_error']),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'uuid': uuid,
        'kind': kind.name,
        'title': title,
        'subtitle': subtitle,
        'status': status,
        'review_notes': reviewNotes,
        'reviewed_by': reviewedBy,
        'reviewed_at': reviewedAt?.toIso8601String(),
        'creation': createdAt?.toIso8601String(),
        'is_local': isLocal,
        'local_error': localError,
      };
}
