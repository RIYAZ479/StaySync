import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/gatepass_request.dart';
import '../../shared/widgets/approved_gatepass_pass_card.dart';

/// Displays an approved gatepass and exports it to an in-memory PNG image
/// via [RepaintBoundary] (no QR code).
class ApprovedGatepassScreen extends StatefulWidget {
  const ApprovedGatepassScreen({super.key, required this.request});

  final GatepassRequest request;

  @override
  State<ApprovedGatepassScreen> createState() => _ApprovedGatepassScreenState();
}

class _ApprovedGatepassScreenState extends State<ApprovedGatepassScreen> {
  final GlobalKey _passBoundaryKey = GlobalKey();
  Uint8List? _generatedImageBytes;
  bool _isGenerating = false;
  String? _errorMessage;

  bool get _isApprovedPass =>
      widget.request.status == GatepassStatus.approved &&
      widget.request.passNumber != null;

  Future<void> _generatePassImage() async {
    if (!_isApprovedPass) {
      return;
    }

    setState(() {
      _isGenerating = true;
      _errorMessage = null;
    });

    try {
      final renderObject = _passBoundaryKey.currentContext?.findRenderObject();
      if (renderObject is! RenderRepaintBoundary) {
        throw StateError('Pass card is not ready to render.');
      }

      final ui.Image image = await renderObject.toImage(pixelRatio: 2.0);
      final ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (byteData == null) {
        throw StateError('Unable to encode pass image.');
      }

      if (!mounted) {
        return;
      }
      setState(() {
        _generatedImageBytes = byteData.buffer.asUint8List();
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = 'Could not generate pass image: $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Approved Gatepass')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: !_isApprovedPass
                  ? _UnavailablePassCard(status: widget.request.status)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        RepaintBoundary(
                          key: _passBoundaryKey,
                          child: ApprovedGatepassPassCard(
                            request: widget.request,
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          height: 50,
                          child: ElevatedButton.icon(
                            onPressed: _isGenerating
                                ? null
                                : _generatePassImage,
                            icon: const Icon(Icons.image_outlined),
                            label: Text(
                              _isGenerating
                                  ? 'Generating Pass Image...'
                                  : (_generatedImageBytes == null
                                        ? 'Generate Pass Image'
                                        : 'Regenerate Pass Image'),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryColor,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        if (_errorMessage != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _errorMessage!,
                            style: const TextStyle(
                              color: Color(0xFFDC2626),
                              fontSize: 13,
                            ),
                          ),
                        ],
                        if (_generatedImageBytes != null) ...[
                          const SizedBox(height: 20),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.black12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.check_circle_outline,
                                      color: Color(0xFF059669),
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Generated Pass Image (${(_generatedImageBytes!.length / 1024).toStringAsFixed(1)} KB PNG)',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.textColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.memory(
                                    _generatedImageBytes!,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UnavailablePassCard extends StatelessWidget {
  const _UnavailablePassCard({required this.status});

  final GatepassStatus status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        children: [
          Icon(status.icon, size: 44, color: status.color),
          const SizedBox(height: 12),
          const Text(
            'Pass Image Unavailable',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Approved pass images are only generated after explicit warden approval.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600, height: 1.4),
          ),
        ],
      ),
    );
  }
}
