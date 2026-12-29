import 'package:flutter/material.dart';
import 'package:tessera_flutter/tessera_flutter.dart';

void main() {
  runApp(const TesseraExampleApp());
}

class TesseraExampleApp extends StatelessWidget {
  const TesseraExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tessera Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const TesseraDemoPage(),
    );
  }
}

class TesseraDemoPage extends StatefulWidget {
  const TesseraDemoPage({super.key});

  @override
  State<TesseraDemoPage> createState() => _TesseraDemoPageState();
}

class _TesseraDemoPageState extends State<TesseraDemoPage> {
  CallType? selectedCallType;
  String callerId = '+1 (555) 123-4567';
  bool showWidget = false;
  CallContext? callContext;
  Map<String, dynamic>? stats;

  @override
  void initState() {
    super.initState();
    _initializeTessera();
  }

  Future<void> _initializeTessera() async {
    try {
      const config = TesseraConfig(
        coreNodeUrl: 'https://demo.example.invalid',
        enableLogging: true,
      );

      await TesseraClient.initialize(config);
      _updateStats();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to initialize Tessera: $error')),
        );
      }
    }
  }

  void _updateStats() {
    try {
      final currentStats = TesseraClient.instance.getStats();
      setState(() {
        stats = currentStats;
      });
    } catch (error) {
      // Handle error silently
    }
  }

  void _verifyCall() {
    if (selectedCallType == null) return;

    final context = CallContext(
      callerId: callerId,
      callType: selectedCallType!,
      metadata: {
        'displayName': 'John Smith',
        'organization': 'Acme Corporation',
      },
    );

    setState(() {
      callContext = context;
      showWidget = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tessera Flutter Demo'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 24),
            _buildCallTypeSimulator(),
            if (showWidget && callContext != null) ...[
              const SizedBox(height: 24),
              _buildVerificationResult(),
            ],
            const SizedBox(height: 24),
            _buildStatistics(),
            const SizedBox(height: 24),
            _buildIntegrationExamples(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              '🛡️ Tessera Flutter Demo',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Experience zero-knowledge caller verification in Flutter',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context)
                        .textTheme
                        .bodyLarge
                        ?.color
                        ?.withOpacity(0.7),
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCallTypeSimulator() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '📞 Call Type Simulator',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Select a call type to simulate verification:',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.color
                        ?.withOpacity(0.7),
                  ),
            ),
            const SizedBox(height: 16),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 1.5,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: CallType.values.length - 1, // Exclude unknown
              itemBuilder: (context, index) {
                final callType = CallType.values[index];
                return _buildCallTypeCard(callType);
              },
            ),
            const SizedBox(height: 16),
            TextField(
              onChanged: (value) => callerId = value,
              decoration: const InputDecoration(
                labelText: 'Caller ID',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.phone),
              ),
              controller: TextEditingController(text: callerId),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: selectedCallType != null ? _verifyCall : null,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Verify Incoming Call'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCallTypeCard(CallType callType) {
    final isSelected = selectedCallType == callType;

    return Card(
      color:
          isSelected ? Theme.of(context).primaryColor.withOpacity(0.1) : null,
      child: InkWell(
        onTap: () => setState(() => selectedCallType = callType),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(
              color: isSelected
                  ? Theme.of(context).primaryColor
                  : Colors.transparent,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _getCallTypeIcon(callType),
                style: const TextStyle(fontSize: 24),
              ),
              const SizedBox(height: 8),
              Text(
                callType.displayName,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: isSelected ? Theme.of(context).primaryColor : null,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                _getCallTypeDescription(callType),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context)
                          .textTheme
                          .labelSmall
                          ?.color
                          ?.withOpacity(0.7),
                    ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVerificationResult() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Verification Result',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                TextButton(
                  onPressed: () => setState(() => showWidget = false),
                  child: const Text('Close'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SenderVerificationWidget(
              callContext: callContext!,
              config: const TesseraWidgetConfig(
                showTrustScore: true,
                showOrganization: true,
                showVerificationBadge: true,
                autoVerify: true,
              ),
              onVerificationComplete: () {
                _updateStats();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Verification completed')),
                );
              },
              onError: (error) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Verification error: $error')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatistics() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '📊 Verification Statistics',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 16),
            if (stats != null) ...[
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                childAspectRatio: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                children: [
                  _buildStatCard('Total Verifications',
                      stats!['totalVerifications'].toString()),
                  _buildStatCard('Successful',
                      stats!['successfulVerifications'].toString()),
                  _buildStatCard('Success Rate',
                      '${(stats!['successRate'] * 100).round()}%'),
                  _buildStatCard('Cache Size', stats!['cacheSize'].toString()),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    TesseraClient.instance.clearCache();
                    _updateStats();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Cache cleared')),
                    );
                  },
                  child: const Text('Clear Cache'),
                ),
              ),
            ] else ...[
              const Center(
                child: Text('No statistics available'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value) {
    return Card(
      color: Theme.of(context).colorScheme.surfaceVariant,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.color
                        ?.withOpacity(0.7),
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIntegrationExamples() {
    const examples = [
      {
        'title': 'Voice Call Verification',
        'description': 'Verify traditional phone calls in real-time',
      },
      {
        'title': 'WhatsApp Call Integration',
        'description': 'Verify VoIP calls from messaging apps',
      },
      {
        'title': 'Video Conference Security',
        'description': 'Protect Zoom, Teams, and Meet calls',
      },
      {
        'title': 'Cross-Platform Support',
        'description': 'Works on iOS, Android, and web platforms',
      },
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '💻 Integration Examples',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 16),
            ...examples.map((example) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.only(top: 8, right: 12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).primaryColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              example['title']!,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w500,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              example['description']!,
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
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  String _getCallTypeIcon(CallType callType) {
    switch (callType) {
      case CallType.voiceCall:
        return '📞';
      case CallType.videoCall:
        return '📹';
      case CallType.voipCall:
        return '🌐';
      case CallType.webrtcCall:
        return '🖥️';
      case CallType.inAppCall:
        return '📱';
      case CallType.conferenceCall:
        return '👥';
      case CallType.emergencyCall:
        return '🚨';
      case CallType.screenShare:
        return '📺';
      default:
        return '❓';
    }
  }

  String _getCallTypeDescription(CallType callType) {
    switch (callType) {
      case CallType.voiceCall:
        return 'Traditional call';
      case CallType.videoCall:
        return 'FaceTime, Meet';
      case CallType.voipCall:
        return 'WhatsApp, Signal';
      case CallType.webrtcCall:
        return 'Browser call';
      case CallType.inAppCall:
        return 'App-to-app';
      case CallType.conferenceCall:
        return 'Multi-party';
      case CallType.emergencyCall:
        return 'Emergency';
      case CallType.screenShare:
        return 'Screen sharing';
      default:
        return 'Unknown type';
    }
  }
}
