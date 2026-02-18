import 'package:flutter/material.dart';
import 'tiendas.dart';
import 'foros.dart';
import 'favoritos_screen.dart';
import 'pdf_report_service.dart';

class CustomDrawer extends StatelessWidget {
  final String? nombreUsuario;
  final int? userId;

  const CustomDrawer({super.key, this.nombreUsuario, this.userId});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
      ),
      child: Container(
        color: const Color(0xFFe6d5b5), // Beige de tu diseño
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Encabezado del Menú (Estilo Diapositiva 6)
            const DrawerHeader(
              decoration: BoxDecoration(color: Color(0xFF800000)),
              child: Center(
                child: Text(
                  'VINILOTECA',
                  style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            
            // Opción 1: TIENDAS
            _buildMenuItem(
              context, 
              icon: Icons.store, 
              label: 'TIENDAS', 
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => StoreListPage(nombreUsuario: nombreUsuario, userId: userId))),
            ),

            // Opción 2: FORO
            _buildMenuItem(
              context, 
              icon: Icons.forum, 
              label: 'FORO', 
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => ForumListPage(nombreUsuario: nombreUsuario, userId: userId))),
            ),

            // Opción 3: MIS FAVORITOS (Solo accesible aquí)
            _buildMenuItem(
              context, 
              icon: Icons.favorite, 
              label: 'MIS FAVORITOS', 
              onTap: () {
                if (userId != null) {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => FavoritosScreen(userId: userId!)));
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Inicia sesión para ver tus favoritos')),
                  );
                }
              },
            ),

            // Opción 4: GENERAR INFORME PDF
            _buildMenuItem(
              context, 
              icon: Icons.picture_as_pdf, 
              label: 'GENERAR INFORME', 
              onTap: () {
                Navigator.pop(context); // Cerrar drawer primero
                PdfReportService.generateAndShowReport(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  // Widget auxiliar para las opciones del menú
  Widget _buildMenuItem(BuildContext context, {required IconData icon, required String label, required VoidCallback onTap}) {
    return Column(
      children: [
        ListTile(
          leading: Icon(icon, color: Colors.black),
          title: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          onTap: () {
            Navigator.pop(context); // Cierra el menú antes de navegar
            onTap();
          },
        ),
        const Divider(color: Colors.black26, indent: 15, endIndent: 15),
      ],
    );
  }
}