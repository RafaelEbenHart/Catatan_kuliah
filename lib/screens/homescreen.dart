import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'addnote_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final _db = FirebaseFirestore.instance;

  String? _activeSemesterId;
  String? _activeSemesterNama;

  String _searchQuery = '';
  bool _isSearching = false;
  final _searchController = TextEditingController();

  bool _isFabOpen = false;
  late AnimationController _fabAnimController;
  late Animation<double> _fabRotateAnim;

  static const List<String> _colorPalette = [
    '0xFF9C27B0',
    '0xFF4CAF50',
    '0xFFFF9800',
    '0xFF2196F3',
    '0xFFE91E63',
    '0xFF009688',
    '0xFFFF5722',
    '0xFF3F51B5',
    '0xFF795548',
  ];

  @override
  void initState() {
    super.initState();
    _fabAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _fabRotateAnim = Tween<double>(begin: 0, end: 0.375).animate(
      CurvedAnimation(parent: _fabAnimController, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _fabAnimController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _toggleFab() {
    setState(() => _isFabOpen = !_isFabOpen);
    _isFabOpen ? _fabAnimController.forward() : _fabAnimController.reverse();
  }

  void _closeFab() {
    if (_isFabOpen) {
      setState(() => _isFabOpen = false);
      _fabAnimController.reverse();
    }
  }

  String _formatTanggal(DateTime date) {
    try {
      return DateFormat('dd MMM yyyy · HH:mm', 'id_ID').format(date);
    } catch (e) {
      // Fallback ke format default jika locale tidak tersedia
      return DateFormat('dd MMM yyyy · HH:mm').format(date);
    }
  }

  void _showTambahSemesterDialog() {
    Navigator.pop(context);
    Future.delayed(const Duration(milliseconds: 100), () {
      if (!mounted) return;
      final controller = TextEditingController();
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => Padding(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Tambah Semester',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  hintText: 'Contoh: Semester 4',
                  prefixIcon: Icon(Icons.calendar_today_outlined),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  final nama = controller.text.trim();
                  if (nama.isEmpty) return;
                  try {
                    await _db.collection('semesters').add({
                      'nama': nama,
                      'createdAt': FieldValue.serverTimestamp(),
                    });
                    if (ctx.mounted) Navigator.pop(ctx);
                  } catch (e) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(
                        ctx,
                      ).showSnackBar(SnackBar(content: Text('Error: $e')));
                    }
                  }
                },
                child: const Text('Simpan Semester'),
              ),
            ],
          ),
        ),
      );
    });
  }

  void _showTambahMataKuliahDialog() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (!mounted) return;
      if (_activeSemesterId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pilih semester terlebih dahulu')),
        );
        return;
      }
      final controller = TextEditingController();
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Theme.of(context).colorScheme.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => StatefulBuilder(
          builder: (context, setState) => Padding(
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 24,
              bottom: MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.outline,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Tambah Mata Kuliah',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(
                  'Warna ikon akan dipilih otomatis',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withOpacity(0.5),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    hintText: 'Contoh: Pemrograman Mobile',
                    prefixIcon: Icon(Icons.book_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    final nama = controller.text.trim();
                    if (nama.isEmpty) return;
                    try {
                      final warna =
                          _colorPalette[Random().nextInt(_colorPalette.length)];
                      await _db
                          .collection('semesters')
                          .doc(_activeSemesterId)
                          .collection('mata_kuliah')
                          .add({
                            'nama': nama,
                            'warna': warna,
                            'createdAt': FieldValue.serverTimestamp(),
                          });
                      if (!mounted) return;
                      controller.dispose();
                      Navigator.pop(ctx);
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(
                          this.context,
                        ).showSnackBar(SnackBar(content: Text('Error: $e')));
                      }
                    }
                  },
                  child: const Text('Simpan Mata Kuliah'),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }

  void _konfirmasiHapusSemester(String id, String nama) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.delete_outline, color: Colors.red),
            SizedBox(width: 8),
            Text('Hapus Semester'),
          ],
        ),
        content: Text(
          'Yakin ingin menghapus "$nama"?\nSemua mata kuliah dan catatan di semester ini akan terhapus dan tidak dapat dikembalikan.',
        ),
        actions: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      try {
                        await _db.collection('semesters').doc(id).delete();
                        if (mounted) {
                          if (_activeSemesterId == id) {
                            setState(() {
                              _activeSemesterId = null;
                              _activeSemesterNama = null;
                            });
                          }
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Semester berhasil dihapus'),
                            ),
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Gagal menghapus: $e')),
                          );
                        }
                      }
                    },
                    child: const Text('Hapus'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Batal'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Konfirmasi Hapus Catatan ──────────────────────────────────
  void _konfirmasiHapusCatatan(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final judul = data['judul'] as String? ?? 'catatan ini';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.delete_outline, color: Colors.red),
            SizedBox(width: 8),
            Text('Hapus Catatan'),
          ],
        ),
        content: Text(
          'Yakin ingin menghapus "$judul"?\nCatatan yang dihapus tidak dapat dikembalikan.',
        ),
        actions: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      await _db
                          .collection('semesters')
                          .doc(_activeSemesterId)
                          .collection('catatan')
                          .doc(doc.id)
                          .delete();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Catatan berhasil dihapus'),
                          ),
                        );
                      }
                    },
                    child: const Text('Hapus'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Batal'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Drawer ───────────────────────────────────────────────────
  Widget _buildDrawer() {
    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.notes_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Catatan Kuliah',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white24, height: 1),
            const SizedBox(height: 8),

            _drawerActionItem(
              icon: Icons.add_circle_outline_rounded,
              label: 'Tambah Semester',
              onTap: _showTambahSemesterDialog,
            ),

            const SizedBox(height: 8),
            const Divider(color: Colors.white24, height: 1),
            const SizedBox(height: 8),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Text(
                'SEMESTER SAYA',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Colors.white54,
                  letterSpacing: 1.2,
                ),
              ),
            ),

            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _db
                    .collection('semesters')
                    .orderBy('createdAt')
                    .snapshots(),
                builder: (ctx, snap) {
                  final docs = snap.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Belum ada semester.\nTambah semester terlebih dahulu.',
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: Colors.white54),
                      ),
                    );
                  }
                  return ListView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: docs.length,
                    itemBuilder: (ctx, i) {
                      final doc = docs[i];
                      final isActive = doc.id == _activeSemesterId;
                      return _semesterTile(
                        id: doc.id,
                        nama: doc['nama'] as String,
                        isActive: isActive,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawerActionItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.white70, size: 22),
      title: Text(
        label,
        style: const TextStyle(color: Colors.white, fontSize: 14),
      ),
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      horizontalTitleGap: 8,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
    );
  }

  Widget _semesterTile({
    required String id,
    required String nama,
    required bool isActive,
  }) {
    return ListTile(
      leading: Icon(
        Icons.calendar_month_outlined,
        color: isActive ? Colors.white : Colors.white60,
        size: 20,
      ),
      title: Text(
        nama,
        style: TextStyle(
          color: isActive ? Colors.white : Colors.white70,
          fontSize: 14,
          fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
      selected: isActive,
      selectedTileColor: Colors.white.withOpacity(0.15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      horizontalTitleGap: 8,
      trailing: IconButton(
        icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
        onPressed: () => _konfirmasiHapusSemester(id, nama),
        tooltip: 'Hapus semester',
      ),
      onTap: () {
        setState(() {
          _activeSemesterId = id;
          _activeSemesterNama = nama;
        });
        Navigator.pop(context);
      },
    );
  }

  Widget _buildCatatanList() {
    if (_activeSemesterId == null) {
      return _buildEmptyState(
        icon: Icons.menu_book_outlined,
        message: 'Pilih atau buat semester\ndi menu sidebar',
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: _db
          .collection('semesters')
          .doc(_activeSemesterId)
          .collection('catatan')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (ctx, snap) {
        final allDocs = snap.data?.docs ?? [];

        final docs = _searchQuery.isEmpty
            ? allDocs
            : allDocs.where((doc) {
                final judul = (doc['judul'] as String).toLowerCase();
                final mataKuliah = (doc['mataKuliahNama'] as String? ?? '')
                    .toLowerCase();
                final q = _searchQuery.toLowerCase();
                return judul.contains(q) || mataKuliah.contains(q);
              }).toList();

        if (allDocs.isEmpty) {
          return _buildEmptyState(
            icon: Icons.note_alt_outlined,
            message: 'Belum ada catatan\ndi semester ini',
          );
        }

        if (docs.isEmpty) {
          return _buildEmptyState(
            icon: Icons.search_off_rounded,
            message: 'Tidak ada catatan\nyang cocok dengan pencarian',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.only(top: 8, bottom: 100),
          itemCount: docs.length,
          itemBuilder: (ctx, i) => _catatanCard(docs[i]),
        );
      },
    );
  }

  Widget _catatanCard(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final judul = data['judul'] as String? ?? '';
    final isi = data['isi'] as String? ?? '';
    final mataKuliahNama = data['mataKuliahNama'] as String? ?? '';
    final warnaStr = data['mataKuliahWarna'] as String? ?? '0xFF9C27B0';
    final warna = Color(int.parse(warnaStr));
    final createdAt = data['createdAt'] as Timestamp?;
    final tanggal = createdAt != null ? _formatTanggal(createdAt.toDate()) : '';

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: warna,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.book_rounded, color: Colors.white, size: 22),
        ),
        title: Text(
          judul,
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (mataKuliahNama.isNotEmpty)
              Text(
                mataKuliahNama,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: warna,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            if (isi.isNotEmpty)
              Text(
                isi,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withOpacity(0.5),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            if (tanggal.isNotEmpty)
              Text(
                tanggal,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withOpacity(0.4),
                ),
              ),
          ],
        ),
        // ── Trailing: icon hapus
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
          tooltip: 'Hapus catatan',
          onPressed: () => _konfirmasiHapusCatatan(doc),
        ),
        onTap: () {},
      ),
    );
  }

  Widget _buildEmptyState({required IconData icon, required String message}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 64,
            color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFab() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (_isFabOpen) ...[
          _miniFab(
            icon: Icons.note_add_outlined,
            label: 'Tambah Catatan',
            onTap: () {
              _closeFab();
              if (_activeSemesterId == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Pilih semester terlebih dahulu'),
                  ),
                );
                return;
              }
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AddNoteScreen(semesterId: _activeSemesterId!),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          _miniFab(
            icon: Icons.book_outlined,
            label: 'Tambah Mata Kuliah',
            onTap: () {
              _closeFab();
              _showTambahMataKuliahDialog();
            },
          ),
          const SizedBox(height: 16),
        ],
        RotationTransition(
          turns: _fabRotateAnim,
          child: FloatingActionButton(
            onPressed: _toggleFab,
            child: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }

  Widget _miniFab({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
              width: 0.5,
            ),
          ),
          child: Text(label, style: Theme.of(context).textTheme.labelMedium),
        ),
        const SizedBox(width: 8),
        FloatingActionButton.small(
          heroTag: label,
          onPressed: onTap,
          child: Icon(icon, size: 20),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _closeFab,
      child: Scaffold(
        appBar: AppBar(
          title: _isSearching
              ? TextField(
                  controller: _searchController,
                  autofocus: true,
                  style: const TextStyle(color: Colors.white),
                  cursorColor: Colors.white,
                  decoration: InputDecoration(
                    hintText: 'Cari catatan...',
                    hintStyle: TextStyle(color: Colors.white.withOpacity(0.6)),
                    border: InputBorder.none,
                    filled: false,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val),
                )
              : Text(_activeSemesterNama ?? 'Catatan Kuliah'),
          actions: [
            IconButton(
              icon: Icon(_isSearching ? Icons.close : Icons.search),
              onPressed: () {
                setState(() {
                  _isSearching = !_isSearching;
                  if (!_isSearching) {
                    _searchQuery = '';
                    _searchController.clear();
                  }
                });
              },
            ),
          ],
        ),
        drawer: _buildDrawer(),
        body: _buildCatatanList(),
        floatingActionButton: _buildFab(),
      ),
    );
  }
}
