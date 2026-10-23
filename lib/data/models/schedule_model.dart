import 'dart:convert';

class ScheduleModel {
  final int id;
  final String device;
  final int onTime;
  final int offTime;
  final List<String> days;
  final bool isActive;

  ScheduleModel({
    required this.id,
    required this.device,
    required this.onTime,
    required this.offTime,
    required this.days,
    required this.isActive,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'device': device,
    'onTime': onTime,
    'offTime': offTime,
    'days': days,
    'isActive': isActive,
  };

  factory ScheduleModel.fromJson(Map<String, dynamic> json) {
    return ScheduleModel(
      id: json['id'],
      device: json['device'],
      onTime: json['onTime'],
      offTime: json['offTime'],
      days: List<String>.from(json['days']),
      isActive: json['isActive'],
    );
  }

  static String encode(List<ScheduleModel> schedules) =>
      jsonEncode(schedules.map((e) => e.toJson()).toList());

  static List<ScheduleModel> decode(String data) =>
      (jsonDecode(data) as List)
          .map((e) => ScheduleModel.fromJson(e))
          .toList();
}