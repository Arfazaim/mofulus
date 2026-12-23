import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mofulus/core/storage/secure_token_storage.dart';
import 'package:mofulus/main.dart';

class _EmptyTokenStorage implements TokenStorage {
  @override
  Future<void> clear() async {}

  @override
  Future<String?> readAccessToken() async => null;

  @override
  Future<String?> readRefreshToken() async => null;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {}
}

void main() {
  testWidgets('Unauthenticated user is redirected to LoginScreen',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tokenStorageProvider.overrideWithValue(_EmptyTokenStorage()),
        ],
        child: const MoFulusApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Masuk ke MoFulus'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });
}
