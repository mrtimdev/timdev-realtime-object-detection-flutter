import 'package:flutter/material.dart';
import 'dart:io';
import 'package:share_plus/share_plus.dart';
import 'models.dart';
import 'object_painter.dart';

class HistoryScreen extends StatelessWidget {
  final List<DetectionHistoryItem> history;

  const HistoryScreen({Key? key, required this.history}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Detection History', style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 20,
        )),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.purple.shade800, Colors.blue.shade800],
            ),
          ),
        ),
      ),
      body: history.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No detection history',
                    style: TextStyle(color: Colors.white, fontSize: 18),
                  ),
                  Text(
                    'Capture some images to see them here',
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                ],
              ),
            )
          : GridView.builder(
              padding: EdgeInsets.all(12),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.75,
              ),
              itemCount: history.length,
              itemBuilder: (context, index) {
                final item = history[index];
                return _buildHistoryItem(context, item);
              },
            ),
    );
  }

  Widget _buildHistoryItem(BuildContext context, DetectionHistoryItem item) {
    return GestureDetector(
      onTap: () => _showDetailDialog(context, item),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        child: Stack(
          children: [
            // Image with detection overlay
            ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: Stack(
                children: [
                  Image.file(
                    File(item.imagePath),
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                  ),
                  CustomPaint(
                    painter: ObjectPainter(
                      detections: item.detections,
                      imageSize: Size(1000, 1000),
                      screenSize: Size(200, 200),
                      showLabels: false,
                      showColorInfo: item.colorCounts.isNotEmpty,
                    ),
                  ),
                ],
              ),
            ),
            
            // Info overlay
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(15),
                    bottomRight: Radius.circular(15),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${item.objectCounts.values.fold(0, (a, b) => a + b)} objects',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (item.colorCounts.isNotEmpty)
                      Text(
                        '${item.colorCounts.length} colors',
                        style: TextStyle(color: Colors.yellow, fontSize: 10),
                      ),
                    Text(
                      'Model: ${item.modelUsed}',
                      style: TextStyle(color: Colors.grey, fontSize: 10),
                    ),
                    Text(
                      'Time: ${item.timestamp.hour}:${item.timestamp.minute.toString().padLeft(2, '0')}',
                      style: TextStyle(color: Colors.grey, fontSize: 10),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDetailDialog(BuildContext context, DetectionHistoryItem item) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.all(20),
        child: Container(
          width: double.infinity,
          height: MediaQuery.of(context).size.height * 0.8,
          decoration: BoxDecoration(
            color: Colors.grey[900],
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              // Image with detections
              Expanded(
                child: Container(
                  width: double.infinity,
                  child: Stack(
                    children: [
                      Image.file(
                        File(item.imagePath),
                        fit: BoxFit.contain,
                      ),
                      CustomPaint(
                        painter: ObjectPainter(
                          detections: item.detections,
                          imageSize: Size(1000, 1000),
                          screenSize: Size(
                            MediaQuery.of(context).size.width,
                            MediaQuery.of(context).size.height * 0.6,
                          ),
                          showColorInfo: item.colorCounts.isNotEmpty,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              // Object and color counts
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Detected Objects:',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: item.objectCounts.entries.map((entry) {
                        return Chip(
                          label: Text('${entry.key}: ${entry.value}'),
                          backgroundColor: Colors.blue.withOpacity(0.3),
                          labelStyle: TextStyle(color: Colors.white),
                        );
                      }).toList(),
                    ),
                    
                    if (item.colorCounts.isNotEmpty) ...[
                      SizedBox(height: 12),
                      Text(
                        'Detected Colors:',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: item.colorCounts.entries.map((entry) {
                          return Chip(
                            label: Text('${entry.key}: ${entry.value}'),
                            backgroundColor: Colors.yellow.withOpacity(0.3),
                            labelStyle: TextStyle(color: Colors.black),
                          );
                        }).toList(),
                      ),
                    ],
                    
                    SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        ElevatedButton(
                          onPressed: () => Share.shareXFiles([XFile(item.imagePath)]),
                          child: Text('Share'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue,
                            foregroundColor: Colors.white,
                          ),
                        ),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text('Close'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}