import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFF667eea);
  static const primaryDark = Color(0xFF764ba2);
  static const background = Color(0xFFF5F5F5);
  static const cardBackground = Colors.white;
  static const textPrimary = Color(0xFF212121);
  static const textSecondary = Color(0xFF757575);
  static const error = Color(0xFFdc3545);
  
  static const statusTaken = Color(0xFFd4edda);
  static const statusTakenText = Color(0xFF155724);
  static const statusPending = Color(0xFFfff3cd);
  static const statusPendingText = Color(0xFF856404);
  static const statusMissed = Color(0xFFf8d7da);
  static const statusMissedText = Color(0xFF721c24);

  static const gradient = LinearGradient(
    colors: [primary, primaryDark],
  );
}

class AppSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
}

class AppRadius {
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
}

class AppFontSize {
  static const small = 12.0;
  static const body = 14.0;
  static const bodyLarge = 15.0;
  static const medium = 16.0;
  static const large = 18.0;
  static const title = 20.0;
  static const heading = 28.0;
  static const display = 48.0;
}

class AppPadding {
  static const cardVertical = 10.0;
  static const cardHorizontal = 16.0;
  static const screenHorizontal = 20.0;
  static const screenVertical = 20.0;
}
