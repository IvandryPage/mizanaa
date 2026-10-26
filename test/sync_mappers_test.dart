import 'package:expense_tracker/classes/input_model.dart';
import 'package:expense_tracker/sync/sync_mappers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('isRemoteNewer', () {
    test('accepts a newer remote timestamp', () {
      expect(
        isRemoteNewer('2026-10-26T10:00:00.000Z', '2026-10-26T10:00:01.000Z'),
        isTrue,
      );
    });

    test('rejects equal and older remote timestamps', () {
      expect(
        isRemoteNewer('2026-10-26T10:00:00.000Z', '2026-10-26T10:00:00.000Z'),
        isFalse,
      );
      expect(
        isRemoteNewer('2026-10-26T10:00:01.000Z', '2026-10-26T10:00:00.000Z'),
        isFalse,
      );
    });

    test('accepts remote data when local has no timestamp', () {
      expect(isRemoteNewer(null, '2026-10-26T10:00:00.000Z'), isTrue);
      expect(isRemoteNewer('', '2026-10-26T10:00:00.000Z'), isTrue);
    });

    test('rejects missing remote timestamps', () {
      expect(isRemoteNewer('2026-10-26T10:00:00.000Z', null), isFalse);
      expect(isRemoteNewer('2026-10-26T10:00:00.000Z', ''), isFalse);
    });
  });

  group('shouldPushLocal', () {
    test('pushes when the local timestamp is newer or equal', () {
      expect(
        shouldPushLocal('2026-10-26T10:00:01.000Z', '2026-10-26T10:00:00.000Z'),
        isTrue,
      );
      expect(
        shouldPushLocal('2026-10-26T10:00:00.000Z', '2026-10-26T10:00:00.000Z'),
        isTrue,
      );
    });

    test('pushes when remote data is missing', () {
      expect(shouldPushLocal('2026-10-26T10:00:00.000Z', null), isTrue);
      expect(shouldPushLocal('2026-10-26T10:00:00.000Z', ''), isTrue);
    });

    test('does not push when the remote timestamp is newer', () {
      expect(
        shouldPushLocal('2026-10-26T10:00:00.000Z', '2026-10-26T10:00:01.000Z'),
        isFalse,
      );
    });
  });

  test('maps transactions to and from remote documents', () {
    final model = InputModel(
      uuid: 'transaction-1',
      type: 'expense',
      amount: 12.5,
      category: 'Food & Beverages',
      categoryId: 'default:food',
      description: 'Lunch',
      date: '26/10/2026',
      time: '13:30',
      occurredAt: '2026-10-26T13:30:00.000',
      createdAt: '2026-10-26T13:30:00.000Z',
      updatedAt: '2026-10-26T13:31:00.000Z',
      currencyCode: 'USD',
      exchangeRate: 1.0,
      baseAmount: 12.5,
      latitude: 1.25,
      longitude: 2.5,
      placeName: 'Cafe',
      placeId: 'place-1',
    );

    final remote = transactionToRemote(model);
    expect(remote['type'], 'expense');
    expect(remote['amount'], 12.5);
    expect(remote['categoryId'], 'default:food');
    expect(remote['occurredAt'], '2026-10-26T13:30:00.000');
    expect(remote['placeName'], 'Cafe');

    final parsed = transactionFromRemote('transaction-1', remote);
    expect(parsed.uuid, 'transaction-1');
    expect(parsed.amount, 12.5);
    expect(parsed.categoryId, 'default:food');
    expect(parsed.date, '26/10/2026');
    expect(parsed.time, '13:30');
    expect(parsed.updatedAt, '2026-10-26T13:31:00.000Z');
    expect(parsed.dirty, 0);
  });

  test('derives legacy date and time fields from occurredAt', () {
    final remote = {
      'type': 'income',
      'amount': 50,
      'category': 'Salary',
      'occurredAt': '2026-03-05T09:07:00.000',
      'updatedAt': '2026-03-05T09:07:00.000Z',
    };

    final parsed = transactionFromRemote('transaction-2', remote);
    expect(parsed.date, '05/03/2026');
    expect(parsed.time, '09:07');
  });

  test('maps category rows to and from remote documents', () {
    final row = <String, Object?>{
      'id': 'default:food',
      'name': 'Food & Beverages',
      'type': 'expense',
      'group_name': 'Food & Beverages',
      'parent_id': null,
      'is_parent': 1,
      'icon_key': 'restaurant',
      'icon_code_point': 0xe56c,
      'icon_font_package': null,
      'icon_font_family': 'MaterialIcons',
      'description': 'Meals',
      'sort_order': 0,
      'parent_order': 0,
      'created_at': '2026-10-26T10:00:00.000Z',
      'updated_at': '2026-10-26T10:01:00.000Z',
      'deleted_at': null,
      'dirty': 1,
    };

    final remote = categoryRowToRemote(row);
    expect(remote['isParent'], isTrue);
    expect(remote['groupName'], 'Food & Beverages');
    expect(remote['iconKey'], 'restaurant');

    final local = categoryRemoteToLocal('default:food', remote);
    expect(local['id'], 'default:food');
    expect(local['group_name'], 'Food & Beverages');
    expect(local['is_parent'], 1);
    expect(local['sort_order'], 0);
    expect(local['dirty'], 0);
  });
}
