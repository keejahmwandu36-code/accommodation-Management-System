import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/house.dart';
import '../../data/models/room.dart';
import '../../data/models/student.dart';
import '../../state/house_provider.dart';
import '../../state/room_provider.dart';
import '../../state/student_provider.dart';
import '../../state/allocation_provider.dart';

class StudentFormDialog extends ConsumerStatefulWidget {
  final Student? student;
  const StudentFormDialog({super.key, this.student});

  @override
  ConsumerState<StudentFormDialog> createState() => _StudentFormDialogState();
}

class _StudentFormDialogState extends ConsumerState<StudentFormDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _sid;
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late String _category;
  String? _gender;
  late DateTime _regDate;

  bool _requiresAccommodation = false;
  int? _houseId;
  int? _roomId;

  bool _busy = false;
  String? _error;

  bool get _isEditing => widget.student != null;

  @override
  void initState() {
    super.initState();
    final s = widget.student;
    _sid = TextEditingController(text: s?.studentId ?? '');
    _name = TextEditingController(text: s?.fullName ?? '');
    _phone = TextEditingController(text: s?.phone ?? '');
    _category = s?.category ?? 'FULL_TIME';
    _gender = s?.gender;
    _regDate = s == null
        ? DateTime.now()
        : (DateTime.tryParse(s.registrationDate) ?? DateTime.now());
    // On edit, prefill accommodation if already accommodated
    if (s != null && s.accommodationStatus == 'ACCOMMODATED') {
      _requiresAccommodation = true;
    }
  }

  @override
  void dispose() {
    _sid.dispose();
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _regDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d != null) setState(() => _regDate = d);
  }

  void _setGender(String g) {
    setState(() {
      _gender = g;
      // Clear selection if the current house no longer matches
      _houseId = null;
      _roomId = null;
    });
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_gender == null) {
      setState(() => _error = 'Gender is required.');
      return;
    }
    if (_requiresAccommodation) {
      if (_houseId == null || _roomId == null) {
        setState(() => _error = 'Choose a house and a room (or untick "Requires accommodation").');
        return;
      }
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final repo = ref.read(studentRepositoryProvider);
      final iso = _regDate.toIso8601String().split('T').first;

      if (_isEditing) {
        // Editing: update student fields only. Existing allocation unchanged.
        await repo.update(
          id: widget.student!.id,
          studentId: _sid.text,
          fullName: _name.text,
          gender: _gender!,
          phone: _phone.text,
          category: _category,
          registrationDate: iso,
        );
        // If user newly ticked "requires accommodation" for a student not
        // yet accommodated, allocate now (single insert).
        if (_requiresAccommodation &&
            widget.student!.accommodationStatus == 'NOT_ACCOMMODATED' &&
            _roomId != null) {
          await ref.read(allocationRepositoryProvider).allocate(
                studentId: widget.student!.id,
                roomId: _roomId!,
              );
        }
      } else {
        // Register + optionally allocate in one transaction
        await repo.registerWithAllocation(
          studentId: _sid.text,
          fullName: _name.text,
          gender: _gender!,
          phone: _phone.text,
          category: _category,
          registrationDate: iso,
          roomId: _requiresAccommodation ? _roomId : null,
        );
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      setState(() => _error = _cleanError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _cleanError(Object e) {
    final s = e.toString();
    // Strip the leading "Exception: " or "DatabaseException(...)"
    if (s.startsWith('Exception: ')) return s.substring('Exception: '.length);
    return s;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Edit Student' : 'Register Student'),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ---- Section: Student details ----
                const _SectionHeader('Student details'),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _sid,
                  decoration: const InputDecoration(labelText: 'Student ID *'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Full name *'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                const Text('Gender *',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _GenderOption(
                        label: 'Male',
                        icon: Icons.male,
                        selected: _gender == 'MALE',
                        onTap: () => _setGender('MALE'),
                        color: AppTheme.blue,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _GenderOption(
                        label: 'Female',
                        icon: Icons.female,
                        selected: _gender == 'FEMALE',
                        onTap: () => _setGender('FEMALE'),
                        color: const Color(0xFFDB2777),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _category,
                        isExpanded: true,
                        decoration:
                            const InputDecoration(labelText: 'Category *'),
                        items: const [
                          DropdownMenuItem(
                              value: 'FULL_TIME', child: Text('Full-time')),
                          DropdownMenuItem(
                              value: 'DISTANCE', child: Text('Distance')),
                        ],
                        onChanged: (v) => setState(() => _category = v!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _phone,
                        decoration: const InputDecoration(
                            labelText: 'Phone (optional)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        readOnly: true,
                        decoration: InputDecoration(
                          labelText: 'Registration date',
                          hintText:
                              _regDate.toIso8601String().split('T').first,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_today, size: 18),
                      label: const Text('Pick'),
                    ),
                  ],
                ),

                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 12),

                // ---- Section: Accommodation ----
                const _SectionHeader('Accommodation'),
                const SizedBox(height: 10),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text(
                    'Requires accommodation',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13.5),
                  ),
                  subtitle: const Text(
                    'Allocate a house and room at the same time as registration.',
                    style: TextStyle(fontSize: 12),
                  ),
                  value: _requiresAccommodation,
                  onChanged: _isEditing &&
                          widget.student!.accommodationStatus ==
                              'ACCOMMODATED'
                      ? null // already accommodated; disable toggle
                      : (v) => setState(() {
                            _requiresAccommodation = v ?? false;
                            if (!_requiresAccommodation) {
                              _houseId = null;
                              _roomId = null;
                            }
                          }),
                ),

                if (_requiresAccommodation) ...[
                  const SizedBox(height: 12),
                  if (_gender == null)
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.partialBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.info_outline,
                              color: AppTheme.partial, size: 18),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Select a gender above first — houses are filtered by gender.',
                              style: TextStyle(
                                  color: AppTheme.partial,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    _HouseDropdown(
                      gender: _gender!,
                      value: _houseId,
                      onChanged: (v) => setState(() {
                        _houseId = v;
                        _roomId = null;
                      }),
                    ),
                    const SizedBox(height: 12),
                    _RoomDropdown(
                      houseId: _houseId,
                      value: _roomId,
                      onChanged: (v) => setState(() => _roomId = v),
                    ),
                  ],
                ],

                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.notPaidBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline,
                            color: AppTheme.notPaid, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(_error!,
                              style: const TextStyle(
                                  color: AppTheme.notPaid,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
            onPressed: _busy ? null : _save,
            child: Text(_busy ? 'Saving…' : (_isEditing ? 'Save' : 'Register'))),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: AppTheme.textMuted,
          letterSpacing: 0.6),
    );
  }
}

