import 'package:flutter_test/flutter_test.dart';
import 'package:magangku_mobile/core/api_client.dart';
import 'package:magangku_mobile/main.dart';
import 'package:magangku_mobile/service/auth_service.dart';
import 'package:magangku_mobile/service/bookmark_service.dart';
import 'package:magangku_mobile/service/internship_service.dart';

void main() {
  testWidgets('MagangKuApp builds smoke test', (WidgetTester tester) async {
    final apiClient = ApiClient();
    final authService = AuthService(apiClient);
    final internshipService = InternshipService(apiClient);
    final bookmarkService = BookmarkService(apiClient);

    await tester.pumpWidget(
      MagangKuApp(
        authService: authService,
        apiClient: apiClient,
        internshipService: internshipService,
        bookmarkService: bookmarkService,
      ),
    );

    expect(find.text('magangKu'), findsOneWidget);
  });
}