class PanelUserModel {
  final int? id;
  final String? userId;
  final String panelSimNumber;
  final String? name;
  final int? panelCode;
  final String phoneNo;
  final String? userType;
  final int? userTypeIndex;
  final String? receiverGroup;
  final String createdAt;

  PanelUserModel({
    this.id,
    this.userId,
    required this.panelSimNumber,
    this.name,
    required this.phoneNo,
    this.userType,
    this.userTypeIndex,
    this.receiverGroup,
    required this.createdAt,
    this.panelCode,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'panel_sim_number': panelSimNumber,
      'name': name,
      'phone_no': phoneNo,
      'user_type': userType,
      'userTypeIndex': userTypeIndex,
      'receiver_group': receiverGroup,
      'created_at': createdAt,
      'code_id': panelCode,
    };
  }
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'panel_sim_number': panelSimNumber,
      'name': name,
      'phone_no': phoneNo,
      'user_type': userType,
      'userTypeIndex': userTypeIndex,
      'receiver_group': receiverGroup,
      'created_at': createdAt,
      'code_id': panelCode,
    };
  }
  factory PanelUserModel.fromMap(Map<String, dynamic> map) {
    return PanelUserModel(
      id: map['id'],
      userId: map['user_id'],
      panelSimNumber: map['panel_sim_number'],
      name: map['name'],
      phoneNo: map['phone_no'],
      userType: map['user_type'],
      userTypeIndex: map['userTypeIndex'],
      receiverGroup: map['receiver_group'],
      createdAt: map['created_at'],
      panelCode: map['code_id'],
    );
  }
}
