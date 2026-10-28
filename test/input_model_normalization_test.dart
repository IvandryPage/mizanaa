import 'package:flutter_test/flutter_test.dart';
import 'package:mizanaa/utils/constants.dart';
import 'package:mizanaa/models/input_model.dart';

void main() {
  test('inputModel handles optional fields on stored transactions', () {
    final normalized = inputModel(
      InputModel(
        type: 'Expense',
        amount: null,
        category: null,
        description: null,
      ),
    );

    expect(normalized.amount, 0);
    expect(normalized.category, isEmpty);
    expect(normalized.description, isEmpty);
  });
}
