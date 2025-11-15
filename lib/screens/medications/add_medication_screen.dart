import 'package:flutter/material.dart';

import '../../common/theme.dart';
import '../../database/ioc/ioc_container.dart';
import '../../models/medication_model.dart';
import '../../services/dummy_data_service.dart';
import '../../widgets/gradient_header.dart';

class AddMedicationScreen extends StatefulWidget {
  final MedicationModel? medication;

  const AddMedicationScreen({super.key, this.medication});

  @override
  State<AddMedicationScreen> createState() => _AddMedicationScreenState();
}

class _AddMedicationScreenState extends State<AddMedicationScreen> {
  late final TextEditingController _name;
  late final TextEditingController _notes;
  late final TextEditingController _dosage;
  late String _frequency;
  late final List<TextEditingController> _times;

  bool get _isEditing => widget.medication != null;

  @override
  void initState() {
    super.initState();
    final med = widget.medication;
    _name = TextEditingController(text: med?.name ?? '');
    _notes = TextEditingController(text: med?.notes ?? '');
    _dosage = TextEditingController(text: med?.dosage ?? '');
    _frequency = 'Daily';
    _times = med != null && med.times.isNotEmpty
        ? med.times.map((t) => TextEditingController(text: t)).toList()
        : [TextEditingController(text: '08:00')];
  }

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    _dosage.dispose();
    for (final controller in _times) {
      controller.dispose();
    }
    super.dispose();
  }

  void _addTimeField() {
    setState(() => _times.add(TextEditingController()));
  }

  void _saveMedication() {
    // Validate required fields
    if (_name.text.trim().isEmpty || _dosage.text.trim().isEmpty || _times.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all required fields')),
      );
      return;
    }

    final dataService = IocContainer.getIt<DummyDataService>();
    final times = _times.map((controller) => controller.text.trim()).where((t) => t.isNotEmpty).toList();

    if (times.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least one intake time')),
      );
      return;
    }

    if (_isEditing) {
      // Update existing medication
      final updatedMed = MedicationModel(
        id: widget.medication!.id,
        userId: widget.medication!.userId,
        name: _name.text.trim(),
        dosage: _dosage.text.trim(),
        times: times,
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        createdAt: widget.medication!.createdAt,
      );
      dataService.updateMedication(updatedMed);
    } else {
      // Create new medication
      final newMed = MedicationModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: 'user123',
        name: _name.text.trim(),
        dosage: _dosage.text.trim(),
        times: times,
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
        createdAt: DateTime.now(),
      );
      dataService.addMedication(newMed);
    }

    Navigator.of(context).pop();
  }

  void _deleteMedication() {
    if (!_isEditing) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Medication'),
        content: const Text('Are you sure you want to delete this medication? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final dataService = IocContainer.getIt<DummyDataService>();
              dataService.deleteMedication(widget.medication!.id);
              Navigator.of(context).pop(); // Close dialog
              Navigator.of(context).pop(); // Close edit screen
            },
            child: Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          GradientHeader(
            title: _isEditing ? 'Edit Medication' : 'Add Medication',
            subtitle: _isEditing ? 'Update medication information' : 'Fill in medication details',
            onBackPressed: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: Container(
              color: Colors.white,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text('Medication Name *', style: TextStyle(fontWeight: FontWeight.w500)),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _name,
                    decoration: InputDecoration(
                      hintText: 'e.g. Aspirin 100mg',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFF667eea), width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text('Notes / Description', style: TextStyle(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _notes,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Optional notes or usage instructions',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFF667eea), width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text('Dosage *', style: TextStyle(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _dosage,
                    decoration: InputDecoration(
                      hintText: 'e.g. 1 tablet',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFF667eea), width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text('Frequency *', style: TextStyle(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _frequency,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFF667eea), width: 2),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Daily', child: Text('Daily')),
                      DropdownMenuItem(value: 'Every other day', child: Text('Every other day')),
                      DropdownMenuItem(value: 'Weekly', child: Text('Weekly')),
                      DropdownMenuItem(value: 'Custom', child: Text('Custom')),
                    ],
                    onChanged: (value) {
                      setState(() => _frequency = value!);
                    },
                  ),
                  const SizedBox(height: 20),
                  const Text('Intake Times *', style: TextStyle(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 8),
                  ..._times.asMap().entries.map((entry) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: entry.value,
                              decoration: InputDecoration(
                                hintText: 'HH:MM',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey[300]!),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide(color: Colors.grey[300]!),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: const BorderSide(color: Color(0xFF667eea), width: 2),
                                ),
                              ),
                            ),
                          ),
                          if (entry.key == _times.length - 1) ...[
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: _addTimeField,
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                                side: const BorderSide(color: Color(0xFF667eea), width: 2),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                '+ Time',
                                style: TextStyle(color: Color(0xFF667eea), fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 20),
                  const Text('Start Date', style: TextStyle(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 8),
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'MM/DD/YYYY',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFF667eea), width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _saveMedication,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                      child: Text(
                        _isEditing ? 'Update Medication' : 'Save Medication',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: AppColors.primary, width: 2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                  if (_isEditing) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: _deleteMedication,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(color: AppColors.error, width: 2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                        ),
                        child: Text(
                          'Delete Medication',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
