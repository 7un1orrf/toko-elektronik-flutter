import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../main.dart';
import 'auth_session.dart';

class BarangItem {
  final int id;
  final String nama;
  final String kategori;
  final String deskripsi;
  final int garansiBulan;
  final double harga;
  final int stok;
  final String? gambarUrl;

  BarangItem({
    required this.id,
    required this.nama,
    required this.kategori,
    this.deskripsi = '',
    required this.garansiBulan,
    required this.harga,
    required this.stok,
    this.gambarUrl,
  });

  factory BarangItem.fromJson(Map<String, dynamic> json) {
    final rawHarga = json['harga'];
    double parsedHarga = 0;
    if (rawHarga is num) {
      parsedHarga = rawHarga.toDouble();
    } else if (rawHarga != null) {
      parsedHarga = double.tryParse(rawHarga.toString()) ?? 0;
    }

    final rawGambar = json['gambar_url']?.toString().trim();

    return BarangItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      nama: (json['nama'] ?? '').toString(),
      kategori: (json['kategori'] ?? 'Lainnya').toString(),
      deskripsi: (json['deskripsi'] ?? '').toString(),
      garansiBulan: (json['garansi_bulan'] as num?)?.toInt() ?? 0,
      harga: parsedHarga,
      stok: (json['stok'] as num?)?.toInt() ?? 0,
      gambarUrl:
          (rawGambar != null && rawGambar.isNotEmpty) ? rawGambar : null,
    );
  }
}

class HomeScreen extends StatefulWidget {
  static const Color bgSoft = Color(0xFFF4F6FB);
  static const Color primaryIndigo = Color(0xFF3B5BDB);
  static const Color accentSoft = Color(0xFFEEF2FF);
  static const Color borderSoft = Color(0xFFE2E8F0);

  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const String _baseUrl = 'http://localhost:8080';
  static const List<String> _categories = [
    'Semua',
    'Smartphone',
    'Laptop',
    'Audio',
    'Aksesoris',
  ];

  String _category = 'Semua';
  String _query = '';
  bool _loading = true;
  String? _error;
  List<BarangItem> _items = [];

  @override
  void initState() {
    super.initState();
    _fetchBarang();
  }

  Map<String, String> _authHeaders({bool jsonContent = true}) => <String, String>{
        if (jsonContent) 'Content-Type': 'application/json',
        if (AuthSession.token != null && AuthSession.token!.isNotEmpty)
          'Authorization': 'Bearer ${AuthSession.token}',
      };

  String _resolveImageUrl(String gambarUrl) {
    final trimmed = gambarUrl.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final cleanPath =
        trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
    if (cleanPath.startsWith('uploads/')) {
      return '$_baseUrl/$cleanPath';
    }
    return '$_baseUrl/uploads/$cleanPath';
  }

