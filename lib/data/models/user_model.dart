
class UserModel {
  final int? id;
  final String name;
  final String email;
  final String userId;
  final String phoneNo;
  final String company;
  final String address;
  final String password; // NEW

  UserModel({
    this.id,
    required this.name,
    required this.email,
    required this.userId,
    required this.phoneNo,
    required this.company,
    required this.address,
    required this.password,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'email': email,
    'user_id':userId,
    'phone_no': phoneNo,
    'company': company,
    'address': address,
    'password': password,
  };

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] is int
          ? map['id']
          : int.tryParse(map['id']?.toString() ?? ''),
      name: map['name'],
      email: map['email'],
      userId: map['user_id'],
      phoneNo: map['phone_no'],
      company: map['company'],
      address: map['address'],
      password: map['password'],
    );
  }
}
