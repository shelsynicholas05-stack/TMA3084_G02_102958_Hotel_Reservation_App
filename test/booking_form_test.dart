// test/booking_form_test.dart
// REQ-12: a guest can reserve a room only after entering valid details.
// One widget test per acceptance criterion (AC1-AC5), flutter_test only.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

// TODO: change 'hotel_reservation_app' if your package name in pubspec.yaml differs.
import 'package:hotel_reservation_app/booking_form_page.dart';
import 'package:hotel_reservation_app/hotel.dart';

const testHotels = <Hotel>[
  Hotel(
    id: 'test_hotel_001',
    name: 'Test Hotel',
    address: 'Kota Samarahan, Sarawak',
    description: 'A hotel used for automated testing.',
    price: 120.0,
    rating: 4.5,
    latitude: 1.4650,
    longitude: 110.4260,
    available: true,
  ),
];

// ---------------------------------------------------------------------------
// Adjust these to match the labels / messages in your BookingFormPage.
// ---------------------------------------------------------------------------
const nameLabel = 'Name';
const phoneLabel = 'Phone';
const checkInLabel = 'Check-in date';
const reserveLabel = 'Continue';
const nextScreenTitle = 'Choose Your Room';

// Error messages for the empty form (AC1). Only the AC2/AC3 messages were
// given in the criteria, so the other four are assumptions.
const nameRequiredError = 'Name must have at least 3 characters';
const phoneRequiredError = 'Use 10 or 11 digits, numbers only';
const checkInRequiredError = 'Please select a check-in date';
const policyRequiredError = 'Please accept the policy';

// Exact messages from AC2 and AC3.
const phoneInvalidError = 'Use 10 or 11 digits, numbers only';
const nameTooShortError = 'Name must have at least 3 characters';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------
Future<void> openForm(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      home: BookingFormPage(hotelStream: Stream<List<Hotel>>.value(testHotels)),
    ),
  );
  await tester.pumpAndSettle();
}

Finder fieldWithLabel(String label) =>
    find.widgetWithText(TextFormField, label);

Future<void> enterName(WidgetTester tester, String value) async {
  await tester.enterText(fieldWithLabel('Guest name'), value);
  await tester.pump();
}

Future<void> enterPhone(WidgetTester tester, String value) async {
  await tester.enterText(fieldWithLabel('Phone number'), value);
  await tester.pump();
}

/// Opens the date picker from the check-in button and confirms the date.
Future<void> pickCheckInDate(WidgetTester tester) async {
  await tester.tap(find.text('Choose check-in date'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> acceptPolicy(WidgetTester tester) async {
  await tester.tap(find.byType(CheckboxListTile));
  await tester.pump();
}

Future<void> tapContinue(WidgetTester tester) async {
  final button = find.text('Continue');
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------
void main() {
  testWidgets(
    'AC1: tapping Continue with every field empty shows errors for name, phone, check-in date, and policy',
    (tester) async {
      await openForm(tester);

      await tapContinue(tester);

      expect(find.text('Please enter your name'), findsOneWidget);
      expect(find.text('Please enter your phone number'), findsOneWidget);
      expect(find.text('Choose a check-in date'), findsOneWidget);
      expect(find.text('Please accept the hotel policy'), findsOneWidget);
    },
  );

  testWidgets(
    'AC2: phone with fewer than 10 digits shows "Use 10 or 11 digits, numbers only"',
    (tester) async {
      await openForm(tester);

      await enterName(tester, 'Alice');
      await enterPhone(tester, '012345'); // 6 digits
      await pickCheckInDate(tester);
      await acceptPolicy(tester);
      await tapContinue(tester);

      expect(find.text(phoneInvalidError), findsOneWidget);
      expect(find.text(nextScreenTitle), findsNothing);
    },
  );

  testWidgets(
    'AC3: name with fewer than 3 characters shows "Name must have at least 3 characters"',
    (tester) async {
      await openForm(tester);

      await enterName(tester, 'Al'); // 2 characters
      await enterPhone(tester, '0123456789');
      await pickCheckInDate(tester);
      await acceptPolicy(tester);
      await tapContinue(tester);

      expect(find.text(nameTooShortError), findsOneWidget);
      expect(find.text(nextScreenTitle), findsNothing);
    },
  );

  testWidgets(
    'AC4: valid name, phone, check-in date, and accepted policy opens Choose Your Room',
    (tester) async {
      await openForm(tester);

      await enterName(tester, 'Alice');
      await enterPhone(tester, '0123456789');
      await pickCheckInDate(tester);
      await acceptPolicy(tester);
      await tapContinue(tester);

      expect(find.text(nextScreenTitle), findsOneWidget);
      expect(find.byType(BookingFormPage), findsNothing);
      expect(find.text('Test Hotel'), findsOneWidget);
    },
  );

  testWidgets(
    'AC5: typing a valid name clears the error under the name field',
    (tester) async {
      await openForm(tester);

      // Produce the error first.
      await enterName(tester, 'Al');
      await tapContinue(tester);
      expect(find.text(nameTooShortError), findsOneWidget);

      // Now type a valid name; the error should disappear.
      await enterName(tester, 'Alice');
      await tester.pumpAndSettle();

      expect(find.text(nameTooShortError), findsNothing);
    },
  );
}
