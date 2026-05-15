import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AddNoteScreen extends StatefulWidget {
  final String semesterId;

  const AddNoteScreen({super.key, required this.semesterId});

  @override
  State<AddNoteScreen> createState() => _AddNoteScreenState();
}

class _AddNoteScreenState extends State<AddNoteScreen> {
  final _db = FirebaseFirestore.instance;
  final _formKey = GlobalKey<FormState>();

  final _judulController = TextEditingController();
  final _isiController = TextEditingController();

  String? _selectedMkId;
  String? _selectedMkNama;
  String? _selectedMkWarna;

  bool _isSaving = false;

  @override
  void dispose() {
    _judulController.dispose();
    _isiController.dispose();
    super.dispose();
  }

  Future<void> _simpanCatatan() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedMkId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih mata kuliah terlebih dahulu')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      await _db
          .collection('semesters')
          .doc(widget.semesterId)
          .collection('catatan')
          .add({
            'judul': _judulController.text.trim(),
            'isi': _isiController.text.trim(),
            'mataKuliahId': _selectedMkId,
            'mataKuliahNama': _selectedMkNama,
            'mataKuliahWarna': _selectedMkWarna,
            'createdAt': FieldValue.serverTimestamp(),
          });

      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _buildDropdownMataKuliah() {
    return StreamBuilder<QuerySnapshot>(
      stream: _db
          .collection('semesters')
          .doc(widget.semesterId)
          .collection('mata_kuliah')
          .orderBy('createdAt')
          .snapshots(),
      builder: (ctx, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snap.data?.docs ?? [];

        if (docs.isEmpty) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.warning_amber_outlined,
                  size: 18,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(width: 8),
                Text(
                  'Belum ada mata kuliah di semester ini',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
            ),
          );
        }

        return DropdownButtonFormField<String>(
          initialValue: _selectedMkId,
          decoration: const InputDecoration(
            hintText: 'Pilih mata kuliah',
            prefixIcon: Icon(Icons.book_outlined),
          ),
          isExpanded: true,
          items: docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final nama = data['nama'] as String;
            final warnaStr = data['warna'] as String? ?? '0xFF9C27B0';
            final warna = Color(int.parse(warnaStr));

            return DropdownMenuItem<String>(
              value: doc.id,
              onTap: () {
                _selectedMkNama = nama;
                _selectedMkWarna = warnaStr;
              },
              child: Row(
                children: [
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: warna,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(nama, overflow: TextOverflow.ellipsis)),
                ],
              ),
            );
          }).toList(),
          onChanged: (val) => setState(() => _selectedMkId = val),
          validator: (val) =>
              val == null ? 'Pilih mata kuliah terlebih dahulu' : null,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tambah Catatan'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _fieldLabel('Mata Kuliah'),
            const SizedBox(height: 8),
            _buildDropdownMataKuliah(),
            const SizedBox(height: 20),

            _fieldLabel('Judul Catatan'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _judulController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Contoh: Firebase Realtime Database',
                prefixIcon: Icon(Icons.title_outlined),
              ),
              validator: (val) => val == null || val.trim().isEmpty
                  ? 'Judul tidak boleh kosong'
                  : null,
            ),
            const SizedBox(height: 20),

            _fieldLabel('Isi Catatan'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _isiController,
              maxLines: 10,
              minLines: 6,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Tulis catatan kamu di sini...',
                alignLabelWithHint: true,
                prefixIcon: Padding(
                  padding: EdgeInsets.only(bottom: 120),
                  child: Icon(Icons.notes_outlined),
                ),
              ),
              validator: (val) => val == null || val.trim().isEmpty
                  ? 'Isi catatan tidak boleh kosong'
                  : null,
            ),
            const SizedBox(height: 32),

            ElevatedButton.icon(
              onPressed: _isSaving ? null : _simpanCatatan,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_isSaving ? 'Menyimpan...' : 'Simpan Catatan'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fieldLabel(String label) {
    return Text(
      label,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        color: Theme.of(context).colorScheme.primary,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
