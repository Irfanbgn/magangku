class InternshipModel {
  final int id;
  final String companyName;
  final String position;
  final String category;
  final String location;
  final String description;
  final String requirements;
  final String? deadline;
  final String applyType;
  final String applyTarget;
  final String status;

  const InternshipModel({
    required this.id,
    required this.companyName,
    required this.position,
    required this.category,
    required this.location,
    required this.description,
    required this.requirements,
    this.deadline,
    required this.applyType,
    required this.applyTarget,
    required this.status,
  });

  bool get isOpen => status.toLowerCase() == 'open';

  factory InternshipModel.fromJson(Map<String, dynamic> json) {
    return InternshipModel(
      id: (json['id'] as num).toInt(),
      companyName: (json['company_name'] ?? '').toString(),
      position: (json['position'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      location: (json['location'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      requirements: (json['requirements'] ?? '').toString(),
      deadline: json['deadline']?.toString(),
      applyType: (json['apply_type'] ?? 'url').toString(),
      applyTarget: (json['apply_target'] ?? '').toString(),
      status: (json['status'] ?? 'open').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'company_name': companyName,
      'position': position,
      'category': category,
      'location': location,
      'description': description,
      'requirements': requirements,
      if (deadline != null && deadline!.isNotEmpty) 'deadline': deadline,
      'apply_type': applyType,
      'apply_target': applyTarget,
      'status': status,
    };
  }
}