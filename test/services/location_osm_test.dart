import 'package:expense_tracker/services/nearby_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('suggestCategory', () {
    test('maps restaurant to Food & Beverages', () {
      expect(suggestCategory({'amenity': 'restaurant'}), 'Food & Beverages');
    });
    test('maps cafe to Food & Beverages', () {
      expect(suggestCategory({'amenity': 'cafe'}), 'Food & Beverages');
    });
    test('maps fast_food to Food & Beverages', () {
      expect(suggestCategory({'amenity': 'fast_food'}), 'Food & Beverages');
    });
    test('maps food_court to Food & Beverages', () {
      expect(suggestCategory({'amenity': 'food_court'}), 'Food & Beverages');
    });
    test('maps bar pub bakery to Food & Beverages', () {
      expect(suggestCategory({'amenity': 'bar'}), 'Food & Beverages');
      expect(suggestCategory({'amenity': 'pub'}), 'Food & Beverages');
      expect(suggestCategory({'amenity': 'bakery'}), 'Food & Beverages');
    });
    test('maps shop supermarket convenience bakery to Food & Beverages', () {
      expect(suggestCategory({'shop': 'supermarket'}), 'Food & Beverages');
      expect(suggestCategory({'shop': 'convenience'}), 'Food & Beverages');
      expect(suggestCategory({'shop': 'bakery'}), 'Food & Beverages');
    });
    test('maps transport tags', () {
      expect(suggestCategory({'amenity': 'fuel'}), 'Transport');
      expect(suggestCategory({'amenity': 'parking'}), 'Transport');
      expect(suggestCategory({'amenity': 'taxi'}), 'Transport');
      expect(suggestCategory({'amenity': 'bus_station'}), 'Transport');
      expect(suggestCategory({'amenity': 'railway_station'}), 'Transport');
    });
    test('maps shopping tags', () {
      expect(suggestCategory({'shop': 'clothes'}), 'Shopping');
      expect(suggestCategory({'shop': 'mall'}), 'Shopping');
      expect(suggestCategory({'shop': 'department_store'}), 'Shopping');
      expect(suggestCategory({'shop': 'electronics'}), 'Shopping');
      expect(suggestCategory({'shop': 'shoes'}), 'Shopping');
    });
    test('maps health tags', () {
      expect(suggestCategory({'amenity': 'pharmacy'}), 'Health');
      expect(suggestCategory({'amenity': 'hospital'}), 'Health');
      expect(suggestCategory({'amenity': 'clinic'}), 'Health');
      expect(suggestCategory({'amenity': 'doctors'}), 'Health');
      expect(suggestCategory({'amenity': 'dentist'}), 'Health');
      expect(suggestCategory({'leisure': 'fitness_centre'}), 'Health');
    });
    test('maps entertainment tags', () {
      expect(suggestCategory({'amenity': 'cinema'}), 'Entertainment');
      expect(suggestCategory({'amenity': 'theatre'}), 'Entertainment');
      expect(suggestCategory({'leisure': 'amusement'}), 'Entertainment');
      expect(suggestCategory({'leisure': 'park'}), 'Entertainment');
    });
    test('maps education tags', () {
      expect(suggestCategory({'amenity': 'school'}), 'Personal Development');
      expect(suggestCategory({'amenity': 'university'}), 'Personal Development');
      expect(suggestCategory({'amenity': 'library'}), 'Personal Development');
      expect(suggestCategory({'shop': 'books'}), 'Personal Development');
    });
    test('returns null for unknown', () {
      expect(suggestCategory({}), null);
    });
  });
}
