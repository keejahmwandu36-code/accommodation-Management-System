import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/student.dart';
import '../../state/student_provider.dart';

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
  late String _gender;
  late DateTime _regDate;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final s = widget.student;
    _sid = TextEditingController(text: s?.studentId ?? '');
    _name = TextEditingController(text: s?.fullName ?? '');
    _phone = TextEditingController(text: s?.phone ?? '');
    _category = s?.category ?? 'FULL_TIME';
    _gender = s?.gender ?? '';
    _regDate = s == null
        ? DateTime.now()
        : (DateTime.tryParse(s.registrationDate) ?? DateTime.now());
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

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final repo = ref.read(studentRepositoryProvider);
      final iso = _regDate.toIso8601String().split('T').first;
      final gender = _gender.isEmpty ? null : _gender;
      if (widget.student == null) {
        await repo.create(
          studentId: _sid.text,
          fullName: _name.text,
          gender: gender,
          phone: _phone.text,
          category: _category,
          registrationDate: iso,
        );
      } else {
        await repo.update(
          id: widget.student!.id,
          studentId: _sid.text,
          fullName: _name.text,
          gender: gender,
          phone: _phone.text,
          category: _category,
          registrationDate: iso,
        );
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
    final editing = widget.student != null;
    return AlertDialog(
      title: Text(editing ? 'Edit Student' : 'Register Student'),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _sid,
                  decoration: const InputDecoration(
                      labelText: 'Student ID *'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(
                      labelText: 'Full name *'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _category,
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
                      child: DropdownButtonFormField<String>(
                        value: _gender,
                        decoration:
                            const InputDecoration(labelText: 'Gender'),
                        items: const [
                          DropdownMenuItem(value: '', child: Text('—')),
                          DropdownMenuItem(value: 'M', child: Text('Male')),
                          DropdownMenuItem(value: 'F', child: Text('Female')),
                        ],
                        onChanged: (v) => setState(() => _gender = v ?? ''),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phone,
                  decoration: const InputDecoration(
                      labelText: 'Phone (optional)'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        readOnly: true,
                        decoration: InputDecoration(
                          labelText: 'Registration date',
                          hintText: _regDate
                              .toIso8601String()
                              .split('T')
                              .first,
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
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: Colors.red)),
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
            child: Text(_busy ? 'Saving…' : (editing ? 'Save' : 'Register'))),
      ],
    );
  }
}
