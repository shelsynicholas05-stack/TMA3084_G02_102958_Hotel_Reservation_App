import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:free_map/free_map.dart';

import 'package:hotel_reservation_app/hotel.dart';
import 'package:hotel_reservation_app/map_page.dart';

// Simulated hotel records for automated testing.
const testHotels = <Hotel>[
  Hotel(
    id: 'hotel_001',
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
    id: 'hotel_002',
    name: 'University Garden Hotel',
    address: 'Kota Samarahan, Sarawak',
    description: 'Affordable accommodation for visitors.',
    price: 95.0,
    rating: 4.2,
    latitude: 1.4660,
    longitude: 110.4280,
    available: true,
  ),
  Hotel(
    id: 'hotel_003',
    name: 'Samarahan Riverside Hotel',
    address: 'Kota Samarahan, Sarawak',
    description: 'Family-friendly accommodation.',
    price: 180.0,
    rating: 4.7,
    latitude: 1.4630,
    longitude: 110.4300,
    available: true,
  ),
];

const unavailableHotel = Hotel(
  id: 'unavailable_hotel',
  name: 'Unavailable Hotel',
  address: 'Kota Samarahan, Sarawak',
  description: 'This hotel is unavailable.',
  price: 80.0,
  rating: 4.0,
  latitude: 1.4650,
  longitude: 110.4260,
  available: false,
);

const invalidHotel = Hotel(
  id: 'invalid_hotel',
  name: 'Invalid Location Hotel',
  address: 'Unknown',
  description: 'Hotel with invalid coordinates.',
  price: 100.0,
  rating: 4.0,
  latitude: 100.0,
  longitude: 200.0,
  available: true,
);

// Open map without Firebase or MapTiler requests.
Future<void> openMap(
  WidgetTester tester, {
  List<Hotel> hotels = testHotels,
  Stream<List<Hotel>>? hotelStream,
  Future<LatLng> Function()? locationProvider,
  String apiKey = 'test-api-key',
  bool settle = true,
}) async {
  tester.view.physicalSize = const Size(1000, 1200);
  tester.view.devicePixelRatio = 1.0;

  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MaterialApp(
      home: MapPage(
        apiKey: apiKey,
        showMapTiles: false,
        hotelStream: hotelStream ?? Stream<List<Hotel>>.value(hotels),
        locationProvider: locationProvider,
      ),
    ),
  );

  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

// Press Locate Me button.
Future<void> tapLocateMe(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('locate-me-button')));

  await tester.pumpAndSettle();
}

