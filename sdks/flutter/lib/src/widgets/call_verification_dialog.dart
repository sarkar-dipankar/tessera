import 'package:flutter/material.dart';
import '../models.dart';
import 'call_verification_widget.dart';

class CallVerificationDialog extends StatelessWidget {
  final CallContext callContext;
  final TesseraWidgetConfig config;
  final VoidCallback? onVerificationComplete;
  final Function(String)? onError;

  const CallVerificationDialog({
    super.key,
    required this.callContext,
    this.config = const TesseraWidgetConfig(),
    this.onVerificationComplete,
    this.onError,
  });

  static Future<void> show({
    required BuildContext context,
    required CallContext callContext,
    TesseraWidgetConfig config = const TesseraWidgetConfig(),
    VoidCallback? onVerificationComplete,
    Function(String)? onError,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return CallVerificationDialog(
          callContext: callContext,
          config: config,
          onVerificationComplete: onVerificationComplete,
          onError: onError,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Card(
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        _getCallTypeIcon(callContext.callType),
                        color: Theme.of(context).primaryColor,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Incoming ${callContext.callType.displayName}',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          Text(
                            callContext.callerId,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.color
                                      ?.withOpacity(0.7),
                                ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                      iconSize: 20,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SenderVerificationWidget(
                  callContext: callContext,
                  config: config,
                  onVerificationComplete: () {
                    onVerificationComplete?.call();
                    // Auto-close dialog after successful verification
                    Future.delayed(const Duration(seconds: 2), () {
                      if (context.mounted) {
                        Navigator.of(context).pop();
                      }
                    });
                  },
                  onError: onError,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text('Decline'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          // Handle call acceptance
                          Navigator.of(context).pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text('Accept'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _getCallTypeIcon(CallType callType) {
    switch (callType) {
      case CallType.voiceCall:
        return Icons.phone;
      case CallType.videoCall:
        return Icons.videocam;
      case CallType.voipCall:
        return Icons.phone_in_talk;
      case CallType.webrtcCall:
        return Icons.web;
      case CallType.inAppCall:
        return Icons.apps;
      case CallType.conferenceCall:
        return Icons.group;
      case CallType.emergencyCall:
        return Icons.emergency;
      case CallType.screenShare:
        return Icons.screen_share;
      default:
        return Icons.call;
    }
  }
}
