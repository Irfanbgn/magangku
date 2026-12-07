import 'internship_model.dart';

class BookmarkModel {
  final int id;
  final int userId;
  final int internshipId;
  final InternshipModel? internship;

  const BookmarkModel({
    required this.id,
    required this.userId,
    required this.internshipId,
    this.internship,
  });

  factory BookmarkModel.fromJson(Map<String, dynamic> json) {
    return BookmarkModel(
      id: (json['id'] as num).toInt(),
      userId: (json['user_id'] as num).toInt(),
      internshipId: (json['internship_id'] as num).toInt(),
      internship: json['internship'] is Map<String, dynamic>
          ? InternshipModel.fromJson(json['internship'] as Map<String, dynamic>)
          : null,
    );
  }
}