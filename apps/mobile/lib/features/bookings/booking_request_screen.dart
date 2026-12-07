import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hangwise/domain/booking_draft.dart';
import 'package:hangwise/domain/format.dart';
import 'package:hangwise/domain/models.dart';
import 'package:hangwise/domain/slots.dart';
import 'package:hangwise/features/companions/companion_screen.dart';
import 'package:hangwise/state/providers.dart';
import 'package:hangwise/widgets/async_page.dart';

final availabilityProvider = FutureProvider.family<List<AvailabilityWindow>, String>((ref, id) {
  return ref.watch(apiClientProvider).availability(id);
});

class BookingRequestScreen extends ConsumerStatefulWidget {
  const BookingRequestScreen({super.key, required this.companionId});

  final String companionId;

  @override
  ConsumerState<BookingRequestScreen> createState() => _BookingRequestScreenState();
}

class _BookingRequestScreenState extends ConsumerState<BookingRequestScreen> {
  BookingDraft _draft = const BookingDraft();
  var _submitting = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    final companion = ref.watch(companionProvider(widget.companionId));
    final windows = ref.watch(availabilityProvider(widget.companionId));
    return AsyncPage<Companion>(
      value: companion,
      onRetry: () => ref.invalidate(companionProvider(widget.companionId)),
      data: (person) {
        return windows.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => Center(child: Text('$error')),
          data: (rows) => _form(context, person, rows),
        );
      },
    );
  }

  Widget _form(BuildContext context, Companion person, List<AvailabilityWindow> windows) {
    final now = DateTime.now().toUtc();
    final days = BookableDays.from(windows, now);
    final start = _draft.startsAt;
    final end = _draft.endsAt;
    final windowStart = _draft.windowStart;
    final windowEnd = _draft.windowEnd;
    final chosenWindow = windowStart != null && windowEnd != null
        ? windows.where((row) => row.startsAt == windowStart && row.endsAt == windowEnd).firstOrNull
        : null;
    final estimate = _draft.estimateMinor(person.hourlyRateMinor);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Request time with ${person.publicName}', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        const Text('Choose a public venue. This request does not start a payment.'),
        const SizedBox(height: 16),
        if (days.isEmpty)
          const Text('No upcoming hours were published.')
        else ...[
          OutlinedButton.icon(
            key: const Key('pick-date'),
            icon: const Icon(Icons.calendar_month),
            label: Text(chosenWindow == null ? 'Choose a date' : formatBangkokDay(chosenWindow.startsAt)),
            onPressed: () => _pickDate(context, days, now, chosenWindow),
          ),
          if (chosenWindow != null && start != null && end != null) ...[
            const SizedBox(height: 8),
            Text(
              'Open ${formatBangkokTime(chosenWindow.startsAt)} to ${formatBangkokTime(chosenWindow.endsAt, endOfRange: true)} (Asia/Bangkok). Pick 1 to 8 hours.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _TimeDropdown(
                    fieldKey: const Key('start-time'),
                    label: 'From',
                    value: start,
                    options: startOptions(chosenWindow, now),
                    onChanged: (value) => _changeStart(chosenWindow, value),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TimeDropdown(
                    fieldKey: const Key('end-time'),
                    label: 'To',
                    value: end,
                    options: endOptions(chosenWindow, start),
                    endOfRange: true,
                    onChanged: (value) => setState(() => _draft = _draft.copyWith(endsAt: value)),
                  ),
                ),
              ],
            ),
          ],
        ],
        const SizedBox(height: 12),
        TextField(
          decoration: const InputDecoration(labelText: 'Public venue'),
          onChanged: (value) => _draft = _draft.copyWith(venueName: value),
        ),
        const SizedBox(height: 12),
        TextField(
          decoration: const InputDecoration(labelText: 'Area'),
          onChanged: (value) => _draft = _draft.copyWith(venueArea: value),
        ),
        const SizedBox(height: 12),
        TextField(
          decoration: const InputDecoration(labelText: 'Note, optional'),
          onChanged: (value) => _draft = _draft.copyWith(note: value),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _draft.acknowledged,
          onChanged: (value) => setState(() => _draft = _draft.copyWith(acknowledged: value ?? false)),
          title: const Text('I understand this is a public date, not a sexual service, and not a romance entitlement.'),
        ),
        if (estimate != null)
          Text('Estimate ${formatMinor(estimate, person.currency)}. The server stores the snapshot. Platform fee: unknown.'),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _submitting ? null : () => _submit(person),
          child: Text(_submitting ? 'Sending request' : 'Send request'),
        ),
      ],
    );
  }

  Future<void> _pickDate(BuildContext context, BookableDays days, DateTime now, AvailabilityWindow? current) async {
    final key = current == null ? null : bangkokDayKey(current.startsAt);
    final currentDay = key == null ? null : DateTime(key.year, key.month, key.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: currentDay != null && days.isBookable(currentDay) ? currentDay : days.firstDay,
      firstDate: days.firstDay,
      lastDate: days.lastDay,
      selectableDayPredicate: days.isBookable,
      helpText: 'Choose a date (Bangkok time)',
    );
    if (picked == null) return;
    final window = days.windowOn(picked);
    if (window == null) return;
    final options = startOptions(window, now);
    if (options.isEmpty) return;
    final start = options.first;
    final end = defaultEnd(window, start);
    if (end == null) return;
    setState(() {
      _error = null;
      _draft = _draft.onDay(window, startsAt: start, endsAt: end);
    });
  }

  void _changeStart(AvailabilityWindow window, DateTime start) {
    final keep = _draft.endsAt;
    final valid = endOptions(window, start);
    // Keep the chosen end if it still fits, otherwise pick a fresh one.
    final end = keep != null && valid.contains(keep) ? keep : defaultEnd(window, start);
    if (end == null) return;
    setState(() => _draft = _draft.copyWith(startsAt: start, endsAt: end));
  }

  Future<void> _submit(Companion person) async {
    final problem = _draft.validate();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final booking = await ref.read(apiClientProvider).createBooking(
            companionProfileId: person.id,
            startsAt: _draft.startsAt!,
            endsAt: _draft.endsAt!,
            venueName: _draft.venueName,
            venueArea: _draft.venueArea,
            note: _draft.note,
            idempotencyKey: 'mobile${DateTime.now().millisecondsSinceEpoch}',
          );
      ref.invalidate(bookingsProvider);
      if (mounted) context.go('/bookings/${booking.id}');
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}

class _TimeDropdown extends StatelessWidget {
  const _TimeDropdown({
    required this.fieldKey,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.endOfRange = false,
  });

  final Key fieldKey;
  final String label;
  final DateTime value;
  final List<DateTime> options;
  final bool endOfRange;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<DateTime>(
          key: fieldKey,
          isExpanded: true,
          isDense: true,
          value: options.contains(value) ? value : null,
          items: [
            for (final option in options)
              DropdownMenuItem(value: option, child: Text(formatBangkokTime(option, endOfRange: endOfRange))),
          ],
          onChanged: (picked) {
            if (picked != null) onChanged(picked);
          },
        ),
      ),
    );
  }
}
