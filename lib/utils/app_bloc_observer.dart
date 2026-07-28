import 'package:bloc/bloc.dart';
import 'dart:developer';

class AppBlocObserver extends BlocObserver {
  @override
  void onCreate(BlocBase bloc) {
    super.onCreate(bloc);
    log('✅ Created: ${bloc.runtimeType}');
  }

  @override
  void onChange(BlocBase bloc, Change change) {
    super.onChange(bloc, change);
    log('🔄 ${bloc.runtimeType}: $change');
  }

  @override
  void onClose(BlocBase bloc) {
    super.onClose(bloc);
    log('❌ Closed: ${bloc.runtimeType}');
  }
}