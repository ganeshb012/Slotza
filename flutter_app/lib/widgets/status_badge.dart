import 'package:flutter/material.dart';

class StatusBadge extends StatelessWidget {
  final String status;
  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final s = status.toLowerCase();
    Color bg;
    Color fg;
    Color border;

    if (s == 'confirmed' || s == 'active') {
      bg = const Color(0xFFECFDF5);
      fg = const Color(0xFF047857);
      border = const Color(0xFFA7F3D0);
    } else if (s == 'pending') {
      bg = const Color(0xFFFFFBEB);
      fg = const Color(0xFFB45309);
      border = const Color(0xFFFDE68A);
    } else if (s == 'cancelled' || s == 'rejected') {
      bg = const Color(0xFFFFF1F2);
      fg = const Color(0xFFBE123C);
      border = const Color(0xFFFECDD3);
    } else {
      bg = const Color(0xFFF1F5F9);
      fg = const Color(0xFF334155);
      border = const Color(0xFFE2E8F0);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Text(
        status[0].toUpperCase() + status.substring(1),
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}
