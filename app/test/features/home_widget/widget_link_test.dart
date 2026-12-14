import 'package:chapter/app/router/routes.dart';
import 'package:chapter/features/home_widget/application/widget_link.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the links widgets build open the matching screens', () {
    expect(WidgetLink.parse(WidgetLink.book('w-1')), WidgetOpenRoute(AppRoutes.book('id:w-1')));
    expect(WidgetLink.parse(WidgetLink.shelf('s-1')), WidgetOpenRoute(AppRoutes.shelf('s-1')));
    expect(WidgetLink.parse(WidgetLink.progress('w-1')), const WidgetUpdateProgress('w-1'));
    expect(WidgetLink.parse(WidgetLink.read('w-1')), const WidgetStartSession('w-1'));
    // As the Android widgets write them (Uri.encode on the id).
    expect(
      WidgetLink.parse(Uri.parse('chapter://read/ol%3AOL1W')),
      const WidgetStartSession('ol:OL1W'),
    );
    expect(WidgetLink.parse(WidgetLink.session), const WidgetOpenRoute(AppRoutes.session));
    expect(WidgetLink.parse(WidgetLink.library), const WidgetOpenRoute(AppRoutes.library));
    expect(WidgetLink.parse(WidgetLink.goals), const WidgetOpenRoute(AppRoutes.goals));
    expect(WidgetLink.parse(Uri.parse('chapter://goals')), const WidgetOpenRoute(AppRoutes.goals));
    expect(
      WidgetLink.parse(WidgetLink.shelf('favorites')),
      WidgetOpenRoute(AppRoutes.shelf('favorites')),
    );
  });

  test('anything else opens Home', () {
    for (final link in [
      null,
      Uri.parse('https://chapter.example/book/w-1'),
      Uri.parse('chapter://admin'),
      Uri.parse('chapter://book'),
      Uri.parse('chapter://book/'),
      Uri.parse('chapter://book/a/b'),
      Uri.parse('chapter://session/extra'),
      Uri.parse('chapter://goals/g1'),
      Uri.parse('chapter://read'),
      Uri.parse('chapter://delete-account'),
      Uri.parse('chapter:'),
    ]) {
      expect(WidgetLink.parse(link), const WidgetHome(), reason: '$link');
    }
  });
}
