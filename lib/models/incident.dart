class Incident {
  int? id;
  String type;
  String description;
  String? imageUrl;
  double? lat;
  double? lng;
  int timestampMillis;
  String userId;

  Incident({
    this.id,
    required this.type,
    required this.description,
    this.imageUrl,
    this.lat,
    this.lng,
    required this.timestampMillis,
    required this.userId,
  });

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'type': type,
      'description': description,
      'imageUrl': imageUrl,
      'lat': lat,
      'lng': lng,
      'timestamp': timestampMillis,
      'userId': userId,
    };
    if (id != null) map['id'] = id;
    return map;
  }

  factory Incident.fromMap(Map<String, dynamic> map) => Incident(
        id: map['id'] is int ? map['id'] as int : int.tryParse('${map['id']}'),
        type: map['type'] ?? '',
        description: map['description'] ?? '',
        imageUrl: map['imageUrl'] as String?,
        lat: map['lat'] != null ? (map['lat'] as num).toDouble() : null,
        lng: map['lng'] != null ? (map['lng'] as num).toDouble() : null,
        timestampMillis: map['timestamp'] is int
            ? map['timestamp'] as int
            : int.tryParse('${map['timestamp']}') ??
                DateTime.now().millisecondsSinceEpoch,
        userId: map['userId'] ?? '',
      );
}
