import 'package:chapter/features/admin/data/admin_repository.dart';
import 'package:chapter/features/admin/domain/admin_models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_catalog.dart';

void main() {
  late FakeCatalogRemote remote;
  late AdminRepository repo;

  setUp(() {
    remote = FakeCatalogRemote();
    remote.handlers['adminUpsertWork'] = (_) => {
      'work': {'id': 'hc'},
    };
    repo = AdminRepository(remote);
  });

  test('correcting a Hardcover book still uses adminUpsertWork', () async {
    final id = await repo.correctBook(const AdminBookInput(pageCount: 410), workId: 'w1');
    expect(id, 'hc');
    expect(remote.calls.single.$1, 'adminUpsertWork');
    expect(remote.calls.single.$2, {
      'workId': 'w1',
      'fields': {'pageCount': 410},
    });
  });

  test('stats include how many books, authors and series your catalogue has', () {
    final s = AdminStats.fromJson({'chapterBooks': 12, 'chapterAuthors': 4, 'chapterSeries': 2});
    expect((s.chapterBooks, s.chapterAuthors, s.chapterSeries), (12, 4, 2));
    final empty = AdminStats.fromJson({});
    expect((empty.chapterBooks, empty.chapterAuthors, empty.chapterSeries), (0, 0, 0));
  });
}
