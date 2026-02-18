import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/foundation.dart'; 
import 'InfoTiendaScreen.dart'; 
import 'custom_app_bar.dart';
import 'custom_drawer.dart';

class Store {
  final int id;
  final String title;
  final double rating; // Preparado para decimales
  final String tags;
  final String imagePath;
  final String description;
  final String location;

  Store({
    required this.id,
    required this.title,
    required this.rating,
    required this.tags,
    required this.imagePath,
    required this.description,
    required this.location,
  });

  factory Store.fromJson(Map<String, dynamic> json) {
    return Store(
      id: json['id'],
      title: json['title'] ?? 'Sin nombre',
      // Convertimos a double para evitar errores
      rating: (json['rating'] ?? 0).toDouble(),
      tags: json['tags'] ?? '',
      imagePath: json['imagePath'] ?? 'assets/logo.png',
      description: json['description'] ?? '',
      location: json['location'] ?? 'Dirección no disponible',
    );
  }
}

class StoreListPage extends StatefulWidget {
  final String? nombreUsuario;
  final int? userId; 

  const StoreListPage({super.key, this.nombreUsuario, this.userId});

  @override
  State<StoreListPage> createState() => _StoreListPageState();
}

class _StoreListPageState extends State<StoreListPage> {
  // Sin GlobalKey

  String get baseUrl {
    if (kIsWeb) return "http://localhost:3000";
    return "http://10.0.2.2:3000";
  }

  List<Store> _allStores = [];
  List<Store> _foundStores = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchStores();
  }

  Future<void> _fetchStores() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/stores'));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final List<dynamic> storesJson = data['data'];
          if (mounted) {
            setState(() {
              _allStores = storesJson.map((json) => Store.fromJson(json)).toList();
              _foundStores = _allStores;
              _isLoading = false;
            });
          }
        }
      } else {
        if (mounted) setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _runFilter(String enteredKeyword) {
    List<Store> results = [];
    if (enteredKeyword.isEmpty) {
      results = _allStores;
    } else {
      results = _allStores
          .where((store) =>
              store.title.toLowerCase().contains(enteredKeyword.toLowerCase()) ||
              store.tags.toLowerCase().contains(enteredKeyword.toLowerCase()))
          .toList();
    }
    setState(() {
      _foundStores = results;
    });
  }

  // --- FUNCIÓN SEGURA PARA IMÁGENES ---
  Widget _buildImage(String path) {
    final cleanPath = path.trim();
    // Si viene de internet
    if (cleanPath.toLowerCase().startsWith('http')) {
      return Image.network(
        cleanPath,
        height: 120, width: double.infinity, fit: BoxFit.cover,
        errorBuilder: (c, e, s) => Container(height: 120, color: Colors.grey, child: const Icon(Icons.broken_image, color: Colors.white)),
      );
    } 
    // Si es local
    final assetPath = cleanPath.startsWith('assets/') ? cleanPath : 'assets/$cleanPath';
    return Image.asset(
      assetPath,
      height: 120, width: double.infinity, fit: BoxFit.cover,
      errorBuilder: (c, e, s) => Container(height: 120, color: Colors.grey, child: const Icon(Icons.store, color: Colors.white)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MyAppBar(
        nombreUsuario: widget.nombreUsuario, 
        userId: widget.userId,
      ),
      drawer: CustomDrawer(nombreUsuario: widget.nombreUsuario, userId: widget.userId),
      backgroundColor: const Color(0xFF800000),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              onChanged: (value) => _runFilter(value),
              decoration: InputDecoration(
                filled: true, fillColor: Colors.white, hintText: "Buscar tienda...",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8.0), borderSide: BorderSide.none),
                suffixIcon: const Icon(Icons.search, color: Colors.grey),
              ),
            ),
          ),
          Expanded(
            child: _isLoading 
                ? const Center(child: CircularProgressIndicator(color: Colors.white))
                : _foundStores.isNotEmpty
                    ? ListView.builder(
                        itemCount: _foundStores.length,
                        itemBuilder: (context, index) {
                          return _buildStoreCard(_foundStores[index]);
                        },
                      )
                    : const Center(child: Text('No se encontraron tiendas', style: TextStyle(color: Colors.white, fontSize: 18))),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreCard(Store store) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => InfoTiendaScreen(
              store: store,
              nombreUsuario: widget.nombreUsuario,
              userId: widget.userId, 
            ),
          ),
        ).then((_) => _fetchStores()); // Recargar lista al volver por si cambió la media
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  _buildImage(store.imagePath),
                  Positioned(
                    bottom: 8.0,
                    child: Row(children: List.generate(4, (index) => _buildDot(index == 0))),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.only(left: 12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(store.title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
                    Row(children: [
                      ...List.generate(5, (index) => Icon(
                        index < store.rating.round() ? Icons.star : Icons.star_border,
                        color: Colors.yellow, size: 18)
                      ),
                      const SizedBox(width: 5),
                      // --- CAMBIO AQUÍ: toStringAsFixed(1) para mostrar decimales (ej: 4.5/5) ---
                      Text("${store.rating.toStringAsFixed(1)}/5", style: const TextStyle(color: Colors.white70)),
                    ]),
                    Text(store.tags, style: const TextStyle(color: Colors.white, fontSize: 13, fontStyle: FontStyle.italic), maxLines: 2),
                    const SizedBox(height: 4),
                    Text(store.description, style: const TextStyle(color: Colors.white, fontSize: 11), maxLines: 3, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDot(bool isActive) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2.0),
      width: 6.0, height: 6.0,
      decoration: BoxDecoration(color: isActive ? Colors.white : Colors.white54, shape: BoxShape.circle),
    );
  }
}