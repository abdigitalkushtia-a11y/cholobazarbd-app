import 'package:flutter_test/flutter_test.dart';

import 'package:jatriqo_admin/main.dart';

void main() {
  testWidgets('অ্যাডমিন প্যানেল খোলে আর ড্যাশবোর্ড দেখায়', (tester) async {
    await tester.pumpWidget(const AdminApp());
    expect(find.text('ড্যাশবোর্ড'), findsWidgets);
  });
}
