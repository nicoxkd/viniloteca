import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class PublicProfileScreen extends StatefulWidget {
  final int userId; 

  const PublicProfileScreen({super.key, required this.userId});

  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  bool _isLoading = true;
  String _userName = "Cargando...";
  String _userToken = "";
  int _userContributions = 0;
  String _memberSince = "";
  String _description = "";
  String _profileImageUrl = ""; 

  final String baseUrl = "http://localhost:3000"; 

  @override
  void initState() {
    super.initState();
    _fetchProfileData();
  }

  Future<void> _fetchProfileData() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/profile?id=${widget.userId}'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final userData = data['data'];
          if (!mounted) return;
          setState(() {
            _userName = userData['nombre'];
            _userToken = userData['token'];
            _userContributions = userData['aportaciones'];
            _memberSince = userData['fecha_union'];
            _description = userData['descripcion'];
            _profileImageUrl = userData['ruta_foto'] ?? ""; 
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if(mounted) setState(() { _isLoading = false; _userName = "Usuario no encontrado"; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(backgroundColor: Color(0xFFE6D5B5), body: Center(child: CircularProgressIndicator(color: Color(0xFF800000))));

    return Scaffold(
      backgroundColor: const Color(0xFFE6D5B5),
      appBar: AppBar(
        backgroundColor: Colors.transparent, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.pop(context)),
        title: Text(_userName, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 18)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 100, height: 100,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.grey[300], image: _profileImageUrl.isNotEmpty ? DecorationImage(image: NetworkImage(_profileImageUrl), fit: BoxFit.cover) : null),
                  child: _profileImageUrl.isEmpty ? Icon(Icons.person, size: 60, color: Colors.grey[600]) : null,
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_userName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black)),
                    Text('#$_userToken', style: TextStyle(fontSize: 16, color: Colors.grey[700])),
                    const SizedBox(height: 15),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text('Aportaciones: $_userContributions', style: const TextStyle(fontSize: 14)),
                      Text('Desde: $_memberSince', style: const TextStyle(fontSize: 14)),
                    ]),
                  ]),
                ),
              ],
            ),
            const SizedBox(height: 30),
            const Text('Descripción:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black)),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.black, width: 1.5)),
              child: Text(_description.isEmpty ? "Este usuario no tiene descripción." : _description, style: const TextStyle(fontSize: 16, color: Colors.black87)),
            ),
          ],
        ),
      ),
    );
  }
}