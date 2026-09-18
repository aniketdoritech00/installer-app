class AppStrings {
  static final AppStrings instance = AppStrings._internal();

  factory AppStrings() {
    return instance;
  }

  AppStrings._internal();

  static const bool showBackButton = false;
}
