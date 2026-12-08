import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/gatepass_request.dart';
import '../../../services/gatepass_store.dart';
import '../widgets/gatepass_request_cards.dart';
import '../widgets/picker_form_field.dart';
import 'gatepass_history_screen.dart';

/// Screen for submitting an extended outing digital gatepass request.
class GatepassRequestScreen extends StatefulWidget {
  const GatepassRequestScreen({
    super.key,
    this.store,
    this.initialDepartureDate,
    this.initialDepartureTime,
    this.initialReturnDate,
    this.initialReturnTime,
  });

  final GatepassStore? store;
  final DateTime? initialDepartureDate;
  final TimeOfDay? initialDepartureTime;
  final DateTime? initialReturnDate;
  final TimeOfDay? initialReturnTime;

  @override
  State<GatepassRequestScreen> createState() => _GatepassRequestScreenState();
}

class _GatepassRequestScreenState extends State<GatepassRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _destinationController = TextEditingController();
  final _reasonController = TextEditingController();

  DateTime? _departureDate;
  TimeOfDay? _departureTime;
  DateTime? _returnDate;
  TimeOfDay? _returnTime;
  String? _formErrorMessage;
  GatepassRequest? _submittedRequest;

  GatepassStore get _store => widget.store ?? GatepassStore.instance;

  @override
  void initState() {
    super.initState();
    _departureDate = widget.initialDepartureDate;
    _departureTime = widget.initialDepartureTime;
    _returnDate = widget.initialReturnDate;
    _returnTime = widget.initialReturnTime;
  }

  @override
  void dispose() {
    _destinationController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isDeparture}) async {
    final now = DateTime.now();
    final initial = isDeparture
        ? (_departureDate ?? now)
        : (_returnDate ?? _departureDate ?? now);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 1),
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _formErrorMessage = null;
      if (isDeparture) {
        _departureDate = picked;
      } else {
        _returnDate = picked;
      }
    });
  }

  Future<void> _pickTime({required bool isDeparture}) async {
    final initial = isDeparture
        ? (_departureTime ?? const TimeOfDay(hour: 10, minute: 0))
        : (_returnTime ?? const TimeOfDay(hour: 20, minute: 0));
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _formErrorMessage = null;
      if (isDeparture) {
        _departureTime = picked;
      } else {
        _returnTime = picked;
      }
    });
  }

  DateTime _combine(DateTime date, TimeOfDay time) {
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  void _submitRequest() {
    setState(() {
      _formErrorMessage = null;
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final departureAt = _combine(_departureDate!, _departureTime!);
    final expectedReturnAt = _combine(_returnDate!, _returnTime!);

    if (!expectedReturnAt.isAfter(departureAt)) {
      setState(() {
        _formErrorMessage = 'Expected return date and time must be later than departure date and time.';
      });
      return;
    }

    if (GatepassStore.isNormalOutingWindow(departureAt, expectedReturnAt)) {
      setState(() {
        _formErrorMessage = 'Normal outings from 4:30 PM to 6:30 PM use the physical register. Digital gatepass requests are for extended outings only.';
      });
      return;
    }

    final created = _store.submitRequest(
      destination: _destinationController.text,
      reason: _reasonController.text,
      departureAt: departureAt,
      expectedReturnAt: expectedReturnAt,
    );

    setState(() {
      _submittedRequest = created;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Request Extended Gatepass')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: _submittedRequest != null
                  ? GatepassSubmissionConfirmationCard(
                      request: _submittedRequest!,
                      onViewHistory: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                GatepassHistoryScreen(store: _store),
                          ),
                        );
                      },
                      onBackToDashboard: () => Navigator.of(context).pop(),
                    )
                  : Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const OutingPolicyBanner(),
                          const SizedBox(height: 20),
                          TextFormField(
                            controller: _destinationController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Destination',
                              hintText: 'e.g. City Hospital or Home',
                              prefixIcon: Icon(Icons.location_on_outlined),
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter your destination';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _reasonController,
                            maxLines: 3,
                            textInputAction: TextInputAction.newline,
                            decoration: const InputDecoration(
                              labelText: 'Reason for outing',
                              hintText: 'Describe the purpose of your extended outing',
                              prefixIcon: Icon(Icons.notes_outlined),
                              alignLabelWithHint: true,
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter the reason for your outing';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Departure Schedule',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              color: AppTheme.textColor,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _ResponsivePickerPair(
                            first: PickerFormField<DateTime>(
                              labelText: 'Departure date',
                              value: _departureDate,
                              displayText: _departureDate == null
                                  ? null
                                  : GatepassDateFormatter.formatDate(
                                      _departureDate!,
                                    ),
                              prefixIcon: Icons.calendar_today_outlined,
                              onTap: () => _pickDate(isDeparture: true),
                              validator: (value) => value == null
                                  ? 'Please select departure date'
                                  : null,
                            ),
                            second: PickerFormField<TimeOfDay>(
                              labelText: 'Departure time',
                              value: _departureTime,
                              displayText: _departureTime == null
                                  ? null
                                  : GatepassDateFormatter.formatTimeOfDay(
                                      _departureTime!,
                                    ),
                              prefixIcon: Icons.access_time_outlined,
                              onTap: () => _pickTime(isDeparture: true),
                              validator: (value) => value == null
                                  ? 'Please select departure time'
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Expected Return Schedule',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              color: AppTheme.textColor,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _ResponsivePickerPair(
                            first: PickerFormField<DateTime>(
                              labelText: 'Expected return date',
                              value: _returnDate,
                              displayText: _returnDate == null
                                  ? null
                                  : GatepassDateFormatter.formatDate(
                                      _returnDate!,
                                    ),
                              prefixIcon: Icons.event_outlined,
                              onTap: () => _pickDate(isDeparture: false),
                              validator: (value) => value == null
                                  ? 'Please select expected return date'
                                  : null,
                            ),
                            second: PickerFormField<TimeOfDay>(
                              labelText: 'Expected return time',
                              value: _returnTime,
                              displayText: _returnTime == null
                                  ? null
                                  : GatepassDateFormatter.formatTimeOfDay(
                                      _returnTime!,
                                    ),
                              prefixIcon: Icons.schedule_outlined,
                              onTap: () => _pickTime(isDeparture: false),
                              validator: (value) => value == null
                                  ? 'Please select expected return time'
                                  : null,
                            ),
                          ),
                          if (_formErrorMessage != null) ...[
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF2F2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFFFCA5A5),
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    color: Color(0xFFDC2626),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _formErrorMessage!,
                                      style: const TextStyle(
                                        color: Color(0xFF991B1B),
                                        fontSize: 13,
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              onPressed: _submitRequest,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryColor,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'Submit Request',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ResponsivePickerPair extends StatelessWidget {
  const _ResponsivePickerPair({required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 500) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: first),
              const SizedBox(width: 12),
              Expanded(child: second),
            ],
          );
        }
        return Column(children: [first, const SizedBox(height: 14), second]);
      },
    );
  }
}
