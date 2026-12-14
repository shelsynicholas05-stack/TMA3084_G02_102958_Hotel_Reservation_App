import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'room_list_page.dart';
import 'hotel.dart';
import 'room_type.dart';
import 'validators.dart';
import 'ai_assistant_page.dart';

import 'package:hotel_reservation_app/map_page.dart' as hotel_map;

class BookingFormPage extends StatefulWidget {
  const BookingFormPage({super.key, this.hotelStream});

  final Stream<List<Hotel>>? hotelStream;

  @override
  State<BookingFormPage> createState() => _BookingFormPageState();
}

class _BookingFormPageState extends State<BookingFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  DateTime? _checkIn;
  double _guests = 2;
  RoomPreference _room = RoomPreference.double;
  bool _breakfast = false;
  bool _accepted = false;
  bool _isLoggingOut = false;

  String? _dateError;
  String? _policyError;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _openAiAssistant() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const AiAssistantPage()),
    );
  }

  void _openHotelMap() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const hotel_map.MapPage()),
    );
  }

  Future<void> _logout() async {
    if (_isLoggingOut) {
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to log out?'),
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
                child: const Text('Logout'),
              ),
            ],
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) {
      return;
    }

    setState(() {
      _isLoggingOut = true;
    });

    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to log out. Please try again.')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoggingOut = false;
        });
      }
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: _checkIn ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );

    if (!mounted || picked == null) {
      return;
    }

    setState(() {
      _checkIn = picked;
      _dateError = null;
    });
  }

  void _submit() {
    final formIsValid = _formKey.currentState!.validate();
    final dateError = validateCheckIn(_checkIn);
    final policyError = validateAgreement(_accepted);

    setState(() {
      _dateError = dateError;
      _policyError = policyError;
    });

    if (!formIsValid || dateError != null || policyError != null) {
      return;
    }

    final guestName = _nameController.text.trim();
    final phoneNumber = _phoneController.text.trim();
    final checkInDate = _checkIn!;

    final checkInText = MaterialLocalizations.of(context)
        .formatShortDate(checkInDate);

    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => RoomListPage(
          preferred: _room,
          guests: _guests.round(),
          checkIn: checkInText,
          guestName: guestName,
          phoneNumber: phoneNumber,
          checkInDate: checkInDate,
          breakfast: _breakfast,
          hotelStream: widget.hotelStream,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final checkIn = _checkIn;
    final dateError = _dateError;
    final policyError = _policyError;

    final errorStyle = TextStyle(
      color: Theme.of(context).colorScheme.error,
      fontSize: 12,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book a Room'),
        actions: [
          IconButton(
            tooltip: 'Hotel Map',
            onPressed: _isLoggingOut ? null : _openHotelMap,
            icon: const Icon(Icons.map_outlined),
          ),

          // AI Hotel Assistant button
          IconButton(
            tooltip: 'AI Hotel Assistant',
            onPressed: _isLoggingOut ? null : _openAiAssistant,
            icon: const Icon(Icons.auto_awesome),
          ),

          // Logout button
          IconButton(
            tooltip: 'Logout',
            onPressed: _isLoggingOut ? null : _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),

      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,

        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,

            children: [
              // Booking header
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.teal.shade600, Colors.teal.shade300],
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),

                child: const Row(
                  children: [
                    Icon(Icons.hotel, color: Colors.white, size: 36),

                    SizedBox(width: 12),

                    Expanded(
                      child: Text(
                        'Plan your perfect stay',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Guest name
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Guest name'),
                validator: validateName,
              ),

              const SizedBox(height: 16),

              // Phone number
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone number'),
                validator: validatePhone,
              ),

              const SizedBox(height: 16),

              // Check-in date
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_month),
                label: Text(
                  checkIn == null
                      ? 'Choose check-in date'
                      : MaterialLocalizations.of(context)
                            .formatShortDate(checkIn),
                ),
              ),

              // Animated date validation error
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                alignment: Alignment.topCenter,
                child: dateError == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(top: 6, left: 12),
                        child: Text(dateError, style: errorStyle),
                      ),
              ),

              const SizedBox(height: 16),

              // Number of guests
              Text('Guests: ${_guests.round()}'),

              Slider(
                value: _guests,
                min: 1,
                max: 6,
                divisions: 5,
                label: _guests.round().toString(),
                onChanged: (value) {
                  setState(() {
                    _guests = value;
                  });
                },
              ),

              const SizedBox(height: 8),

              // Room preference
              SegmentedButton<RoomPreference>(
                segments: const [
                  ButtonSegment(
                    value: RoomPreference.single,
                    label: Text('Single'),
                  ),
                  ButtonSegment(
                    value: RoomPreference.double,
                    label: Text('Double'),
                  ),
                  ButtonSegment(
                    value: RoomPreference.family,
                    label: Text('Family'),
                  ),
                ],
                selected: {_room},
                onSelectionChanged: (selection) {
                  setState(() {
                    _room = selection.first;
                  });
                },
              ),

              const SizedBox(height: 8),

              // Breakfast option
              SwitchListTile(
                title: const Text('Include breakfast'),
                value: _breakfast,
                onChanged: (value) {
                  setState(() {
                    _breakfast = value;
                  });
                },
              ),

              // Hotel policy agreement
              CheckboxListTile(
                title: const Text('I accept the hotel policy'),
                value: _accepted,
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: (bool? value) {
                  setState(() {
                    _accepted = value ?? false;
                    _policyError = null;
                  });
                },
              ),

              // Animated policy validation error
              AnimatedSize(
                duration: const Duration(milliseconds: 250),
                alignment: Alignment.topCenter,
                child: policyError == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: Text(policyError, style: errorStyle),
                      ),
              ),

              const SizedBox(height: 16),

              // Continue to hotel selection
              FilledButton(
                onPressed: _isLoggingOut ? null : _submit,
                child: const Text('Continue'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
