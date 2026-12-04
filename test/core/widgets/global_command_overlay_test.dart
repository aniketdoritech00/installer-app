import 'package:di_cqur/core/di/injection_container.dart';
import 'package:di_cqur/core/theme/app_theme.dart';
import 'package:di_cqur/core/widgets/app_progress_indicators.dart';
import 'package:di_cqur/core/widgets/command_glass_button.dart';
import 'package:di_cqur/core/widgets/global_command_overlay.dart';
import 'package:di_cqur/domain/entities/command_key.dart';
import 'package:di_cqur/domain/entities/command_status.dart';
import 'package:di_cqur/domain/entities/pending_command.dart';
import 'package:di_cqur/domain/entities/site_entity.dart';
import 'package:di_cqur/domain/repositories/site_repository.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_cubit.dart';
import 'package:di_cqur/screens/command_execution/cubits/command_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSiteRepository implements ISiteRepository {
  final SiteEntity? site;

  _FakeSiteRepository(this.site);

  @override
  Future<SiteEntity?> getSiteById(int id) async => site;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCommandCubit extends Cubit<CommandState> implements CommandCubit {
  int? abortedCommandId;
  bool dismissed = false;

  _FakeCommandCubit(super.initialState);

  void emitCommand(PendingCommand? command) {
    emit(
      command == null
          ? const CommandState()
          : CommandState(activeCommand: command),
    );
  }

  @override
  Future<bool> abortCommand(int commandId) async {
    abortedCommandId = commandId;
    return true;
  }

  @override
  void dismissCommand() {
    dismissed = true;
    emit(const CommandState());
  }

  @override
  Future<void> onAppResumed() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const testSite = SiteEntity(
    id: 1,
    siteName: 'Main Warehouse',
    address: 'Block A',
    panelType: 'Fire Guard',
    panelModel: 'FG-01',
    panelUserID: '101',
    simNumber: '9876543210',
    smsProtocolType: 'TEXT',
    panelPin: '1234',
    timeZone: 'IST',
    businessHours: '9-6',
    contactPersonDetails: 'Admin',
    numberOfZone: '8',
    createdAt: '2026-01-01',
  );

  setUp(() async {
    await sl.reset();
    sl.registerSingleton<ISiteRepository>(_FakeSiteRepository(testSite));
  });

  tearDown(() async {
    await sl.reset();
  });

  Widget buildTestApp(
    _FakeCommandCubit cubit, {
    ThemeMode themeMode = ThemeMode.light,
  }) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      home: BlocProvider<CommandCubit>.value(
        value: cubit,
        child: const Scaffold(
          body: Column(
            children: [
              GlobalCommandOverlay(),
              Expanded(child: SizedBox()),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('renders empty overlay when no active command exists', (
    tester,
  ) async {
    final cubit = _FakeCommandCubit(const CommandState());
    await tester.pumpWidget(buildTestApp(cubit));
    await tester.pump();

    expect(find.byKey(const ValueKey('empty_overlay')), findsOneWidget);
    expect(find.text('Abort'), findsNothing);
    expect(find.text('Dismiss'), findsNothing);

    await cubit.close();
  });

  testWidgets(
    'renders queued and waiting states with CommandGlassButton abort confirmation',
    (tester) async {
      final now = DateTime.now().millisecondsSinceEpoch;
      final queuedCmd = PendingCommand(
        id: 42,
        panelId: 1,
        command: 'ARM',
        commandKey: CommandKey.arm,
        status: CommandStatus.queued,
        attempt: 0,
        maxAttempts: 3,
        createdAt: now,
      );

      final cubit = _FakeCommandCubit(CommandState(activeCommand: queuedCmd));
      await tester.pumpWidget(buildTestApp(cubit));
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Main Warehouse'), findsOneWidget);
      expect(find.text('ARM'), findsOneWidget);
      expect(find.text('Queued • Waiting to send'), findsOneWidget);
      expect(find.byType(AppLinearProgressIndicator), findsOneWidget);
      expect(find.byType(CommandGlassButton), findsOneWidget);
      expect(find.text('Abort'), findsOneWidget);

      cubit.emitCommand(
        queuedCmd.copyWith(
          status: CommandStatus.waiting,
          attempt: 1,
          lastSentAt: now,
          deadlineAt: now + 45000,
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('Attempt 1/3'), findsOneWidget);
      expect(find.byIcon(Icons.timer_outlined), findsOneWidget);
      expect(find.byType(AppLinearProgressIndicator), findsOneWidget);

      // Tap Abort -> confirmation dialog should appear; Cancel keeps command active.
      await tester.tap(find.byType(CommandGlassButton));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Abort Command?'), findsOneWidget);
      expect(
        find.text('Are you sure you want to abort "ARM" for Main Warehouse?'),
        findsOneWidget,
      );

      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Abort Command?'), findsNothing);
      expect(cubit.abortedCommandId, isNull);

      // Tap Abort again and confirm -> aborts command.
      await tester.tap(find.byType(CommandGlassButton));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Abort Command?'), findsOneWidget);

      await tester.tap(find.text('Abort').last);
      await tester.pump(const Duration(milliseconds: 600));
      expect(cubit.abortedCommandId, 42);

      await tester.pumpWidget(const SizedBox.shrink());
      await cubit.close();
    },
  );

  testWidgets('renders terminal states in dark mode and supports dismiss', (
    tester,
  ) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final successCmd = PendingCommand(
      id: 77,
      panelId: 1,
      command: 'STATUS',
      commandKey: CommandKey.healthCheck,
      status: CommandStatus.success,
      attempt: 1,
      maxAttempts: 3,
      createdAt: now,
      resolvedAt: now,
    );

    final cubit = _FakeCommandCubit(CommandState(activeCommand: successCmd));
    await tester.pumpWidget(buildTestApp(cubit, themeMode: ThemeMode.dark));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Executed successfully'), findsOneWidget);
    expect(find.text('STATUS'), findsOneWidget);
    expect(find.byType(CommandGlassButton), findsOneWidget);
    expect(find.text('Dismiss'), findsOneWidget);

    await tester.tap(find.byType(CommandGlassButton));
    await tester.pump(const Duration(milliseconds: 600));
    expect(cubit.dismissed, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await cubit.close();
  });
}
