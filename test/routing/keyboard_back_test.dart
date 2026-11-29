import 'dart:async';

import 'package:comfy_list/features/appointments/presentation/providers/appointments_provider.dart';
import 'package:comfy_list/features/appointments/presentation/providers/appointments_state.dart';
import 'package:comfy_list/features/todo_lists/presentation/providers/todo_lists_provider.dart';
import 'package:comfy_list/features/todo_lists/presentation/providers/todo_lists_state.dart';
import 'package:comfy_list/features/todo_lists/presentation/screens/todo_lists_screen.dart';
import 'package:comfy_list/routing/app_router.dart';
import 'package:comfy_list/routing/routes.dart';
import 'package:comfy_list/shared/core/theme/app_theme.dart';
import 'package:comfy_list/shared/ui/navigation/keyboard_back_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/provider_scope.dart';
import '../helpers/test_helpers.dart';

class _Lists extends TodoListsNotifier {
  @override
  TodoListsState build() => const TodoListsData([]);
}

class _Appointments extends AppointmentsNotifier {
  @override
  AppointmentsState build() => const AppointmentsData([]);
}

void main() {
  for (final useArrow in [false, true]) {
    final action = useArrow ? 'la flecha Volver' : 'Atrás del sistema';
    for (final floating in [false, true]) {
      final mode = floating ? 'flotante' : 'acoplado';
      testWidgets('$action oculta el teclado $mode antes de salir del editor', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(400, 800);
        addTearDown(tester.view.reset);
        final visibility = StreamController<bool>();
        addTearDown(visibility.close);
        final container = createTestContainer(
          withInMemoryDb: true,
          authedUser: buildAuthUser(),
          extra: [
            androidImeVisibleProvider.overrideWith((ref) => visibility.stream),
            todoListsProvider.overrideWith(_Lists.new),
            appointmentsProvider.overrideWith(_Appointments.new),
          ],
        );
        final router = container.read(routerProvider);
        addTearDown(router.dispose);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              theme: AppTheme.light(),
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();
        router.push(Routes.todoListNew);
        await tester.pumpAndSettle();

        final field = find.byType(TextField);
        await tester.enterText(field, 'Borrador');
        if (floating) {
          visibility.add(true);
        } else {
          tester.view.viewInsets = const FakeViewPadding(bottom: 250);
        }
        await tester.pumpAndSettle();

        Future<void> back() async {
          if (useArrow) {
            await tester.tap(find.byTooltip('Volver'));
          } else {
            await tester.binding.handlePopRoute();
          }
          await tester.pumpAndSettle();
        }

        await back();
        expect(field, findsOneWidget);
        expect(tester.widget<TextField>(field).controller!.text, 'Borrador');
        expect(tester.testTextInput.isVisible, isFalse);

        // Android también puede ocultar el teclado conservando el foco.
        visibility.add(false);
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        await tester.showKeyboard(field);
        await back();
        expect(find.byType(TodoListsScreen), findsOneWidget);
      });
    }
  }
}