class _GenderOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final Color color;

  const _GenderOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: selected ? color : AppTheme.border,
              width: selected ? 1.6 : 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: selected ? color : AppTheme.textMuted, size: 18),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    color: selected ? color : AppTheme.text,
                    fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

/// House dropdown — filtered by student gender.
class _HouseDropdown extends ConsumerWidget {
  final String gender;
  final int? value;
  final ValueChanged<int?> onChanged;

  const _HouseDropdown({
    required this.gender,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = gender == 'MALE' ? maleHousesProvider : femaleHousesProvider;
    final houses = ref.watch(provider);

    return houses.when(
      loading: () => const LinearProgressIndicator(),
      error: (e, _) => Text('Error: $e'),
      data: (list) {
        if (list.isEmpty) {
          return InputDecorator(
            decoration: const InputDecoration(labelText: 'House *'),
            child: Row(
              children: [
                const Icon(Icons.info_outline, size: 16, color: AppTheme.partial),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'No ${gender == 'MALE' ? 'male' : 'female'} houses exist. '
                    'Create one in Houses first.',
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.partial,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          );
        }
        return DropdownButtonFormField<int>(
          value: value,
          isExpanded: true,
          decoration: InputDecoration(
            labelText:
                'House * (${gender == 'MALE' ? 'Male' : 'Female'} houses only)',
          ),
          items: list
              .map((h) => DropdownMenuItem(
                    value: h.id,
                    child: Text('${h.name}${h.code != null ? ' (${h.code})' : ''}'),
                  ))
              .toList(),
          onChanged: onChanged,
        );
      },
    );
  }
}

/// Room dropdown — shows capacity + occupied + available, disables full rooms.
class _RoomDropdown extends ConsumerWidget {
  final int? houseId;
  final int? value;
  final ValueChanged<int?> onChanged;

  const _RoomDropdown({
    required this.houseId,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (houseId == null) {
      return const InputDecorator(
        decoration: InputDecoration(labelText: 'Room *'),
        child: Text('Select a house first',
            style: TextStyle(fontSize: 13, color: AppTheme.textMuted)),
      );
    }
    final allRooms = ref.watch(allRoomsProvider);
    return allRooms.when(
      loading: () => const LinearProgressIndicator(),
      error: (e, _) => Text('Error: $e'),
      data: (rooms) {
        final filtered =
            rooms.where((r) => r.room.houseId == houseId).toList();
        if (filtered.isEmpty) {
          return const InputDecorator(
            decoration: InputDecoration(labelText: 'Room *'),
            child: Text('This house has no rooms yet.',
                style: TextStyle(fontSize: 13, color: AppTheme.textMuted)),
          );
        }
        return DropdownButtonFormField<int>(
          value: value,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Room *'),
          items: filtered.map((r) {
            return DropdownMenuItem<int>(
              value: r.room.id,
              enabled: !r.isFull,
              child: Text(
                '${r.room.roomNumber}  ·  ${r.occupied}/${r.room.maxOccupants}'
                '${r.isFull ? '  — FULL' : '  ·  ${r.available} free'}',
                style: r.isFull
                    ? const TextStyle(color: AppTheme.notPaid)
                    : null,
              ),
            );
          }).toList(),
          onChanged: onChanged,
        );
      },
    );
  }
}
