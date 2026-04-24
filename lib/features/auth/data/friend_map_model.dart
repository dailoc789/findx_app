// class FriendMapModel {
//   final int id;
//   final String name;
//   final String email;
//   final String? avatar;
//   final double? latitude;
//   final double? longitude;

//   FriendMapModel({
//     required this.id,
//     required this.name,
//     required this.email,
//     this.avatar,
//     this.latitude,
//     this.longitude,
//   });

//   factory FriendMapModel.fromJson(Map<String, dynamic> json) {
//     return FriendMapModel(
//       id: json['id'],
//       name: json['name'] ?? '',
//       email: json['email'] ?? '',
//       avatar: json['avatar'],
//       latitude: json['latitude'] != null
//           ? double.tryParse(json['latitude'].toString())
//           : null,
//       longitude: json['longitude'] != null
//           ? double.tryParse(json['longitude'].toString())
//           : null,
//     );
//   }
// }


class FriendMapModel {
  final int id;
  final String name;
  final String email;
  final String? avatar;
  final double? latitude;
  final double? longitude;
  final int isOnline;
  final String? updatedAt;
  final String? lastSeen;

  FriendMapModel({
    required this.id,
    required this.name,
    required this.email,
    this.avatar,
    this.latitude,
    this.longitude,
    this.isOnline = 0,
    this.updatedAt,
    this.lastSeen,
  });

  factory FriendMapModel.fromJson(Map<String, dynamic> json) {
    return FriendMapModel(
      id: int.tryParse(json['id'].toString()) ?? 0,
      name: json['name'] ?? '',
      email: json['email'] ?? '',
      avatar: json['avatar'],
      latitude: json['latitude'] != null
          ? double.tryParse(json['latitude'].toString())
          : null,
      longitude: json['longitude'] != null
          ? double.tryParse(json['longitude'].toString())
          : null,
      isOnline: json['is_online'] == 1 ? 1 : 0,
      updatedAt: json['updated_at']?.toString(),
      lastSeen: json['last_seen']?.toString(),
    );
  }

  FriendMapModel copyWith({
    String? avatar,
    double? latitude,
    double? longitude,
    int? isOnline,
    String? updatedAt,
    String? lastSeen,
  }) {
    return FriendMapModel(
      id: id,
      name: name,
      email: email,
      avatar: avatar ?? this.avatar,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isOnline: isOnline ?? this.isOnline,
      updatedAt: updatedAt ?? this.updatedAt,
      lastSeen: lastSeen ?? this.lastSeen,
    );
  }
}