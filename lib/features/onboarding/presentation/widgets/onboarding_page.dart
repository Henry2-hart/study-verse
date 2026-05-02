import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class OnboardingPage extends StatelessWidget {
  final String title;
  final String description;
  final String image;

  const OnboardingPage({
    super.key,
    required this.title,
    required this.description,
    required this.image,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [

          /// IMAGE
          Expanded(
            child: Center(
              child: Image.asset(
                image,
                width: double.infinity,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
              )
                  .animate()
                  .fadeIn(duration: 500.ms)
                  .scale(),
            ),
          ),

          const SizedBox(height: 20),

          /// TITLE
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ).animate().fadeIn(delay: 200.ms),

          const SizedBox(height: 12),

          /// DESCRIPTION
          Text(
            description,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
          ).animate().fadeIn(delay: 300.ms),

          const SizedBox(height: 40),
        ],
      ),
    );
  }
}
