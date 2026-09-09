import 'package:di_cqur/model/common_model.dart';
import 'package:flutter/services.dart';

class FormValidators {
  FormValidators._(); // Private constructor

  // Only alphabets + space allowed
  static List<TextInputFormatter> textOnlyFormatter = [
    FilteringTextInputFormatter.allow(RegExp(r"[a-zA-Z\s]")),
  ];

  // Optional: Only alphabets (no space)
  static List<TextInputFormatter> textOnlyNoSpaceFormatter = [
    FilteringTextInputFormatter.allow(RegExp(r"[a-zA-Z]")),
  ];

  static List<TextInputFormatter> textNumberFormatter = [
    FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9\s\-_]')),
  ];

  // ================= EMAIL VALIDATION =================
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required';
    }

    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]+$');

    if (!emailRegex.hasMatch(value.trim())) {
      return 'Enter a valid email address';
    }

    return null;
  }

  static String? validateZoneCountInt(int? value) {
    if (value == null) {
      return 'Zone count is required';
    }

    if (value < 1 || value > 40) {
      return 'Zone count must be between 1 and 40';
    }

    return null;
  }

  static String? validateZoneCount(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Zone count is required';
    }

    final zone = int.tryParse(value.trim());

    if (zone == null) {
      return 'Only numbers are allowed';
    }

    if (zone < 1 || zone > 40) {
      return 'Zone count must be between 1 and 40';
    }

    return null;
  }

  static String? Function(String?) requiredField(
    String fieldName, {
    String? placeholder,
  }) {
    return (value) {
      if (value == null ||
          value.trim().isEmpty ||
          (placeholder != null && value == placeholder)) {
        return '$fieldName is required';
      }
      return null;
    };
  }

  static String? Function(PanelTypeInfo?) panelRequiredField(String fieldName) {
    return (value) {
      if (value == null ||
          value.label.trim().isEmpty ||
          value.label == "Select Device Type") {
        return '$fieldName is required';
      }
      return null;
    };
  }

  static String? validatePanelPin(String? value, String selectedSmsProtocol) {
    if (selectedSmsProtocol == 'Passcode' ||
        selectedSmsProtocol == 'ID-Passcode') {
      if (value == null || value.trim().isEmpty) {
        return 'Panel PIN is required';
      }

      final cleaned = value.trim();

      if (!RegExp(r'^[0-9]+$').hasMatch(cleaned)) {
        return 'Only digits are allowed';
      }

      if (cleaned.length > 4) {
        return 'Panel PIN must not be more than 4 digits';
      }
    }

    return null;
  }

  // ================= PANEL USER ID VALIDATION =================
  static String? validatePanelUserId(
    String? value,
    // String selectedSmsProtocol,
  ) {
    // if (selectedSmsProtocol == 'Passcode') {
    if (value == null || value.trim().isEmpty) {
      return 'Panel User Id is required';
    }

    final cleaned = value.trim();

    if (!RegExp(r'^[0-9]+$').hasMatch(cleaned)) {
      return 'Only digits are allowed';
    }

    if (cleaned.length > 2) {
      return 'Panel User Id must not be more than 2 digits';
    }
    return null;
    // }
    //return null;
  }

  // ================= MOBILE VALIDATION =================
  static String? validateMobile(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Mobile number is required';
    }

    final cleaned = value.trim();

    if (!RegExp(r'^[0-9]+$').hasMatch(cleaned)) {
      return 'Only digits are allowed';
    }

  // Mobile number must be 10, 13, or 15 digits
  if (cleaned.length != 10 && cleaned.length != 13 && cleaned.length != 15) {
    return 'Mobile number must be 10, 13 or 15 digits';
  }

    return null;
  }

  // static String? validateMobile(String? value) {
  //   if (value == null || value.trim().isEmpty) {
  //     return 'Mobile number is required';
  //   }
  //
  //   if (value.length != 10) {
  //     return 'Mobile number must be exactly 10 digits';
  //   }
  //
  //   return null;
  // }

  // ================= PASSCODE VALIDATION =================
  static String? validatePasscode(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Passcode is required';
    }

    if (value.length != 4) {
      return 'Passcode must be exactly 4 digits';
    }

    return null;
  }
}

class AppInputFormatters {
  AppInputFormatters._();

  // Mobile formatter (only digits, max 10)
  // static List<TextInputFormatter> mobileFormatter = [
  //   FilteringTextInputFormatter.digitsOnly,
  //   LengthLimitingTextInputFormatter(10),
  // ];
  static List<TextInputFormatter> delayCount = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(3),
    MaxValueFormatter(225), // ✅ updated
  ];
  static List<TextInputFormatter> mobileFormatter = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(15), 
  ];

  static List<TextInputFormatter> dialCount = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(1), // ✅ updated
  ];

  static List<TextInputFormatter> panelPin = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(4), // ✅ updated
  ];

  static List<TextInputFormatter> panelUserId = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(2), // ✅ updated
  ];

  // Passcode formatter (only digits, max 4)
  static List<TextInputFormatter> passcodeFormatter = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(4),
  ];

  // Email formatter (optional: prevent spaces)
  static List<TextInputFormatter> emailFormatter = [
    FilteringTextInputFormatter.deny(RegExp(r'\s')),
  ];
}

class MaxValueFormatter extends TextInputFormatter {
  final int max;

  MaxValueFormatter(this.max);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) {
      return newValue;
    }

    final int? value = int.tryParse(newValue.text);

    if (value == null) {
      return oldValue;
    }

    if (value > max) {
      return oldValue; // block input
    }

    return newValue;
  }
}
