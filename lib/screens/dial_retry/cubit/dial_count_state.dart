import 'package:equatable/equatable.dart';

class DialCountState extends Equatable {
  final int dialCount;
  final int retryCount;
  final bool isLoading;
  final bool isSaving;
  final String? errorMessage;
  final String? successMessage;

  const DialCountState({
    this.dialCount = 2,
    this.retryCount = 5,
    this.isLoading = true,
    this.isSaving = false,
    this.errorMessage,
    this.successMessage,
  });

  DialCountState copyWith({
    int? dialCount,
    int? retryCount,
    bool? isLoading,
    bool? isSaving,
    String? errorMessage,
    String? successMessage,
  }) {
    return DialCountState(
      dialCount: dialCount ?? this.dialCount,
      retryCount: retryCount ?? this.retryCount,
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: errorMessage,
      successMessage: successMessage,
    );
  }

  @override
  List<Object?> get props => [
        dialCount,
        retryCount,
        isLoading,
        isSaving,
        errorMessage,
        successMessage,
      ];
}
