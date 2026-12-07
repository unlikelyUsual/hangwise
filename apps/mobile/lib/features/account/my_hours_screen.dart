import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hangwise/domain/models.dart';
import 'package:hangwise/state/providers.dart';
import 'package:hangwise/widgets/async_page.dart';

final myHoursProvider = FutureProvider.autoDispose<CompanionHours>((ref) {
  return ref.watch(apiClientProvider).myHours();
});

const _defaultOpens = '11:00';
const _defaultCloses = '23:00';

String _hm(int minute) => '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';

List<String> _times(int from, int to) => [for (var minute = from; minute <= to; minute += 30) _hm(minute)];

/// A companion sets the hours customers can book each day. 30-minute steps, Asia/Bangkok.
class MyHoursScreen extends ConsumerWidget {
  const MyHoursScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hours = ref.watch(myHoursProvider);
    return AsyncPage<CompanionHours>(
      value: hours,
      onRetry: () => ref.invalidate(myHoursProvider),
      data: (current) => _HoursForm(current: current),
    );
  }
}

class _HoursForm extends ConsumerStatefulWidget {
  const _HoursForm({required this.current});

  final CompanionHours current;

  @override
  ConsumerState<_HoursForm> createState() => _HoursFormState();
}

class _HoursFormState extends ConsumerState<_HoursForm> {
  late String _opens = widget.current.opensAt;
  late String _closes = widget.current.closesAt;
  var _saving = false;
  String? _message;
  var _failed = false;

  @override
  Widget build(BuildContext context) {
    final opens = _times(0, 23 * 60 + 30);
    final closes = _times(60, 24 * 60);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('My hours', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(
          'Customers can request a date any day between these times (Asia/Bangkok). '
          'Saving applies to the next ${widget.current.daysAhead} days. The default is $_defaultOpens to $_defaultCloses.',
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _picker(
                fieldKey: const Key('opens-at'),
                label: 'Opens',
                value: _opens,
                options: opens,
                onChanged: (value) => setState(() => _opens = value),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _picker(
                fieldKey: const Key('closes-at'),
                label: 'Closes',
                value: _closes,
                options: closes,
                onChanged: (value) => setState(() => _closes = value),
              ),
            ),
          ],
        ),
        if (_message != null) ...[
          const SizedBox(height: 12),
          Text(_message!, style: TextStyle(color: _failed ? Theme.of(context).colorScheme.error : null)),
        ],
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('save-hours'),
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving' : 'Save hours'),
        ),
        const SizedBox(height: 8),
        TextButton(
          key: const Key('reset-hours'),
          onPressed: _saving
              ? null
              : () => setState(() {
                    _opens = _defaultOpens;
                    _closes = _defaultCloses;
                  }),
          child: const Text('Use the default $_defaultOpens to $_defaultCloses'),
        ),
      ],
    );
  }

  Widget _picker({
    required Key fieldKey,
    required String label,
    required String value,
    required List<String> options,
    required ValueChanged<String> onChanged,
  }) {
    return InputDecorator(
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          key: fieldKey,
          isExpanded: true,
          isDense: true,
          value: options.contains(value) ? value : null,
          items: [for (final option in options) DropdownMenuItem(value: option, child: Text(option))],
          onChanged: (picked) {
            if (picked != null) onChanged(picked);
          },
        ),
      ),
    );
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _message = null;
    });
    try {
      final saved = await ref.read(apiClientProvider).setMyHours(opensAt: _opens, closesAt: _closes);
      if (!mounted) return;
      setState(() {
        _failed = false;
        _message = 'Saved. Open ${saved.opensAt} to ${saved.closesAt} for the next ${saved.daysAhead} days.';
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _failed = true;
          _message = '$error';
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
