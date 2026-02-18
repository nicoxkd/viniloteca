import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class PdfReportService {
  static const String baseUrl = "http://localhost:3000";

  // Colores vibrantes para los gráficos
  static const PdfColor primaryRed = PdfColor.fromInt(0xFF800000);
  static const PdfColor accentGold = PdfColor.fromInt(0xFFD4AF37);
  static const PdfColor deepBlue = PdfColor.fromInt(0xFF1E3A5F);
  static const PdfColor emeraldGreen = PdfColor.fromInt(0xFF2E8B57);
  static const PdfColor royalPurple = PdfColor.fromInt(0xFF6A0DAD);
  static const PdfColor vibrantOrange = PdfColor.fromInt(0xFFFF6B35);

  /// Obtiene todos los datos del informe desde la API
  static Future<Map<String, dynamic>?> _fetchReportData() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/report/all'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return data['data'];
        }
      }
    } catch (e) {
      debugPrint('Error fetching report data: $e');
    }
    return null;
  }

  /// Genera y muestra el PDF del informe
  static Future<void> generateAndShowReport(BuildContext context) async {
    // Mostrar indicador de carga
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(color: Color(0xFF800000)),
      ),
    );

    try {
      final reportData = await _fetchReportData();
      
      if (context.mounted) {
        Navigator.pop(context); // Cerrar el indicador de carga
      }

      if (reportData == null) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error al obtener los datos del informe'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      final pdf = await _buildPdf(reportData);

      if (context.mounted) {
        await Printing.layoutPdf(
          onLayout: (format) async => pdf.save(),
          name: 'Informe_Viniloteca_${DateTime.now().day}-${DateTime.now().month}-${DateTime.now().year}',
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error generando el informe: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Construye el documento PDF
  static Future<pw.Document> _buildPdf(Map<String, dynamic> data) async {
    final pdf = pw.Document();
    final now = DateTime.now();
    final dateString = '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(30),
        header: (context) => _buildHeader(dateString),
        build: (context) => [
          pw.SizedBox(height: 20),
          
          // Fila 1: Participación en foros + Personas más activas
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: _buildForumParticipationChart(data['forumParticipation'] ?? []),
              ),
              pw.SizedBox(width: 20),
              pw.Expanded(
                child: _buildTopActiveUsersChart(data['topActiveUsers'] ?? []),
              ),
            ],
          ),
          
          pw.SizedBox(height: 25),
          
          // Fila 2: Perfiles pulsados + Tiendas más/menos visitadas
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: _buildProfileVisitsChart(data['profileVisits'] ?? []),
              ),
              pw.SizedBox(width: 20),
              pw.Expanded(
                child: _buildStoresChart(
                  data['topStores'] ?? [],
                  data['bottomStores'] ?? [],
                ),
              ),
            ],
          ),
          
          pw.SizedBox(height: 25),
          
          // Fila 3: Nuevos usuarios + Temas con más likes
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: _buildNewUsersChart(data['newUsers'] ?? []),
              ),
              pw.SizedBox(width: 20),
              pw.Expanded(
                child: _buildTopLikedTopicsChart(data['topLikedTopics'] ?? []),
              ),
            ],
          ),
        ],
      ),
    );

    return pdf;
  }

  /// Encabezado del informe
  static pw.Widget _buildHeader(String dateString) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 15),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: primaryRed, width: 2)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'INFORME',
            style: pw.TextStyle(
              fontSize: 28,
              fontWeight: pw.FontWeight.bold,
              color: primaryRed,
            ),
          ),
          pw.Text(
            dateString,
            style: pw.TextStyle(
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.grey700,
            ),
          ),
        ],
      ),
    );
  }

  /// Sección 1: Participaciones en foros por semana (Gráfico de líneas)
  static pw.Widget _buildForumParticipationChart(List<dynamic> rawData) {
    // Normalizar datos para incluir semanas con 0 actividad (últimas 8 semanas)
    final data = _getNormalizedForumData(rawData);

    return _buildChartContainer(
      title: 'Participaciones en Foros/Semana',
      child: _buildLineChart(
        data: data.map((e) => (e['participaciones'] as num?)?.toDouble() ?? 0).toList(),
        labels: data.map((e) {
          final semana = e['semana']?.toString() ?? '';
          return semana.length > 4 ? semana.substring(4) : semana;
        }).toList(),
        color: deepBlue,
      ),
    );
  }

  /// Helper para rellenar semanas vacías en los datos
  static List<Map<String, dynamic>> _getNormalizedForumData(List<dynamic> rawData) {
    final Map<String, int> dataMap = {};
    for (var item in rawData) {
      dataMap[item['semana'].toString()] = (item['participaciones'] as num?)?.toInt() ?? 0;
    }

    List<Map<String, dynamic>> result = [];
    DateTime date = DateTime.now();
    
    // Generar últimas 8 semanas
    for (int i = 0; i < 8; i++) {
      // Calcular Semana ISO
      // Encontrar jueves de la semana actual
      DateTime thursday = date.add(Duration(days: 4 - date.weekday));
      int year = thursday.year;
      int dayOfYear = thursday.difference(DateTime(year, 1, 1)).inDays + 1;
      int week = ((dayOfYear - 1) / 7).floor() + 1;
      
      String key = "$year${week.toString().padLeft(2, '0')}";
      
      result.add({
        'semana': key,
        'participaciones': dataMap[key] ?? 0
      });
      
      date = date.subtract(const Duration(days: 7));
    }
    
    return result.reversed.toList();
  }

  /// Sección 2: Personas más activas (Gráfico de barras)
  static pw.Widget _buildTopActiveUsersChart(List<dynamic> data) {
    final colors = [emeraldGreen, accentGold, royalPurple];
    return _buildChartContainer(
      title: 'Personas Más Activas',
      child: _buildBarChart(
        values: data.map((e) => (e['aportaciones'] as num?)?.toDouble() ?? 0).toList(),
        labels: data.map((e) => e['nombre']?.toString() ?? 'N/A').toList(),
        colors: colors,
        showValues: true,
      ),
    );
  }

  /// Sección 3: Perfiles pulsados (Gráfico de líneas acumulativo)
  static pw.Widget _buildProfileVisitsChart(List<dynamic> data) {
    // Crear datos acumulativos
    List<double> cumulative = [];
    double sum = 0;
    for (var item in data) {
      sum += (item['visitas'] as num?)?.toDouble() ?? 0;
      cumulative.add(sum);
    }
    
    return _buildChartContainer(
      title: 'Perfiles Pulsados (Último Año)',
      child: _buildLineChart(
        data: cumulative,
        labels: data.map((e) {
          final mes = e['mes']?.toString() ?? '';
          return mes.length >= 7 ? mes.substring(5) : mes;
        }).toList(),
        color: primaryRed,
        fillArea: true,
      ),
    );
  }

  /// Sección 4: Tiendas más y menos visitadas
  static pw.Widget _buildStoresChart(List<dynamic> topStores, List<dynamic> bottomStores) {
    // Calcular valor máximo para escalar las barras
    double maxValue = 1;
    for (var item in [...topStores, ...bottomStores]) {
      final val = (item['visitas'] as num?)?.toDouble() ?? 0;
      if (val > maxValue) maxValue = val;
    }

    return _buildChartContainer(
      title: 'Tiendas Más y Menos Visitadas',
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('Más Visitadas (+)', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: emeraldGreen)),
          pw.SizedBox(height: 5),
          ...topStores.map((item) => _buildHorizontalStoreBar(item, maxValue, emeraldGreen)).toList(),
          
          pw.SizedBox(height: 10),
          
          pw.Text('Menos Visitadas (-)', style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: vibrantOrange)),
          pw.SizedBox(height: 5),
          ...bottomStores.map((item) => _buildHorizontalStoreBar(item, maxValue, vibrantOrange)).toList(),
        ],
      ),
    );
  }

  static pw.Widget _buildHorizontalStoreBar(dynamic item, double maxValue, PdfColor color) {
    final value = (item['visitas'] as num?)?.toDouble() ?? 0;
    final name = item['nombre']?.toString() ?? 'N/A';
    final barWidth = (value / maxValue) * 100; // Ancho máximo de barra 100

    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        children: [
          pw.Container(
            width: 60,
            child: pw.Text(
              _truncateText(name, 12),
              style: const pw.TextStyle(fontSize: 8),
            ),
          ),
          pw.Container(
            height: 10,
            width: barWidth > 0 ? barWidth : 2,
            decoration: pw.BoxDecoration(
              color: color,
              borderRadius: pw.BorderRadius.circular(2),
            ),
          ),
          pw.SizedBox(width: 5),
          pw.Text(
            value.toInt().toString(),
            style: const pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }

  /// Sección 5: Nuevos usuarios del mes por semana
  static pw.Widget _buildNewUsersChart(List<dynamic> data) {
    return _buildChartContainer(
      title: 'Nuevos Usuarios del Mes',
      child: _buildBarChart(
        values: data.map((e) => (e['usuarios'] as num?)?.toDouble() ?? 0).toList(),
        labels: data.map((e) => 'Sem ${e['semana'] ?? '?'}').toList(),
        colors: List.generate(data.length, (_) => royalPurple),
        showValues: true,
      ),
    );
  }

  /// Sección 6: Temas con más likes
  static pw.Widget _buildTopLikedTopicsChart(List<dynamic> data) {
    final colors = [deepBlue, accentGold, emeraldGreen];
    return _buildChartContainer(
      title: 'Temas con Más Me Gusta',
      child: _buildBarChart(
        values: data.map((e) => (e['likes'] as num?)?.toDouble() ?? 0).toList(),
        labels: data.map((e) => _truncateText(e['titulo']?.toString() ?? 'N/A', 15)).toList(),
        colors: colors,
        showValues: true,
      ),
    );
  }

  /// Contenedor estilizado para cada gráfico
  static pw.Widget _buildChartContainer({required String title, required pw.Widget child}) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400, width: 1),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
        color: PdfColors.grey50,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: primaryRed,
            ),
          ),
          pw.SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  /// Gráfico de barras genérico
  static pw.Widget _buildBarChart({
    required List<double> values,
    required List<String> labels,
    required List<PdfColor> colors,
    bool showValues = false,
    double height = 100,
  }) {
    if (values.isEmpty) {
      return pw.Container(
        height: height,
        child: pw.Center(child: pw.Text('Sin datos', style: const pw.TextStyle(color: PdfColors.grey))),
      );
    }

    final maxValue = values.isNotEmpty ? values.reduce(max) : 1;
    final normalizedMax = maxValue > 0 ? maxValue : 1;
    final barWidth = 35.0;
    final spacing = 15.0;

    return pw.Container(
      height: height + 30,
      child: pw.Column(
        children: [
          pw.SizedBox(
            height: height,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: List.generate(values.length, (index) {
                final barHeight = (values[index] / normalizedMax) * height * 0.85;
                return pw.Container(
                  margin: pw.EdgeInsets.symmetric(horizontal: spacing / 2),
                  child: pw.Column(
                    mainAxisAlignment: pw.MainAxisAlignment.end,
                    children: [
                      if (showValues)
                        pw.Text(
                          values[index].toInt().toString(),
                          style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
                        ),
                      pw.SizedBox(height: 3),
                      pw.Container(
                        width: barWidth,
                        height: barHeight > 5 ? barHeight : 5,
                        decoration: pw.BoxDecoration(
                          color: index < colors.length ? colors[index] : colors.last,
                          borderRadius: const pw.BorderRadius.only(
                            topLeft: pw.Radius.circular(4),
                            topRight: pw.Radius.circular(4),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: List.generate(labels.length, (index) {
              return pw.Container(
                width: barWidth + spacing,
                child: pw.Center(
                  child: pw.Text(
                    labels[index],
                    style: const pw.TextStyle(fontSize: 7),
                    textAlign: pw.TextAlign.center,
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  /// Gráfico de líneas genérico
  static pw.Widget _buildLineChart({
    required List<double> data,
    required List<String> labels,
    required PdfColor color,
    bool fillArea = false,
  }) {
    if (data.isEmpty) {
      return pw.Container(
        height: 100,
        child: pw.Center(child: pw.Text('Sin datos', style: const pw.TextStyle(color: PdfColors.grey))),
      );
    }

    const double chartHeight = 80;
    const double chartWidth = 200;
    final maxValue = data.isNotEmpty ? data.reduce(max) : 1;
    final normalizedMax = maxValue > 0 ? maxValue : 1;

    return pw.Container(
      height: chartHeight + 30,
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // Y-Axis Labels
          pw.Container(
            height: chartHeight,
            margin: const pw.EdgeInsets.only(right: 5),
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: List.generate(5, (i) {
                final value = normalizedMax - (normalizedMax * i / 4);
                return pw.Text(
                  value >= 1000 ? '${(value / 1000).toStringAsFixed(1)}k' : value.toInt().toString(),
                  style: const pw.TextStyle(fontSize: 6, color: PdfColors.grey700),
                );
              }),
            ),
          ),
          
          // Chart
          pw.Column(
            children: [
              pw.CustomPaint(
                size: const PdfPoint(chartWidth, chartHeight),
                painter: (canvas, size) {
                  final pointSpacing = size.x / (data.length - 1).clamp(1, double.infinity);
                  
                  // Dibujar líneas de guía horizontales
                  for (int i = 0; i <= 4; i++) {
                    final y = size.y - (size.y * i / 4);
                    canvas.drawLine(0, y, size.x, y);
                    canvas.setStrokeColor(PdfColors.grey300);
                    canvas.setLineWidth(0.5);
                    canvas.strokePath();
                  }

                  // Calcular puntos
                  List<PdfPoint> points = [];
                  for (int i = 0; i < data.length; i++) {
                    final x = i * pointSpacing;
                    final y = (data[i] / normalizedMax) * size.y * 0.9;
                    points.add(PdfPoint(x, y));
                  }

                  // Rellenar área bajo la curva
                  if (fillArea && points.isNotEmpty) {
                    canvas.moveTo(0, size.y);
                    canvas.lineTo(points[0].x, points[0].y);
                    for (int i = 1; i < points.length; i++) {
                      canvas.lineTo(points[i].x, points[i].y);
                    }
                    canvas.lineTo(points.last.x, size.y);
                    canvas.closePath();
                    canvas.setFillColor(PdfColor(color.red, color.green, color.blue, 0.3).flatten(background: PdfColors.white));
                    canvas.fillPath();
                  }

                  // Dibujar línea
                  if (points.isNotEmpty) {
                    canvas.moveTo(points[0].x, points[0].y);
                    for (int i = 1; i < points.length; i++) {
                      canvas.lineTo(points[i].x, points[i].y);
                    }
                    canvas.setStrokeColor(color);
                    canvas.setLineWidth(2);
                    canvas.strokePath();

                    // Dibujar puntos
                    for (var point in points) {
                      canvas.drawEllipse(point.x, point.y, 3, 3);
                      canvas.setFillColor(color);
                      canvas.fillPath();
                    }
                  }
                },
              ),
              pw.SizedBox(height: 8),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: labels.take(8).map((label) => 
                  pw.Text(label, style: const pw.TextStyle(fontSize: 6))
                ).toList(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Truncar texto largo
  static String _truncateText(String text, int maxLength) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength - 2)}..';
  }
}