  String _extractErrorMessage(String body, int statusCode) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) {
        if (decoded['message'] != null) return decoded['message'].toString();
        if (decoded['error'] != null) return decoded['error'].toString();
      }
    } catch (_) {}
    return 'Gagal memproses permintaan ($statusCode)';
  }

  String _formatHarga(double value) {
    final intVal = value.round();
    final str = intVal.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return 'Rp ${buffer.toString()}';
  }

  Widget _buildBarangThumbnail(BarangItem item, {double size = 68}) {
    final url = item.gambarUrl;
    final placeholder = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: HomeScreen.accentSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HomeScreen.borderSoft),
      ),
      child: const Icon(
        Icons.devices_other_rounded,
        color: HomeScreen.primaryIndigo,
        size: 30,
      ),
    );

    if (url == null || url.isEmpty) return placeholder;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HomeScreen.borderSoft),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: Image.network(
          _resolveImageUrl(url),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => placeholder,
        ),
      ),
    );
  }

  Future<String?> _uploadImageBytes(Uint8List bytes, String filename) async {
    final uri = Uri.parse('$_baseUrl/api/barang/upload');
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(_authHeaders(jsonContent: false));
    request.files.add(
      http.MultipartFile.fromBytes('gambar', bytes, filename: filename),
    );

    final streamed = await request.send();
    final body = await streamed.stream.bytesToString();

    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      throw Exception(_extractErrorMessage(body, streamed.statusCode));
    }

    final decoded = jsonDecode(body);
    if (decoded is Map) {
      final data = decoded['data'];
      if (data is Map && data['gambar_url'] != null) {
        return data['gambar_url'].toString();
      }
      if (data is Map && data['path'] != null) {
        return data['path'].toString();
      }
      if (decoded['gambar_url'] != null) {
        return decoded['gambar_url'].toString();
      }
    }
    throw Exception('Respons upload tidak memuat path gambar');
  }

  Future<void> _fetchBarang() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final uri = Uri.parse('$_baseUrl/api/barang').replace(
        queryParameters: {
          if (_query.trim().isNotEmpty) 'q': _query.trim(),
          'limit': '50',
        },
      );

      final res = await http.get(uri, headers: _authHeaders());
      if (!mounted) return;

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(res.body);
        List<dynamic> rawList = [];
        if (decoded is List) {
          rawList = decoded;
        } else if (decoded is Map) {
          if (decoded['data'] is List) {
            rawList = decoded['data'];
          } else if (decoded['data'] is Map &&
              (decoded['data'] as Map)['items'] is List) {
            rawList = (decoded['data'] as Map)['items'];
          }
        }

        final parsed = <BarangItem>[];
        for (final entry in rawList) {
          if (entry is Map<String, dynamic>) {
            parsed.add(BarangItem.fromJson(entry));
          } else if (entry is Map) {
            parsed.add(BarangItem.fromJson(Map<String, dynamic>.from(entry)));
          }
        }

        setState(() {
          _items = parsed;
          _loading = false;
        });
      } else {
        setState(() {
          _error = _extractErrorMessage(res.body, res.statusCode);
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Tidak dapat terhubung ke server: $e';
        _loading = false;
      });
    }
  }

  List<BarangItem> get _filtered => _items.where((item) {
        final byCat = _category == 'Semua' ||
            item.kategori.toLowerCase() == _category.toLowerCase();
        final byQuery = _query.trim().isEmpty ||
            item.nama.toLowerCase().contains(_query.trim().toLowerCase()) ||
            item.kategori.toLowerCase().contains(_query.trim().toLowerCase()) ||
            item.deskripsi.toLowerCase().contains(_query.trim().toLowerCase());
        return byCat && byQuery;
      }).toList();

  void _showDetail(BarangItem item) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (item.gambarUrl != null && item.gambarUrl!.isNotEmpty) ...[
                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.network(
                      _resolveImageUrl(item.gambarUrl!),
                      height: 170,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: HomeScreen.accentSoft,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      item.kategori,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: HomeScreen.primaryIndigo,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Garansi ${item.garansiBulan} bln',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF334155),
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: item.stok > 0
                          ? const Color(0xFFECFDF5)
                          : const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Stok ${item.stok} unit',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: item.stok > 0
                            ? const Color(0xFF047857)
                            : const Color(0xFFB91C1C),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                item.nama,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              if (item.deskripsi.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: HomeScreen.bgSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: HomeScreen.borderSoft),
                  ),
                  child: Text(
                    item.deskripsi.trim(),
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: Color(0xFF334155),
                      height: 1.45,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                _formatHarga(item.harga),
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: HomeScreen.primaryIndigo,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: HomeScreen.primaryIndigo,
                        side: const BorderSide(color: HomeScreen.primaryIndigo),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _openFormModal(item: item);
                      },
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _confirmDelete(item);
                      },
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Hapus'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openFormModal({BarangItem? item}) async {
    final isEdit = item != null;
    final namaCtrl = TextEditingController(text: item?.nama ?? '');
    final deskripsiCtrl = TextEditingController(text: item?.deskripsi ?? '');
    final garansiCtrl = TextEditingController(
      text: item != null ? '${item.garansiBulan}' : '12',
    );
    final hargaCtrl = TextEditingController(
      text: item != null ? '${item.harga.round()}' : '',
    );
    final stokCtrl = TextEditingController(
      text: item != null ? '${item.stok}' : '1',
    );

    final kategoriOptions = _categories.where((c) => c != 'Semua').toList();
    String selectedKategori =
        item != null && kategoriOptions.contains(item.kategori)
            ? item.kategori
            : kategoriOptions.first;

    Uint8List? pickedBytes;
    String? pickedFilename;
    String? existingGambarUrl = item?.gambarUrl;

    final formKey = GlobalKey<FormState>();
    bool saving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          Widget buildPreview() {
            if (pickedBytes != null) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.memory(
                  pickedBytes!,
                  height: 130,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              );
            }
            if (existingGambarUrl != null && existingGambarUrl!.isNotEmpty) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  _resolveImageUrl(existingGambarUrl!),
                  height: 130,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              );
            }
            return const SizedBox.shrink();
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(
              22,
              6,
              22,
              MediaQuery.of(ctx).viewInsets.bottom + 22,
            ),
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isEdit ? 'Edit Barang' : 'Tambah Barang Baru',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: namaCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama Barang',
                        hintText: 'Contoh: Laptop ASUS Vivobook 14',
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Nama barang wajib diisi'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedKategori,
                      decoration: const InputDecoration(labelText: 'Kategori'),
                      items: kategoriOptions
                          .map(
                              (c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setModalState(() => selectedKategori = v);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: deskripsiCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Deskripsi',
                        hintText: 'Deskripsi singkat barang...',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: garansiCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Garansi (Bulan)',
                            ),
                            validator: (v) {
                              final n = int.tryParse((v ?? '').trim());
                              if (n == null || n < 0) return 'Wajib angka >= 0';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: stokCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Stok'),
                            validator: (v) {
                              final n = int.tryParse((v ?? '').trim());
                              if (n == null || n < 0) return 'Wajib angka >= 0';
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: hargaCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Harga (Rp)',
                        hintText: 'Contoh: 7500000',
                      ),
                      validator: (v) {
                        final n = num.tryParse((v ?? '').trim());
                        if (n == null || n <= 0) return 'Harga harus > 0';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: HomeScreen.primaryIndigo,
                              side: const BorderSide(color: HomeScreen.borderSoft),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: saving
                                ? null
                                : () async {
                                    final res =
                                        await FilePicker.platform.pickFiles(
                                      type: FileType.custom,
                                      allowedExtensions: ['jpg', 'jpeg', 'png'],
                                      withData: true,
                                    );
                                    if (res != null &&
                                        res.files.isNotEmpty &&
                                        res.files.first.bytes != null) {
                                      setModalState(() {
                                        pickedBytes = res.files.first.bytes;
                                        pickedFilename = res.files.first.name;
                                      });
                                    }
                                  },
                            icon: const Icon(Icons.upload_file_rounded),
                            label: Text(
                              pickedFilename ?? 'Pilih Gambar (JPG/PNG)',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        if (pickedBytes != null ||
                            (existingGambarUrl != null &&
                                existingGambarUrl!.isNotEmpty)) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: 'Hapus Gambar',
                            onPressed: saving
                                ? null
                                : () => setModalState(() {
                                      pickedBytes = null;
                                      pickedFilename = null;
                                      existingGambarUrl = null;
                                    }),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                    buildPreview(),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: HomeScreen.primaryIndigo,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: saving
                          ? null
                          : () async {
                              if (!formKey.currentState!.validate()) return;
                              setModalState(() => saving = true);

                              try {
                                String? finalGambarUrl = existingGambarUrl;
                                if (pickedBytes != null) {
                                  finalGambarUrl = await _uploadImageBytes(
                                    pickedBytes!,
                                    pickedFilename ?? 'barang.jpg',
                                  );
                                }

                                final payload = {
                                  'nama': namaCtrl.text.trim(),
                                  'kategori': selectedKategori,
                                  'deskripsi': deskripsiCtrl.text.trim().isEmpty
                                      ? null
                                      : deskripsiCtrl.text.trim(),
                                  'garansi_bulan':
                                      int.parse(garansiCtrl.text.trim()),
                                  'harga': num.parse(hargaCtrl.text.trim()),
                                  'stok': int.parse(stokCtrl.text.trim()),
                                  'gambar_url': finalGambarUrl,
                                };

                                final uri = Uri.parse(
                                  isEdit
                                      ? '$_baseUrl/api/barang/${item.id}'
                                      : '$_baseUrl/api/barang',
                                );

                                final res = isEdit
                                    ? await http.put(
                                        uri,
                                        headers: _authHeaders(),
                                        body: jsonEncode(payload),
                                      )
                                    : await http.post(
                                        uri,
                                        headers: _authHeaders(),
                                        body: jsonEncode(payload),
                                      );

                                if (!mounted || !ctx.mounted) return;

                                if (res.statusCode >= 200 &&
                                    res.statusCode < 300) {
                                  Navigator.pop(ctx);
                                  await _fetchBarang();
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      behavior: SnackBarBehavior.floating,
                                      content: Text(
                                        isEdit
                                            ? 'Barang berhasil diperbarui'
                                            : 'Barang berhasil ditambahkan',
                                      ),
                                    ),
                                  );
                                } else {
                                  setModalState(() => saving = false);
                                  final msg = _extractErrorMessage(
                                    res.body,
                                    res.statusCode,
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      behavior: SnackBarBehavior.floating,
                                      content: Text(msg),
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (!ctx.mounted) return;
                                setModalState(() => saving = false);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    behavior: SnackBarBehavior.floating,
                                    content: Text('Error: $e'),
                                  ),
                                );
                              }
                            },
                      icon: saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(saving ? 'Menyimpan...' : 'Simpan'),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(BarangItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Hapus Barang',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: Text('Yakin ingin menghapus "${item.nama}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      final uri = Uri.parse('$_baseUrl/api/barang/${item.id}');
      final res = await http.delete(uri, headers: _authHeaders());
      if (!mounted) return;

      if (res.statusCode >= 200 && res.statusCode < 300) {
        await _fetchBarang();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('"${item.nama}" berhasil dihapus'),
          ),
        );
      } else {
        final msg = _extractErrorMessage(res.body, res.statusCode);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(msg),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Gagal menghapus: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final adminName = AuthSession.name?.trim().isNotEmpty == true
        ? AuthSession.name!.trim()
        : 'Admin';
    final products = _filtered;

    return Scaffold(
      backgroundColor: HomeScreen.bgSoft,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 1,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: HomeScreen.accentSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.bolt_rounded,
                color: HomeScreen.primaryIndigo,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Admin Toko Elektronik',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh Data',
            onPressed: _fetchBarang,
            icon: const Icon(Icons.refresh_rounded),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: IconButton(
              tooltip: 'Profil Admin',
              onPressed: () => Navigator.pushNamed(context, AppRoutes.profile),
              icon: const Icon(Icons.account_circle_outlined),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: HomeScreen.primaryIndigo,
        foregroundColor: Colors.white,
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        onPressed: () => _openFormModal(),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Tambah Barang',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Halo, $adminName 👋',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Kelola katalog, stok, dan harga produk toko',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: HomeScreen.accentSoft,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: HomeScreen.primaryIndigo.withAlpha(45),
                        ),
                      ),
                      child: Text(
                        'Admin • ${_items.length} Barang',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: HomeScreen.primaryIndigo,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  onSubmitted: (_) => _fetchBarang(),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: HomeScreen.bgSoft,
                    hintText: 'Cari nama, kategori, atau deskripsi barang...',
                    hintStyle: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 14,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: Color(0xFF64748B),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: HomeScreen.borderSoft),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: HomeScreen.primaryIndigo,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final c = _categories[i];
                      final selected = _category == c;
                      return ChoiceChip(
                        label: Text(c),
                        selected: selected,
                        showCheckmark: true,
                        checkmarkColor: Colors.white,
                        selectedColor: HomeScreen.primaryIndigo,
                        backgroundColor: HomeScreen.bgSoft,
                        labelStyle: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w600,
                          color: selected
                              ? Colors.white
                              : const Color(0xFF334155),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: selected
                                ? HomeScreen.primaryIndigo
                                : HomeScreen.borderSoft,
                          ),
                        ),
                        onSelected: (_) => setState(() => _category = c),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: HomeScreen.borderSoft),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: HomeScreen.primaryIndigo,
                    ),
                  )
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_error!, textAlign: TextAlign.center),
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: HomeScreen.primaryIndigo,
                                ),
                                onPressed: _fetchBarang,
                                icon: const Icon(Icons.refresh),
                                label: const Text('Coba Lagi'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : products.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.inventory_2_outlined,
                                  size: 46,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Belum ada data barang',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            color: HomeScreen.primaryIndigo,
                            onRefresh: _fetchBarang,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 14, 16, 92),
                              itemCount: products.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (_, i) => _BarangTile(
                                item: products[i],
                                formattedPrice: _formatHarga(products[i].harga),
                                thumbnail: _buildBarangThumbnail(products[i]),
                                onTap: () => _showDetail(products[i]),
                                onEdit: () => _openFormModal(item: products[i]),
                                onDelete: () => _confirmDelete(products[i]),
                              ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

class _BarangTile extends StatelessWidget {
  final BarangItem item;
  final String formattedPrice;
  final Widget thumbnail;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _BarangTile({
    required this.item,
    required this.formattedPrice,
    required this.thumbnail,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HomeScreen.borderSoft),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withAlpha(8),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                thumbnail,
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: HomeScreen.accentSoft,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item.kategori,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: HomeScreen.primaryIndigo,
                              ),
                            ),
                          ),
                          Text(
                            'Garansi ${item.garansiBulan} bln • Stok ${item.stok}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                      if (item.deskripsi.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          item.deskripsi.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        formattedPrice,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: HomeScreen.primaryIndigo,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: HomeScreen.borderSoft),
                  ),
                  child: IconButton(
                    tooltip: 'Edit',
                    color: const Color(0xFF334155),
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 20),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: IconButton(
                    tooltip: 'Hapus',
                    color: const Color(0xFFDC2626),
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}