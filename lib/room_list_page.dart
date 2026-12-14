import 'package:material_ui/material_ui.dart';

import 'room_type.dart';
import 'hotel.dart';
import 'hotel_service.dart';
import 'reservation_service.dart';

class RoomListPage extends StatefulWidget {
  const RoomListPage({
    super.key,
    required this.preferred,
    required this.guests,
    required this.checkIn,
    required this.guestName,
    required this.phoneNumber,
    required this.checkInDate,
    required this.breakfast,
    this.hotelStream,
  });

  final RoomPreference preferred;
  final int guests;
  final String checkIn;
  final String guestName;
  final String phoneNumber;
  final DateTime checkInDate;
  final bool breakfast;
  final Stream<List<Hotel>>? hotelStream;

  @override
  State<RoomListPage> createState() => _RoomListPageState();
}

class _RoomListPageState extends State<RoomListPage> {
  late final List<RoomType> _rooms;
  late final Stream<List<Hotel>> _hotelStream;

  String? _selectedHotelId;

  bool _isSaving = false;
  bool _isConfirming = false;
  bool _reservationCompleted = false;

  @override
  void initState() {
    super.initState();

    _rooms = buildRooms(widget.preferred);
    _hotelStream = widget.hotelStream ?? HotelService().getHotels();
  }

  String get _roomName {
    switch (widget.preferred) {
      case RoomPreference.single:
        return 'Single';
      case RoomPreference.double:
        return 'Double';
      case RoomPreference.family:
        return 'Family';
    }
  }

