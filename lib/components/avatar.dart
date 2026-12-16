
import 'package:flutter/material.dart';

class Avatar extends StatelessWidget {
  final String name;
  final String? status; 

  const Avatar({
    super.key,
    required this.name,
    this.status,
  });

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(' ')
        .where((part) => part.isNotEmpty)
        .map((part) => part[0])
        .join('')
        .substring(0, name.trim().split(' ').length > 1 ? 2 : 1)
        .toUpperCase();

    Color statusColor;
    switch (status) {
      case 'online':
        statusColor = const Color(0xFF10B981);
        break;
      case 'offline':
        statusColor = const Color(0xFF6B7280); 
        break;
      case 'away':
        statusColor = const Color(0xFFF59E0B); 
        break;
      default:
        statusColor = const Color(0xFF10B981);
    }

    return SizedBox(
      width: 48,
      height: 48,
      child: Stack(
        children: [
          
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFF3B82F6),
            ),
            child: Center(
              child: Text(
                initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          if (status != null)
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: statusColor,
                  // Cria o efeito de recorte visual usando uma borda da cor do card
                  border: Border.all(
                    color: const Color(0xFF111827), 
                    width: 2,
                  ),
                ),
              ),
            ),

        ],
      ),
    );
  }
}
