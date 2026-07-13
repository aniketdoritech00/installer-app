 String normalizePhone(String phone) {
// remove spaces, +, etc.
String cleaned = phone.replaceAll(RegExp(r'[^0-9]'), '');

// remove country code (India: 91)
if (cleaned.length > 10 && cleaned.startsWith('91')) {
cleaned = cleaned.substring(cleaned.length - 10);
}

return cleaned;
}