  void _selectHotel(Hotel hotel) {
    if (_isSaving || _isConfirming || _reservationCompleted) {
      return;
    }

    setState(() {
      _selectedHotelId = hotel.id;
    });

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('${hotel.name} selected')));
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmReservation(Hotel hotel) async {
    if (_isSaving || _isConfirming || _reservationCompleted) {
      return;
    }

    setState(() {
      _isConfirming = true;
    });

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm Reservation'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Please review your booking details.'),

              const SizedBox(height: 12),
              const Divider(),

              _detailRow('Hotel', hotel.name),

              _detailRow('Guest name', widget.guestName),

              _detailRow('Phone number', widget.phoneNumber),

              _detailRow('Check-in', widget.checkIn),

              _detailRow('Guests', widget.guests.toString()),

              _detailRow('Room type', _roomName),

              _detailRow(
                'Breakfast',
                widget.breakfast ? 'Included' : 'Not included',
              ),

              _detailRow(
                'Price per night',
                'RM${hotel.price.toStringAsFixed(2)}',
              ),

              const Divider(),
            ],
          ),
        ),
        actions: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(100, 44)),
                onPressed: () {
                  Navigator.pop(dialogContext, false);
                },
                child: const Text('Cancel'),
              ),

              const SizedBox(width: 12),

              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(100, 44)),
                onPressed: () {
                  Navigator.pop(dialogContext, true);
                },
                child: const Text('Confirm'),
              ),
            ],
          ),
        ],
      ),
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _isConfirming = false;
    });

    if (confirmed != true) {
      return;
    }

    await _saveReservation(hotel);
  }

  Future<void> _saveReservation(Hotel hotel) async {
    if (_isSaving || _reservationCompleted) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final reservationId = await ReservationService().createReservation(
        hotel: hotel,
        guestName: widget.guestName,
        phoneNumber: widget.phoneNumber,
        checkIn: widget.checkInDate,
        guests: widget.guests,
        roomType: widget.preferred.name,
        breakfast: widget.breakfast,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _reservationCompleted = true;
      });

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.teal, size: 30),
              SizedBox(width: 10),
              Expanded(child: Text('Booking Successful')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your reservation at ${hotel.name} '
                'has been successfully confirmed.',
              ),

              const SizedBox(height: 16),

              const Text(
                'Reservation ID',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 6),

              SelectableText(reservationId),
            ],
          ),
          actions: [
            Center(
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      );

      if (!mounted) {
        return;
      }

      Navigator.pop(context);
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to save reservation. '
            'Please try again.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Widget _buildHotelCard(Hotel hotel) {
    final isSelected = _selectedHotelId == hotel.id;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isSelected ? Colors.teal : Colors.transparent,
          width: 2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.hotel,
                    size: 32,
                    color: Colors.teal.shade700,
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hotel.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            size: 16,
                            color: Colors.teal,
                          ),

                          const SizedBox(width: 4),

                          Expanded(
                            child: Text(
                              hotel.address,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 6),

                      Row(
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 18),

                          const SizedBox(width: 4),

                          Text(hotel.rating.toStringAsFixed(1)),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            Text(hotel.description, style: const TextStyle(fontSize: 14)),

            const SizedBox(height: 12),

            const Divider(),

            const SizedBox(height: 8),

            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'RM${hotel.price.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.teal.shade700,
                        ),
                      ),

                      const Text('Per night', style: TextStyle(fontSize: 12)),
                    ],
                  ),
                ),

                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(110, 44),
                    backgroundColor: isSelected
                        ? Colors.teal.shade800
                        : Colors.teal.shade600,
                  ),
                  onPressed: _isSaving || _isConfirming || _reservationCompleted
                      ? null
                      : () {
                          _selectHotel(hotel);
                        },
                  child: Text(isSelected ? 'Selected' : 'Select Hotel'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHotelList() {
    return StreamBuilder<List<Hotel>>(
      stream: _hotelStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: Text(
                'Unable to load hotels. Please try again.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final hotels = snapshot.data ?? [];

        if (hotels.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('No available hotels found.')),
          );
        }

        Hotel? selectedHotel;

        for (final hotel in hotels) {
          if (hotel.id == _selectedHotelId) {
            selectedHotel = hotel;
            break;
          }
        }

        final selected = selectedHotel;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final hotel in hotels) _buildHotelCard(hotel),

            const SizedBox(height: 8),

            if (selected != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.teal.shade200),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.teal),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Selected Hotel',
                            style: TextStyle(
                              color: Colors.teal,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 4),

                          Text(
                            selected.name,
                            style: const TextStyle(
                              color: Colors.black87,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 16),

            FilledButton(
              onPressed:
                  selected == null ||
                      _isSaving ||
                      _isConfirming ||
                      _reservationCompleted
                  ? null
                  : () {
                      _confirmReservation(selected);
                    },
              child: _isSaving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      _reservationCompleted
                          ? 'Reservation Confirmed'
                          : 'Confirm Reservation',
                    ),
            ),

            if (selected == null)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Please select a hotel to continue.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12),
                ),
              ),

            const SizedBox(height: 16),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final guestText = widget.guests == 1
        ? '1 guest'
        : '${widget.guests} guests';

    return PopScope(
      canPop: !_isSaving,
      child: Scaffold(
        appBar: AppBar(title: const Text('Choose Your Room')),

        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOut,
                builder: (context, value, child) => Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, 20 * (1 - value)),
                    child: child,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.teal.shade600, Colors.teal.shade300],
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Your Stay Details',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 12),

                        Row(
                          children: [
                            const Icon(Icons.person, color: Colors.white),

                            const SizedBox(width: 8),

                            Expanded(
                              child: Text(
                                widget.guestName,
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),

                        Row(
                          children: [
                            const Icon(
                              Icons.calendar_month,
                              color: Colors.white,
                            ),

                            const SizedBox(width: 8),

                            Expanded(
                              child: Text(
                                'Check-in ${widget.checkIn}',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),

                        Row(
                          children: [
                            const Icon(Icons.people, color: Colors.white),

                            const SizedBox(width: 8),

                            Text(
                              guestText,
                              style: const TextStyle(color: Colors.white),
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),

                        Row(
                          children: [
                            const Icon(Icons.hotel, color: Colors.white),

                            const SizedBox(width: 8),

                            Text(
                              '$_roomName Room',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ],
                        ),

                        const SizedBox(height: 8),

                        Row(
                          children: [
                            const Icon(Icons.restaurant, color: Colors.white),

                            const SizedBox(width: 8),

                            Text(
                              widget.breakfast
                                  ? 'Breakfast included'
                                  : 'Breakfast not included',
                              style: const TextStyle(color: Colors.white),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const Padding(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Text(
                  'Room Types',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ExpansionPanelList(
                  expansionCallback: (int index, bool isExpanded) {
                    setState(() {
                      _rooms[index].isExpanded = !_rooms[index].isExpanded;
                    });
                  },
                  children: [
                    for (final room in _rooms)
                      ExpansionPanel(
                        canTapOnHeader: true,
                        isExpanded: room.isExpanded,
                        headerBuilder: (context, isExpanded) => ListTile(
                          leading: Icon(room.icon),
                          title: Text(room.name),
                        ),
                        body: ListTile(subtitle: Text(room.description)),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  'Available Hotels',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),

              const Padding(
                padding: EdgeInsets.fromLTRB(16, 6, 16, 16),
                child: Text('Choose a hotel for your stay.'),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _buildHotelList(),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
