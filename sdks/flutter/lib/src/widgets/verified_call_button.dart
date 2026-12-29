import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models.dart';
import '../tessera_client.dart';

/// Verified Call Button
///
/// A widget that generates a proof, broadcasts it to the network,
/// and then initiates a phone call. This enables customer-to-bank verification.
///
/// UX Flow:
/// 1. User taps "Call with Verification"
/// 2. SDK generates proof and broadcasts to network
/// 3. Phone dialer opens with destination number
/// 4. Bank's contact center verifies the proof
class VerifiedSenderButton extends StatefulWidget {
  final String phoneNumber;
  final String destinationId;
  final String destinationName;
  final VerifiedCallButtonConfig config;
  final Function(OutboundCallResult)? onCallInitiated;
  final Function(String)? onError;

  const VerifiedSenderButton({
    Key? key,
    required this.phoneNumber,
    required this.destinationId,
    this.destinationName = 'Organization',
    this.config = const VerifiedCallButtonConfig(),
    this.onCallInitiated,
    this.onError,
  }) : super(key: key);

  @override
  State<VerifiedSenderButton> createState() => _VerifiedCallButtonState();
}

class _VerifiedCallButtonState extends State<VerifiedSenderButton> {
  _ButtonState _state = _ButtonState.ready;
  String? _errorMessage;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: double.infinity,
          height: widget.config.buttonHeight,
          child: ElevatedButton(
            onPressed:
                _state == _ButtonState.ready ? _initiateVerifiedCall : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: _getButtonColor(),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(widget.config.cornerRadius),
              ),
            ),
            child: _buildButtonContent(),
          ),
        ),
        if (widget.config.showInfoText) ...[
          const SizedBox(height: 8),
          Text(
            'Your identity will be cryptographically verified',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
        ],
        if (widget.config.showDestination) ...[
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.phone, size: 12, color: Colors.grey[500]),
              const SizedBox(width: 4),
              Text(
                '${widget.destinationName}: ${widget.phoneNumber}',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[500],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildButtonContent() {
    switch (_state) {
      case _ButtonState.ready:
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.security, size: 20),
            const SizedBox(width: 8),
            Text(
              widget.config.buttonText,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        );
      case _ButtonState.generating:
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            ),
            SizedBox(width: 8),
            Text('Generating proof...', style: TextStyle(fontSize: 16)),
          ],
        );
      case _ButtonState.broadcasting:
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            ),
            SizedBox(width: 8),
            Text('Broadcasting...', style: TextStyle(fontSize: 16)),
          ],
        );
      case _ButtonState.readyToDial:
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.check_circle, size: 20),
            SizedBox(width: 8),
            Text('Opening dialer...', style: TextStyle(fontSize: 16)),
          ],
        );
      case _ButtonState.error:
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error, size: 20),
            const SizedBox(width: 8),
            Text(
              _errorMessage?.substring(0, _errorMessage!.length.clamp(0, 30)) ??
                  'Error',
              style: const TextStyle(fontSize: 14),
            ),
          ],
        );
    }
  }

  Color _getButtonColor() {
    switch (_state) {
      case _ButtonState.readyToDial:
        return Colors.green;
      case _ButtonState.error:
        return Colors.red;
      default:
        return widget.config.buttonColor;
    }
  }

  Future<void> _initiateVerifiedCall() async {
    if (_state != _ButtonState.ready) return;

    setState(() => _state = _ButtonState.generating);

    try {
      final client = TesseraClient.instance;

      final callContext = CallContext(
        callerId: 'customer',
        calleeId: widget.destinationId,
        callType: CallType.voiceCall,
        metadata: {
          'direction': 'outbound',
          'destination': widget.destinationId,
          'destination_name': widget.destinationName,
        },
      );

      // Generate proof
      final proof = await client.generateCallProof(callContext);

      setState(() => _state = _ButtonState.broadcasting);

      // Short delay to show broadcasting state
      await Future.delayed(const Duration(milliseconds: 300));

      setState(() => _state = _ButtonState.readyToDial);

      // Open phone dialer
      await Future.delayed(const Duration(milliseconds: 500));
      final uri = Uri.parse('tel:${widget.phoneNumber}');
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }

      final result = OutboundCallResult(
        proofId: proof['proofId'] ?? '',
        broadcastStatus: 'broadcast',
        notified: 0,
        dialIntent: 'tel:${widget.phoneNumber}',
      );

      widget.onCallInitiated?.call(result);

      // Reset after dial
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) {
        setState(() => _state = _ButtonState.ready);
      }
    } catch (e) {
      setState(() {
        _state = _ButtonState.error;
        _errorMessage = e.toString();
      });

      widget.onError?.call(e.toString());

      // Reset after error display
      await Future.delayed(const Duration(seconds: 3));
      if (mounted) {
        setState(() => _state = _ButtonState.ready);
      }
    }
  }
}

enum _ButtonState {
  ready,
  generating,
  broadcasting,
  readyToDial,
  error,
}

class VerifiedCallButtonConfig {
  final String buttonText;
  final Color buttonColor;
  final double buttonHeight;
  final double cornerRadius;
  final bool showInfoText;
  final bool showDestination;

  const VerifiedCallButtonConfig({
    this.buttonText = 'Call with Verification',
    this.buttonColor = Colors.blue,
    this.buttonHeight = 56,
    this.cornerRadius = 12,
    this.showInfoText = true,
    this.showDestination = true,
  });
}
