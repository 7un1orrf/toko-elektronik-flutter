import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../main.dart';
import '../screens/auth_session.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const String _baseUrl = 'http://localhost:8080';

  bool _loading = true;
  String _name = AuthSession.name ?? '-';
  String _email = AuthSession.email ?? '-';
  String? _phone;

  @override
  void initState() {
    super.initState();
    _phone = AuthSession.getPhone(_email);
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    final token = AuthSession.token;
    if (token == null || token.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    try {
      final res = await http.get(
        Uri.parse('$_baseUrl/api/profile'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (!mounted) return;

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map) {
          final user = (decoded['data'] is Map)
              ? decoded['data'] as Map
              : (decoded['user'] is Map)
                  ? decoded['user'] as Map
                  : decoded;

          final fetchedName = (user['nama'] ?? user['name'])?.toString();
          final fetchedEmail = user['email']?.toString();
          final fetchedPhone = (user['no_hp'] ?? user['phone'])?.toString();

          setState(() {
            if (fetchedName != null && fetchedName.trim().isNotEmpty) {
              _name = fetchedName.trim();
              AuthSession.name = _name;
            }
            if (fetchedEmail != null && fetchedEmail.trim().isNotEmpty) {
              _email = fetchedEmail.trim();
              AuthSession.email = _email;
            }
            _phone = (fetchedPhone != null && fetchedPhone.trim().isNotEmpty)
                ? fetchedPhone.trim()
                : AuthSession.getPhone(_email);
          });
        }
      }
    } catch (_) {
      // Tetap tampilkan data sesi bila gagal memuat ulang
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _logout() {
    AuthSession.clear();
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (r) => false);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initial = (_name.isNotEmpty && _name != '-')
        ? _name[0].toUpperCase()
        : '?';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Saya'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 48,
                    backgroundColor: scheme.primary,
                    child: Text(
                      initial,
                      style: const TextStyle(
                        fontSize: 40,
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Center(
                  child: Text(
                    _name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Card(
                  elevation: 0,
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.email_outlined),
                        title: const Text('Email'),
                        subtitle: Text(_email),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.phone_outlined),
                        title: const Text('No. HP'),
                        subtitle: Text(_phone ?? 'Belum diisi'),
                      ),
                      const Divider(height: 1),
                      const ListTile(
                        leading: Icon(Icons.verified_user_outlined),
                        title: Text('Status akun'),
                        subtitle: Text('Admin Terdaftar'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Kembali'),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: scheme.error),
                  onPressed: _logout,
                  icon: const Icon(Icons.logout),
                  label: const Text('Logout'),
                ),
              ],
            ),
    );
  }
}