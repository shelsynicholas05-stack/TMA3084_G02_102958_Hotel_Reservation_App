import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/hotel.dart';
import 'package:hotel_reservation_app/room_list_page.dart';
import 'package:hotel_reservation_app/room_type.dart';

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

Future<void> pumpRooms(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      home: RoomListPage(
        preferred: RoomPreference.family,
        guests: 4,
        checkIn: '20/12/2026',
        guestName: 'Test Guest',
        phoneNumber: '0123456789',
        checkInDate: DateTime(2026, 12, 20),
        breakfast: true,
        hotelStream: Stream<List<Hotel>>.value(testHotels),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

List<ExpansionPanel> panels(WidgetTester tester) {
  return tester
      .widget<ExpansionPanelList>(find.byType(ExpansionPanelList))
      .children;
}

void main() {
  testWidgets('the preferred room starts open', (tester) async {
    await pumpRooms(tester);
    expect(find.text('Choose Your Room'), findsOneWidget);
    expect(find.text('Check-in 20/12/2026'), findsOneWidget);
    expect(find.text('4 guests'), findsOneWidget);
    expect(panels(tester).map((p) => p.isExpanded), [false, false, true]);
  });

  testWidgets('tapping a collapsed header opens that panel', (tester) async {
    await pumpRooms(tester);
    await tester.tap(find.text('Single Room'));
    await tester.pumpAndSettle();
    expect(panels(tester).map((p) => p.isExpanded), [true, false, true]);
  });
}
