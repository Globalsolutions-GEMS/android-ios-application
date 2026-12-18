
import 'package:flutter/material.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/model/student_dashboard_model.dart';

// Blue profile card shown at the top of the student dashboard
class StudentProfileCard extends StatelessWidget {
  const StudentProfileCard({super.key, required this.profile});

  final StudentProfile profile;

  Widget _row(IconData icon, String text) {
    if (text.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(icon, size: 15, color: Colors.white70),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final photo = profile.photo;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0B1F4B), Color(0xFF0090E0)],
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x330B1F4B), blurRadius: 14, offset: Offset(0, 6)),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
            child: CircleAvatar(
              radius: 38,
              backgroundColor: const Color(0xFFE8EAF0),
              backgroundImage: photo != null ? MemoryImage(photo) : null,
              child: photo == null
                  ? const Icon(Icons.person_rounded, size: 40, color: Color(0xFF64748B))
                  : null,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                _row(Icons.badge_outlined, 'Roll no. ${profile.rollNumber}'),
                _row(Icons.school_outlined, profile.programme),
                _row(Icons.menu_book_outlined, profile.course),
                _row(Icons.email_outlined, profile.email),
              ],
            ),
          ),
        ],
      ),
    );
  }
}