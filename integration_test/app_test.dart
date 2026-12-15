import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:hotel_reservation_app/booking_form_page.dart';
import 'package:hotel_reservation_app/hotel.dart';

const testHotels = <Hotel>[
  Hotel(
    id: 'integration_hotel_001',
    name: 'Samarahan Stay Hotel',
    address: 'Kota Samarahan, Sarawak',
    description: 'Comfortable accommodation near UNIMAS.',
    price: 120.0,
    rating: 4.5,
    latitude: 1.4650,
    longitude: 110.4260,
    available: true,
  ),
  Hotel(
    id: 'integration_hotel_002',
    name: 'University Garden Hotel',
    address: 'Kota Samarahan, Sarawak',
    description: 'Affordable accommodation near UNIMAS.',
    price: 95.0,
    rating: 4.2,
    latitude: 1.4702,
    longitude: 110.4395,
    available: true,
  ),
];

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Finder fieldWithLabel(String label) {
    return find.widgetWithText(TextFormField, label);
  }

  Future<void> openBookingForm(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        ),
        home: BookingFormPage(
          hotelStream: Stream<List<Hotel>>.value(testHotels),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  Future<void> tapContinue(WidgetTester tester) async {
    final continueButton = find.widgetWithText(FilledButton, 'Continue');

    await tester.ensureVisible(continueButton);
    await tester.tap(continueButton);
    await tester.pumpAndSettle();
  }

  group('Hotel Reservation App Integration Tests', () {
    testWidgets('IT-01: Booking form launches successfully', (tester) async {
      await openBookingForm(tester);

      expect(find.byType(BookingFormPage), findsOneWidget);
      expect(find.text('Book a Room'), findsOneWidget);
      expect(fieldWithLabel('Guest name'), findsOneWidget);
      expect(fieldWithLabel('Phone number'), findsOneWidget);
    });

    testWidgets('IT-02: Empty booking form displays validation errors', (
      tester,
    ) async {
      await openBookingForm(tester);

      await tapContinue(tester);

      expect(find.text('Please enter your name'), findsOneWidget);

      expect(find.text('Please enter your phone number'), findsOneWidget);

      expect(find.text('Choose a check-in date'), findsOneWidget);

      expect(find.text('Please accept the hotel policy'), findsOneWidget);

      expect(find.text('Choose Your Room'), findsNothing);
    });

    testWidgets('IT-03: Complete booking form and view available hotels', (
      tester,
    ) async {
      await openBookingForm(tester);

      // Enter guest name.
      final nameField = fieldWithLabel('Guest name');

      await tester.ensureVisible(nameField);
      await tester.enterText(nameField, 'Integration Test Guest');

      await tester.pumpAndSettle();

      // Enter phone number.
      final phoneField = fieldWithLabel('Phone number');

      await tester.ensureVisible(phoneField);
      await tester.enterText(phoneField, '0123456789');

      // Close the keyboard.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();

      // Select check-in date.
      final dateButton = find.widgetWithText(
        OutlinedButton,
        'Choose check-in date',
      );

      await tester.ensureVisible(dateButton);
      await tester.tap(dateButton);
      await tester.pumpAndSettle();

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      // Change the number of guests.
      final guestSlider = find.byType(Slider);

      await tester.ensureVisible(guestSlider);
      await tester.drag(guestSlider, const Offset(50, 0));

      await tester.pumpAndSettle();

      // Select Double room.
      final doubleRoom = find.text('Double');

      await tester.ensureVisible(doubleRoom);
      await tester.tap(doubleRoom);
      await tester.pumpAndSettle();

      // Enable breakfast.
      final breakfastSwitch = find.byType(SwitchListTile);

      await tester.ensureVisible(breakfastSwitch);
      await tester.tap(breakfastSwitch);
      await tester.pumpAndSettle();

      // Accept the hotel policy.
      final policyCheckbox = find.byType(CheckboxListTile);

      await tester.ensureVisible(policyCheckbox);
      await tester.tap(policyCheckbox);
      await tester.pumpAndSettle();

      // Continue to the hotel selection screen.
      await tapContinue(tester);

      // Verify successful navigation.
      expect(find.text('Choose Your Room'), findsOneWidget);

      expect(find.byType(BookingFormPage), findsNothing);

      // Verify that the available hotels are displayed.
      expect(find.text('Samarahan Stay Hotel'), findsOneWidget);

      expect(find.text('University Garden Hotel'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  });
}