void main() {
  group('Hotel Map Tests', () {
    // Test 1
    testWidgets('Displays missing API key message', (tester) async {
      await openMap(tester, apiKey: '');

      expect(find.text('MapTiler API key is not configured.'), findsOneWidget);

      expect(find.byType(FlutterMap), findsNothing);
    });

    // Test 2
    testWidgets('Displays map and available hotel markers', (tester) async {
      await openMap(tester);

      expect(find.text('Hotel Map'), findsOneWidget);

      expect(find.text('Explore Nearby Hotels'), findsOneWidget);

      expect(find.text('UNIMAS, Kota Samarahan'), findsOneWidget);

      expect(find.byType(FlutterMap), findsOneWidget);

      expect(find.text('3 hotels'), findsOneWidget);

      expect(
        find.byKey(const ValueKey('hotel-marker-hotel_001')),
        findsOneWidget,
      );

      expect(
        find.byKey(const ValueKey('hotel-marker-hotel_002')),
        findsOneWidget,
      );

      expect(
        find.byKey(const ValueKey('hotel-marker-hotel_003')),
        findsOneWidget,
      );

      expect(find.text('Locate Me'), findsOneWidget);
    });

    // Test 3
    testWidgets('Hotel marker opens correct hotel details', (tester) async {
      await openMap(tester);

      await tester.tap(find.byKey(const ValueKey('hotel-marker-hotel_001')));

      await tester.pumpAndSettle();

      expect(find.text('Samarahan Stay Hotel'), findsOneWidget);

      expect(find.text('Kota Samarahan, Sarawak'), findsOneWidget);

      expect(find.text('4.5 / 5'), findsOneWidget);

      expect(find.text('RM 120.00'), findsOneWidget);

      expect(
        find.text('Comfortable accommodation near UNIMAS.'),
        findsOneWidget,
      );

      expect(find.text('Available hotel'), findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      expect(find.text('About this hotel'), findsNothing);
    });

    // Test 4
    testWidgets('Displays empty state when no hotels exist', (tester) async {
      await openMap(tester, hotels: const <Hotel>[]);

      expect(find.text('0 hotels'), findsOneWidget);

      expect(find.text('No available hotel locations found.'), findsOneWidget);

      expect(find.byType(FlutterMap), findsOneWidget);
    });

    // Test 5
    testWidgets('Displays hotel retrieval error gracefully', (tester) async {
      await openMap(
        tester,
        hotelStream: Stream<List<Hotel>>.error(
          Exception('Simulated Firestore error'),
        ),
      );

      expect(
        find.text('Unable to load hotels. Please try again.'),
        findsOneWidget,
      );

      expect(find.byType(FlutterMap), findsOneWidget);
    });

    // Test 6
    testWidgets('Excludes unavailable hotels and invalid coordinates', (
      tester,
    ) async {
      await openMap(
        tester,
        hotels: const <Hotel>[...testHotels, unavailableHotel, invalidHotel],
      );

      expect(find.text('3 hotels'), findsOneWidget);

      expect(
        find.byKey(const ValueKey('hotel-marker-unavailable_hotel')),
        findsNothing,
      );

      expect(
        find.byKey(const ValueKey('hotel-marker-invalid_hotel')),
        findsNothing,
      );
    });

    // Test 7
    testWidgets('Locate Me displays user and nearest hotel', (tester) async {
      await openMap(
        tester,
        locationProvider: () async {
          return const LatLng(1.4660, 110.4280);
        },
      );

      await tapLocateMe(tester);

      expect(
        find.byKey(const ValueKey('user-location-marker')),
        findsOneWidget,
      );

      expect(find.byKey(const ValueKey('nearest-hotel-card')), findsOneWidget);

      expect(find.text('Nearest available hotel'), findsOneWidget);

      expect(find.text('University Garden Hotel'), findsOneWidget);

      expect(find.text('0.00 km away'), findsOneWidget);

      expect(find.text('Straight-line distance'), findsOneWidget);

      expect(find.text('RM 95.00 / night'), findsOneWidget);

      expect(
        find.byTooltip('University Garden Hotel (Nearest hotel)'),
        findsOneWidget,
      );
    });

    // Test 8
    testWidgets('Nearest hotel details display distance', (tester) async {
      await openMap(
        tester,
        locationProvider: () async {
          return const LatLng(1.4660, 110.4280);
        },
      );

      await tapLocateMe(tester);

      await tester.tap(find.byKey(const ValueKey('view-nearest-hotel')));

      await tester.pumpAndSettle();

      expect(find.text('About this hotel'), findsOneWidget);

      expect(find.text('RM 95.00'), findsOneWidget);

      expect(
        find.text('0.00 km away (straight-line distance)'),
        findsOneWidget,
      );

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      expect(find.text('About this hotel'), findsNothing);
    });

    // Test 9
    for (final permanently in [false, true]) {
      final denial = LocationAccessException.denied(permanently: permanently);
      testWidgets('Warning persists until retry succeeds (permanent: $permanently)',
          (tester) async {
        var attempts = 0;
        await openMap(
          tester,
          locationProvider: () async {
            if (attempts++ == 0) throw denial;
            return const LatLng(1.4660, 110.4280);
          },
        );

        final warning = find.textContaining('explore hotels manually');
        final marker = find.byKey(const ValueKey('user-location-marker'));
        expect(warning, findsNothing);

        await tapLocateMe(tester);
        await tester.pump(const Duration(seconds: 10));
        await tester.pumpAndSettle();

        expect(warning, findsOneWidget);
        expect(find.text(denial.message), findsOneWidget);
        expect(find.text('3 hotels'), findsOneWidget);
        expect(marker, findsNothing);
        expect(find.byKey(const ValueKey('nearest-hotel-card')), findsNothing);

        await tapLocateMe(tester);

        expect(warning, findsNothing);
        expect(marker, findsOneWidget);
        expect(find.byKey(const ValueKey('nearest-hotel-card')), findsOneWidget);
      });
    }

    // Test 10
    testWidgets('Location failure displays fallback message', (tester) async {
      await openMap(
        tester,
        locationProvider: () async {
          throw Exception('Simulated location failure');
        },
      );

      await tapLocateMe(tester);

      expect(
        find.text(
          'Unable to obtain your location. '
          'Please check your location settings and try again.',
        ),
        findsOneWidget,
      );

      expect(find.byType(FlutterMap), findsOneWidget);

      expect(find.text('Locate Me'), findsOneWidget);
    });

    // Test 11
    testWidgets('Zoom and reset controls change map camera', (tester) async {
      await openMap(tester);

      final map = tester.widget<FlutterMap>(find.byType(FlutterMap));

      final controller = map.mapController!;

      expect(controller.camera.zoom, closeTo(15.0, 0.01));

      await tester.tap(find.byKey(const ValueKey('zoom-in')));

      await tester.pumpAndSettle();

      expect(controller.camera.zoom, closeTo(16.0, 0.01));

      await tester.tap(find.byKey(const ValueKey('zoom-out')));

      await tester.pumpAndSettle();

      expect(controller.camera.zoom, closeTo(15.0, 0.01));

      await tester.tap(find.byKey(const ValueKey('zoom-in')));

      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('reset-map')));

      await tester.pumpAndSettle();

      expect(controller.camera.zoom, closeTo(15.0, 0.01));

      expect(controller.camera.center.latitude, closeTo(1.4650, 0.0001));

      expect(controller.camera.center.longitude, closeTo(110.4260, 0.0001));
    });

    // Test 12
    testWidgets('Locate Me works when no hotels are available', (tester) async {
      await openMap(
        tester,
        hotels: const <Hotel>[],
        locationProvider: () async {
          return const LatLng(1.4650, 110.4260);
        },
      );

      await tapLocateMe(tester);

      expect(
        find.byKey(const ValueKey('user-location-marker')),
        findsOneWidget,
      );

      expect(find.byKey(const ValueKey('nearest-hotel-card')), findsNothing);

      expect(find.text('No available hotel locations found.'), findsOneWidget);
    });

    // Test 13
    testWidgets('Locate Me shows loading state during request', (tester) async {
      final completer = Completer<LatLng>();

      await openMap(
        tester,
        locationProvider: () {
          return completer.future;
        },
      );

      await tester.tap(find.byKey(const ValueKey('locate-me-button')));

      await tester.pump();

      expect(find.text('Finding your location...'), findsOneWidget);

      final button = tester.widget<FilledButton>(
        find.byKey(const ValueKey('locate-me-button')),
      );

      expect(button.onPressed, isNull);

      completer.complete(const LatLng(1.4650, 110.4260));

      await tester.pumpAndSettle();

      expect(find.text('Locate Me'), findsOneWidget);

      expect(find.text('Nearest available hotel'), findsOneWidget);
    });

    // Test 14
    testWidgets('Displays loading state before hotel data arrives', (
      tester,
    ) async {
      final controller = StreamController<List<Hotel>>();

      addTearDown(controller.close);

      await openMap(tester, hotelStream: controller.stream, settle: false);

      expect(find.text('Loading hotels...'), findsOneWidget);

      controller.add(testHotels);

      await tester.pumpAndSettle();

      expect(find.text('Loading hotels...'), findsNothing);

      expect(find.text('3 hotels'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());

      await tester.pumpAndSettle();
    });

    // Test 15
    testWidgets('Unavailable hotel cannot be selected as nearest', (
      tester,
    ) async {
      await openMap(
        tester,

        // Do not use const here because testHotels[1]
        // is a list indexing expression.
        hotels: <Hotel>[unavailableHotel, invalidHotel, testHotels[1]],

        locationProvider: () async {
          return const LatLng(1.4650, 110.4260);
        },
      );

      await tapLocateMe(tester);

      expect(find.text('1 hotel'), findsOneWidget);

      expect(find.text('University Garden Hotel'), findsOneWidget);

      expect(find.text('0.25 km away'), findsOneWidget);

      expect(find.text('Unavailable Hotel'), findsNothing);

      expect(find.text('Invalid Location Hotel'), findsNothing);
    });
  });
}
