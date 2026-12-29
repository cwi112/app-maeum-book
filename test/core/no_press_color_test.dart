import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maeum_book/core/core.dart';

/// 버튼 · 목록 줄을 누르고 있어도 색이 바뀌지 않는지, 누르기 전과 누르는 중의 화면을 픽셀로 비교한다.
void main() {
  final buttons = <String, Widget>{
    'FilledButton': FilledButton(onPressed: () {}, child: const Text('확인')),
    'OutlinedButton': OutlinedButton(onPressed: () {}, child: const Text('확인')),
    'TextButton': TextButton(onPressed: () {}, child: const Text('확인')),
    'IconButton': IconButton(onPressed: () {}, icon: const Icon(Icons.add)),
    'ListTile': Card(
      child: ListTile(title: const Text('메뉴'), onTap: () {}),
    ),
    'InkWell': Material(
      child: InkWell(onTap: () {}, child: const SizedBox(width: 100, height: 48)),
    ),
    'SegmentedButton': SegmentedButton<int>(
      segments: const [
        ButtonSegment(value: 0, label: Text('가')),
        ButtonSegment(value: 1, label: Text('나')),
      ],
      selected: const {0},
      onSelectionChanged: (_) {},
    ),
  };

  for (final MapEntry(key: name, value: button) in buttons.entries) {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      testWidgets('$name (${theme.brightness.name}): 누르고 있어도 색이 그대로', (tester) async {
        final boundary = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: RepaintBoundary(
              key: boundary,
              child: Scaffold(body: Center(child: button)),
            ),
          ),
        );
        await tester.pumpAndSettle();

        Future<List<int>> pixels() async {
          final render = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final bytes = await tester.runAsync(() async => (await render.toImage()).toByteData());
          return bytes!.buffer.asUint8List();
        }

        final before = await pixels();
        final gesture = await tester.startGesture(tester.getCenter(find.byWidget(button)) + const Offset(-10, 0));
        await tester.pump(const Duration(milliseconds: 150)); // 누름으로 판정될 때까지
        await tester.pump(const Duration(milliseconds: 200)); // 색이 다 나타날 때까지
        expect(await pixels(), before);
        await gesture.up();
        await tester.pumpAndSettle();
      });
    }
  }
}
