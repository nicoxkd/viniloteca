import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;

class PdfReportService {
  String get baseUrl {
    if (kIsWeb) return "http://localhost:3000";
    return "http://10.0.2.2:3000";
  }

  // Colores del tema
  static const PdfColor primaryColor = PdfColor.fromInt(0xFF800000); // Granate
  static const PdfColor secondaryColor = PdfColor.fromInt(0xFFE6D5B5); // Beige
  static const PdfColor accentBlue = PdfColor.fromInt(0xFF3498DB);
  static const PdfColor accentGreen = PdfColor.fromInt(0xFF27AE60);
  static const PdfColor accentOrange = PdfColor.fromInt(0xFFE67E22);
  static const PdfColor accentPurple = PdfColor.fromInt(0xFF9B59B6);
  static const PdfColor accentPink = PdfColor.fromInt(0xFFE91E63);
  static const PdfColor accentTeal = PdfColor.fromInt(0xFF00BCD4);

  Future<Map<String, dynamic>?> _fetchStats() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/report/stats'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return data['data'];
        }
      }
    } catch (e) {
      print('Error fetching stats: $e');
    }
    return null;
  }

  Future<void> generateAndPrintReport() async {
    final stats = await _fetchStats();
    final pdf = pw.Document();

    // Fecha actual formateada
    final now = DateTime.now();
    final formattedDate = '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          // TÍTULO
          _buildHeader(formattedDate),
          pw.SizedBox(height: 20),
          
          // Contenido en dos columnas
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  children: [
                    // 1. Participaciones en foros
                    _buildForumParticipationChart(stats?['forumParticipation'] ?? []),
                    pw.SizedBox(height: 15),
                    // 3. Perfiles pulsados
                    _buildProfileVisitsChart(stats?['profileVisits'] ?? []),
                    pw.SizedBox(height: 15),
                    // 5. Nuevos usuarios
                    _buildNewUsersChart(stats?['newUsersThisMonth'] ?? []),
                  ],
                ),
              ),
              pw.SizedBox(width: 20),
              pw.Expanded(
                child: pw.Column(
                  children: [
                    // 2. Personas más activas
                    _buildTopUsersChart(stats?['topUsers'] ?? []),
                    pw.SizedBox(height: 15),
                    // 4. Tiendas más/menos visitadas
                    _buildStoresChart(
                      stats?['topStores'] ?? [],
                      stats?['bottomStores'] ?? [],
                    ),
                    pw.SizedBox(height: 15),
                    // 6. Temas con más likes
                    _buildTopTopicsChart(stats?['topLikedTopics'] ?? []),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }

  pw.Widget _buildHeader(String date) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        gradient: pw.LinearGradient(
          colors: [primaryColor, PdfColor.fromInt(0xFFB22222)],
        ),
        borderRadius: pw.BorderRadius.circular(10),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'INFORME',
            style: pw.TextStyle(
              fontSize: 28,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
          ),
          pw.Text(
            date,
            style: pw.TextStyle(
              fontSize: 18,
              color: PdfColors.white,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildSectionTitle(String title, PdfColor color) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 10),
      decoration: pw.BoxDecoration(
        color: color,
        borderRadius: pw.BorderRadius.circular(5),
      ),
      child: pw.Text(
        title,
        style: pw.TextStyle(
          fontSize: 11,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.white,
        ),
      ),
    );
  }

  // 1. PARTICIPACIONES EN FOROS (Gráfico de línea)
  pw.Widget _buildForumParticipationChart(List<dynamic> data) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
        color: PdfColors.white,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Participaciones Foros/Semana', accentBlue),
          pw.SizedBox(height: 10),
          pw.Container(
            height: 80,
            child: pw.CustomPaint(
              painter: (canvas, size) {
                _drawLineChart(canvas, size, data, accentBlue);
              },
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
            children: data.take(8).map((item) => 
              pw.Text(
                item['week']?.toString().substring(4) ?? '',
                style: const pw.TextStyle(fontSize: 7),
              )
            ).toList(),
          ),
        ],
      ),
    );
  }

  // 2. TOP 3 USUARIOS (Gráfico de barras)
  pw.Widget _buildTopUsersChart(List<dynamic> data) {
    final colors = [accentGreen, accentTeal, PdfColor.fromInt(0xFF2ECC71)];
    int maxValue = 1;
    for (var item in data) {
      if ((item['contributions'] ?? 0) > maxValue) {
        maxValue = item['contributions'];
      }
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
        color: PdfColors.white,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Personas Más Activas', accentGreen),
          pw.SizedBox(height: 10),
          ...data.asMap().entries.map((entry) {
            final idx = entry.key;
            final item = entry.value;
            final value = item['contributions'] ?? 0;
            final barWidth = (value / maxValue) * 150;
            
            return pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 3),
              child: pw.Row(
                children: [
                  pw.Container(
                    width: 60,
                    child: pw.Text(
                      item['name']?.toString().substring(0, item['name'].toString().length > 8 ? 8 : item['name'].toString().length) ?? 'Usuario',
                      style: const pw.TextStyle(fontSize: 9),
                    ),
                  ),
                  pw.Container(
                    height: 18,
                    width: barWidth > 0 ? barWidth : 5,
                    decoration: pw.BoxDecoration(
                      color: colors[idx % colors.length],
                      borderRadius: pw.BorderRadius.circular(3),
                    ),
                  ),
                  pw.SizedBox(width: 5),
                  pw.Text('$value', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  // 3. PERFILES PULSADOS (Gráfico de línea)
  pw.Widget _buildProfileVisitsChart(List<dynamic> data) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
        color: PdfColors.white,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Perfiles Pulsados (Año)', accentPurple),
          pw.SizedBox(height: 10),
          pw.Container(
            height: 80,
            child: pw.CustomPaint(
              painter: (canvas, size) {
                _drawLineChart(canvas, size, data.map((e) => {'week': e['month'], 'count': e['visits']}).toList(), accentPurple);
              },
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
            children: ['E', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'].map((m) => 
              pw.Text(m, style: const pw.TextStyle(fontSize: 7))
            ).toList(),
          ),
        ],
      ),
    );
  }

  // 4. TIENDAS MÁS/MENOS VISITADAS
  pw.Widget _buildStoresChart(List<dynamic> topData, List<dynamic> bottomData) {
    int maxValue = 1;
    for (var item in [...topData, ...bottomData]) {
      if ((item['visits'] ?? 0) > maxValue) {
        maxValue = item['visits'];
      }
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
        color: PdfColors.white,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Tiendas Más y Menos Visitadas', accentOrange),
          pw.SizedBox(height: 8),
          pw.Text('+ Más visitadas', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 3),
          ...topData.map((item) => _buildStoreBar(item, maxValue, accentOrange)).toList(),
          pw.SizedBox(height: 8),
          pw.Text('- Menos visitadas', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 3),
          ...bottomData.map((item) => _buildStoreBar(item, maxValue, PdfColors.grey600)).toList(),
        ],
      ),
    );
  }

  pw.Widget _buildStoreBar(dynamic item, int maxValue, PdfColor color) {
    final value = item['visits'] ?? 0;
    final barWidth = (value / maxValue) * 100;
    
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        children: [
          pw.Container(
            width: 55,
            child: pw.Text(
              item['name']?.toString().substring(0, item['name'].toString().length > 10 ? 10 : item['name'].toString().length) ?? 'Tienda',
              style: const pw.TextStyle(fontSize: 8),
            ),
          ),
          pw.Container(
            height: 12,
            width: barWidth > 0 ? barWidth : 3,
            decoration: pw.BoxDecoration(
              color: color,
              borderRadius: pw.BorderRadius.circular(2),
            ),
          ),
          pw.SizedBox(width: 4),
          pw.Text('$value', style: const pw.TextStyle(fontSize: 8)),
        ],
      ),
    );
  }

  // 5. NUEVOS USUARIOS DEL MES
  pw.Widget _buildNewUsersChart(List<dynamic> data) {
    int maxValue = 1;
    for (var item in data) {
      if ((item['users'] ?? 0) > maxValue) {
        maxValue = item['users'];
      }
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
        color: PdfColors.white,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Nuevos Usuarios (Este Mes)', accentPink),
          pw.SizedBox(height: 10),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: data.asMap().entries.map((entry) {
              final item = entry.value;
              final value = item['users'] ?? 0;
              final barHeight = (value / maxValue) * 50;
              
              return pw.Column(
                children: [
                  pw.Text('$value', style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 2),
                  pw.Container(
                    width: 30,
                    height: barHeight > 0 ? barHeight : 5,
                    decoration: pw.BoxDecoration(
                      color: accentPink,
                      borderRadius: pw.BorderRadius.circular(3),
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(item['week']?.toString().replaceAll('Semana ', 'S') ?? '', style: const pw.TextStyle(fontSize: 7)),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // 6. TOP 3 TEMAS CON MÁS LIKES
  pw.Widget _buildTopTopicsChart(List<dynamic> data) {
    final colors = [accentTeal, accentBlue, PdfColor.fromInt(0xFF1ABC9C)];
    int maxValue = 1;
    for (var item in data) {
      if ((item['likes'] ?? 0) > maxValue) {
        maxValue = item['likes'];
      }
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
        color: PdfColors.white,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _buildSectionTitle('Temas con Más Me Gusta', accentTeal),
          pw.SizedBox(height: 10),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: data.asMap().entries.map((entry) {
              final idx = entry.key;
              final item = entry.value;
              final value = item['likes'] ?? 0;
              final barHeight = (value / maxValue) * 50;
              
              return pw.Column(
                children: [
                  pw.Text('$value', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                  pw.SizedBox(height: 2),
                  pw.Container(
                    width: 45,
                    height: barHeight > 0 ? barHeight : 5,
                    decoration: pw.BoxDecoration(
                      color: colors[idx % colors.length],
                      borderRadius: pw.BorderRadius.circular(3),
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Container(
                    width: 50,
                    child: pw.Text(
                      item['title']?.toString().substring(0, item['title'].toString().length > 12 ? 12 : item['title'].toString().length) ?? 'Tema',
                      style: const pw.TextStyle(fontSize: 6),
                      textAlign: pw.TextAlign.center,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  void _drawLineChart(PdfGraphics canvas, PdfPoint size, List<dynamic> data, PdfColor color) {
    if (data.isEmpty) return;
    
    final paint = PdfColor.fromInt(color.toInt());
    
    // Find max value
    int maxValue = 1;
    for (var item in data) {
      final val = item['count'] ?? item['visits'] ?? 0;
      if (val > maxValue) maxValue = val;
    }
    
    final stepX = size.x / (data.length > 1 ? data.length - 1 : 1);
    final points = <PdfPoint>[];
    
    for (int i = 0; i < data.length; i++) {
      final val = data[i]['count'] ?? data[i]['visits'] ?? 0;
      final x = i * stepX;
      final y = (val / maxValue) * size.y;
      points.add(PdfPoint(x, y));
    }
    
    // Draw line
    canvas.setStrokeColor(paint);
    canvas.setLineWidth(2);
    
    if (points.isNotEmpty) {
      canvas.moveTo(points[0].x, points[0].y);
      for (int i = 1; i < points.length; i++) {
        canvas.lineTo(points[i].x, points[i].y);
      }
      canvas.strokePath();
      
      // Draw dots
      canvas.setFillColor(paint);
      for (var point in points) {
        canvas.drawEllipse(point.x, point.y, 3, 3);
        canvas.fillPath();
      }
    }
  }
}
