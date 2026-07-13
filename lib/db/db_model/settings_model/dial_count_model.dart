class DialCountModel {
  final int? id;
  final String userId;
  final String? panelSimNumber;
  final int? dialCount;
  final int? retryCount;
  final int createdAt;

  DialCountModel({
    this.id,
    required this.userId,
    this.panelSimNumber,
    this.dialCount,
    this.retryCount,
    required this.createdAt,
  });

  // Convert a DialCountModel into a Map. The keys must correspond to the column names in the database.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'panel_sim_number': panelSimNumber,
      'dial_count': dialCount,
      'retry_count': retryCount,
      'created_at': createdAt,
    };
  }

  // Extract a DialCountModel from a Map.
  factory DialCountModel.fromMap(Map<String, dynamic> map) {
    return DialCountModel(
      id: map['id'] as int?,
      userId: map['user_id'] as String,
      panelSimNumber: map['panel_sim_number'] as String?,
      dialCount: map['dial_count'] as int?,
      retryCount: map['retry_count'] as int?,
      createdAt: map['created_at'] as int,
    );
  }

  // Helper to create a new instance with updated values
  DialCountModel copyWith({
    int? id,
    String? userId,
    String? panelSimNumber,
    int? dialCount,
    int? retryCount,
    int? createdAt,
  }) {
    return DialCountModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      panelSimNumber: panelSimNumber ?? this.panelSimNumber,
      dialCount: dialCount ?? this.dialCount,
      retryCount: retryCount ?? this.retryCount,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}