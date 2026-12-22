import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/room.dart';
import '../../state/room_provider.dart';

class RoomFormDialog extends ConsumerStatefulWidget {
  final int houseId;
  final Room? room;
  const RoomFormDialog({super.key, required this.houseId, this.room});

  @override
  ConsumerState<RoomFormDialog> createState() => _RoomFormDialogState();
}

class _RoomFormDialogState extends ConsumerState<RoomFormDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _number;
  late final TextEditingController _max;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _number = TextEditingController(text: widget.room?.roomNumber ?? '');
    _max = TextEditingController(
        text: (widget.room?.maxOccupants ?? 4).toString());
  }

  @override
  void dispose() {
    _number.dispose();
    _max.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final repo = ref.read(roomRepositoryProvider);
      final maxOcc = int.parse(_max.text.trim());
      if (widget.room == null) {
        await repo.create(widget.houseId, _number.text, maxOcc);
      } else {
        await repo.update(widget.room!.id, _number.text, maxOcc);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.room != null;
    return AlertDialog(
      title: Text(editing ? 'Edit Room' : 'Add Room'),
      content: SizedBox(
        width: 380,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _number,
                decoration:
                    const InputDecoration(labelText: 'Room number / name *'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _max,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Maximum occupants *'),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  if (n == null || n <= 0) return 'Enter a positive number';
                  return null;
                },
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Colors.red)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(_busy ? 'Saving…' : (editing ? 'Save' : 'Create'))),
      ],
    );
  }
}
