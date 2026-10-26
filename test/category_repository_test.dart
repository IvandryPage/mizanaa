import 'package:expense_tracker/classes/category_item.dart';
import 'package:expense_tracker/database_management/category_repository.dart';
import 'package:expense_tracker/utils/uuid.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('seeds defaults with stable ids', () {
    final repository = CategoryRepository()..seedDefaultsInMemory();

    expect(repository.parentExpenseItemNames, contains('Food & Beverages'));

    final food = repository.getItems('Food & Beverages');
    expect(food.first.isParent, isTrue);
    expect(food.first.id, 'default:food-beverages:parent');
    expect(food[1].id, 'default:food-beverages:item:food');

    final income = repository.getItems(CategoryRepository.incomeGroup);
    expect(income.any((item) => item.text == 'Salary'), isTrue);
    expect(income.any((item) => item.isParent), isFalse);
  });

  test('keeps supplied category ids and generates missing ids', () {
    final repository = CategoryRepository()..seedDefaultsInMemory();

    repository.saveItems('Transport', [
      CategoryItem(
        0,
        null,
        null,
        'Transport',
        '',
        id: 'transport-parent',
        isParent: true,
      ),
      CategoryItem(0, null, null, 'Fuel', ''),
    ]);

    final transport = repository.getItems('Transport');
    expect(transport.first.id, 'transport-parent');
    expect(transport[1].id, isNotNull);
    expect(transport[1].id, isNot(transport.first.id));
  });

  test('generates RFC 4122 version 4 ids', () {
    final id = newUuid();
    expect(
      RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      ).hasMatch(id),
      isTrue,
    );
  });
}
