import 'package:flutter/material.dart';
import 'tiendas.dart';
import 'foros.dart';
import 'custom_app_bar.dart';
import 'custom_drawer.dart';

class HomeScreen extends StatelessWidget {
  final String? nombreUsuario;
  final int? userId;

  const HomeScreen({super.key, this.nombreUsuario, this.userId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Ya no necesitamos GlobalKey ni Drawer
      appBar: MyAppBar(
        nombreUsuario: nombreUsuario, 
        userId: userId,
      ),
      drawer: CustomDrawer(nombreUsuario: nombreUsuario, userId: userId),
      backgroundColor: const Color(0xFF800000), 
      body: SingleChildScrollView(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                const SizedBox(height: 30),
                
                // TARJETA TIENDAS
                _buildMenuCard(
                  context: context, 
                  label: 'TIENDAS', 
                  imagePath: 'assets/imagen.png', 
                  hasBorder: false,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => StoreListPage(nombreUsuario: nombreUsuario, userId: userId),
                      ),
                    );
                  },
                ),
                
                const SizedBox(height: 30),
                
                // TARJETA FOROS
                _buildMenuCard(
                  context: context, 
                  label: 'FOROS', 
                  imagePath: 'assets/imagenFondo1.png', 
                  hasBorder: false, 
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ForumListPage(
                          nombreUsuario: nombreUsuario, 
                          userId: userId 
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMenuCard({
    required BuildContext context, 
    required String label, 
    required String imagePath, 
    required VoidCallback onTap, 
    bool hasBorder = false
  }) {
    final screenWidth = MediaQuery.of(context).size.width;
    final squareSize = screenWidth * 0.55;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: hasBorder ? const EdgeInsets.all(4.0) : EdgeInsets.zero,
        decoration: hasBorder ? BoxDecoration(border: Border.all(color: Colors.purple, width: 3)) : null,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Image.asset(
              imagePath, 
              width: squareSize, 
              height: squareSize, 
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(width: squareSize, height: squareSize, color: Colors.grey[300]),
            ),
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
              child: Text(
                label, 
                style: const TextStyle(color: Colors.black, fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 1.5)
              ),
            ),
          ],
        ),
      ),
    );
  }
}