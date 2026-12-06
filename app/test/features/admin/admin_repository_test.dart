import 'package:chapter/features/admin/data/admin_repository.dart';
import 'package:chapter/features/admin/domain/admin_models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_catalog.dart';

void main() {
  late FakeCatalogRemote remote;
  late AdminRepository repo;

  setUp(() {
    remote = FakeCatalogRemote();
    remote.handlers['chapterUpsertBook'] = (_) => {
      'work': {'id': 'mine'},
    };
    remote.handlers['adminUpsertWork'] = (_) => {
      'work': {'id': 'hc'},
    };
    repo = AdminRepository(remote);
  });

  test('adding a book goes to your own catalogue, with its series and first edition', () async {
    final id = await repo.addBook(
      const AdminBookInput(
        title: 'The Deal',
        authors: ['Elle Kennedy'],
        seriesName: 'Off-Campus',
        seriesPosition: 1,
        isbn: '0306406152',
        format: 'audiobook',
      ),
    );
    expect(id, 'mine');
    expect(remote.calls.single.$1, 'chapterUpsertBook');
    expect(remote.calls.single.$2, {
      'fields': {
        'title': 'The Deal',
        'authors': ['Elle Kennedy'],
        'series': [
          {'name': 'Off-Campus', 'position': 1.0},
        ],
        'edition': {'isbn': '0306406152', 'format': 'audiobook'},
      },
    });
  });

  test('a book without an ISBN or publisher has no first edition', () async {
    await repo.addBook(const AdminBookInput(title: 'T'));
    expect(remote.calls.single.$2, {
      'fields': {'title': 'T'},
    });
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

  test('stats include how many books your catalogue has', () {
    expect(AdminStats.fromJson({'chapterBooks': 12}).chapterBooks, 12);
    expect(AdminStats.fromJson({}).chapterBooks, 0);
  });
}
