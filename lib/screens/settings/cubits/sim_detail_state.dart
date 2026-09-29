part of 'sim_detail_cubit.dart';



abstract class SimDetailState {}

class SimDetailInitial extends SimDetailState {}

class SimDetailLoading extends SimDetailState {}

class SimDetailLoaded extends SimDetailState {
  final SimDetailModel? sims;

  SimDetailLoaded(this.sims);
}

class SimDetailError extends SimDetailState {
  final String message;

  SimDetailError(this.message);
}
