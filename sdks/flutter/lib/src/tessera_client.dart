import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'models.dart';

class TesseraClient {
  static TesseraClient? _instance;
  late TesseraConfig _config;
  final Map<String, VerificationResult> _verificationCache = {};
  final Map<String, List<Function(dynamic)>> _eventListeners = {};
  final _secureStorage = const FlutterSecureStorage();

  TesseraClient._internal();

  static Future<TesseraClient> initialize(TesseraConfig config) async {
    _instance ??= TesseraClient._internal();
    _instance!._config = config;
    return _instance!;
  }

  static TesseraClient get instance {
    if (_instance == null) {
      throw Exception(
          'TesseraClient not initialized. Call TesseraClient.initialize() first.');
    }
    return _instance!;
  }

  // Event handling
  void on(String event, Function(dynamic) callback) {
    _eventListeners[event] ??= [];
    _eventListeners[event]!.add(callback);
  }

  void off(String event, Function(dynamic) callback) {
    _eventListeners[event]?.remove(callback);
  }

  void _emit(String event, dynamic data) {
    _eventListeners[event]?.forEach((callback) => callback(data));
  }

  // Main verification method
  Future<VerificationResult> verifyIncomingCall(CallContext callContext) async {
    _emit('verification-started', callContext);

    try {
      final cacheKey = _generateCacheKey(callContext);

      // Check cache first
      final cached = _verificationCache[cacheKey];
      if (cached != null &&
          DateTime.now().difference(cached.timestamp) < _config.cacheTimeout) {
        _log('Using cached verification result');
        return cached;
      }

      // Enhance call context
      final enhancedContext = await _enhanceCallContext(callContext);

      // Look up proof from network
      final uri = Uri.parse('${_config.coreNodeUrl}/api/lookup-proof').replace(
        queryParameters: {
          'callerId': enhancedContext.callerId,
          'callType': enhancedContext.callType.toString().split('.').last,
          'timestamp':
              enhancedContext.timestamp.millisecondsSinceEpoch.toString(),
        },
      );

      final response = await _fetchWithRetry(uri, {
        'Content-Type': 'application/json',
      });

      VerificationResult result;

      if (response.statusCode == 200) {
        final proof = jsonDecode(response.body);
        final isValid = await _verifyProof(proof, enhancedContext);

        result = VerificationResult(
          isVerified: isValid,
          callerInfo: isValid ? _extractCallerInfo(proof) : null,
          confidence: isValid
              ? VerificationConfidence.high
              : VerificationConfidence.none,
          callType: enhancedContext.callType,
          timestamp: DateTime.now(),
          metadata: proof['metadata'],
        );
      } else {
        result = VerificationResult(
          isVerified: false,
          callerInfo: null,
          confidence: VerificationConfidence.none,
          callType: enhancedContext.callType,
          timestamp: DateTime.now(),
        );
      }

      // Cache result
      _verificationCache[cacheKey] = result;
      _emit('cache-updated', _verificationCache.length);
      _emit('verification-completed', result);

      _log('Verification complete: ${result.isVerified}');
      return result;
    } catch (error) {
      final errorResult = VerificationResult(
        isVerified: false,
        callerInfo: null,
        confidence: VerificationConfidence.none,
        callType: callContext.callType,
        timestamp: DateTime.now(),
        error: error.toString(),
      );

      _emit('verification-failed', error);
      _log('Error verifying call: $error');
      return errorResult;
    }
  }

  // Generate proof for outgoing calls
  Future<Map<String, dynamic>> generateCallProof(
      CallContext callContext) async {
    try {
      final identity = await _getOrCreateIdentity();
      final enhancedContext = await _enhanceCallContext(callContext);
      final proof = await _createProof(identity, enhancedContext);

      // Register with network
      final uri = Uri.parse('${_config.coreNodeUrl}/api/register-proof');
      final response = await _fetchWithRetry(
        uri,
        {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(proof),
        method: 'POST',
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to register proof: ${response.statusCode}');
      }

      _emit('proof-generated', proof);
      _log('Proof generated and registered');
      return proof;
    } catch (error) {
      _log('Error generating proof: $error');
      rethrow;
    }
  }

  // Helper methods
  Future<CallContext> _enhanceCallContext(CallContext callContext) async {
    return CallContext(
      callerId: callContext.callerId,
      calleeId: callContext.calleeId,
      callType: callContext.callType,
      sessionId: callContext.sessionId ?? _generateSessionId(),
      timestamp: callContext.timestamp,
      metadata: {
        ...callContext.metadata ?? {},
        'platform': 'flutter',
        'sdk_version': '0.1.0',
      },
      appContext: callContext.appContext,
    );
  }

  String _generateSessionId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (i) => random.nextInt(256));
    return base64Url.encode(bytes);
  }

  Future<Map<String, dynamic>> _getOrCreateIdentity() async {
    const storageKey = 'tessera_identity';

    try {
      final stored = await _secureStorage.read(key: storageKey);
      if (stored != null) {
        return jsonDecode(stored);
      }

      // Generate new identity
      final random = Random.secure();
      final privateKeyBytes =
          List<int>.generate(32, (i) => random.nextInt(256));
      final publicKeyBytes = List<int>.generate(64, (i) => random.nextInt(256));

      final identity = {
        'privateKey': base64.encode(privateKeyBytes),
        'publicKey': base64.encode(publicKeyBytes),
        'created': DateTime.now().millisecondsSinceEpoch,
      };

      await _secureStorage.write(key: storageKey, value: jsonEncode(identity));
      return identity;
    } catch (error) {
      throw Exception('Failed to get or create identity: $error');
    }
  }

  Future<Map<String, dynamic>> _createProof(
    Map<String, dynamic> identity,
    CallContext callContext,
  ) async {
    final message = jsonEncode({
      'callerId': callContext.callerId,
      'callType': callContext.callType.toString().split('.').last,
      'timestamp': callContext.timestamp.millisecondsSinceEpoch,
      'metadata': callContext.metadata,
    });

    final messageBytes = utf8.encode(message);
    final privateKeyBytes = base64.decode(identity['privateKey']);

    final hmac = Hmac(sha256, privateKeyBytes);
    final signature = hmac.convert(messageBytes);

    return {
      'proofId': _generateSessionId(),
      'publicKey': identity['publicKey'],
      'signature': signature.toString(),
      'commitment': sha256.convert(messageBytes).toString(),
      'callContext': callContext.toJson(),
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'metadata': callContext.metadata,
    };
  }

  Future<bool> _verifyProof(
      Map<String, dynamic> proof, CallContext callContext) async {
    try {
      final message = jsonEncode({
        'callerId': callContext.callerId,
        'callType': callContext.callType.toString().split('.').last,
        'timestamp': callContext.timestamp.millisecondsSinceEpoch,
        'metadata': callContext.metadata,
      });

      final messageBytes = utf8.encode(message);
      final expectedCommitment = sha256.convert(messageBytes).toString();
      return proof['commitment'] == expectedCommitment;
    } catch (error) {
      return false;
    }
  }

  CallerInfo? _extractCallerInfo(Map<String, dynamic> proof) {
    final metadata = proof['metadata'];
    if (metadata == null) return null;

    return CallerInfo(
      displayName: metadata['displayName'],
      organization: metadata['organization'],
      domain: metadata['domain'],
      isVerified: true,
      trustScore: _calculateTrustScore(proof),
      verificationLevel: _determineVerificationLevel(proof),
      profileImageUrl: metadata['profileImage'],
    );
  }

  double _calculateTrustScore(Map<String, dynamic> proof) {
    double score = 0.5;

    final metadata = proof['metadata'];
    if (metadata?['organization'] != null) score += 0.2;
    if (metadata?['verified_domain'] != null) score += 0.2;
    if (metadata?['ssl_certificate'] != null) score += 0.1;

    return (score * 100).round() / 100; // Round to 2 decimal places
  }

  VerificationLevel _determineVerificationLevel(Map<String, dynamic> proof) {
    final metadata = proof['metadata'];
    if (metadata?['ssl_certificate'] != null)
      return VerificationLevel.certificate;
    if (metadata?['verified_domain'] != null) return VerificationLevel.domain;
    if (metadata?['organization'] != null) return VerificationLevel.enterprise;
    return VerificationLevel.basic;
  }

  String _generateCacheKey(CallContext callContext) {
    return '${callContext.callerId}_${callContext.callType}_${callContext.sessionId ?? 'unknown'}';
  }

  Future<http.Response> _fetchWithRetry(
    Uri uri,
    Map<String, String> headers, {
    String? body,
    String method = 'GET',
  }) async {
    Exception? lastError;

    for (int i = 0; i < _config.maxRetries; i++) {
      try {
        late http.Response response;

        switch (method.toUpperCase()) {
          case 'GET':
            response = await http.get(uri, headers: headers);
            break;
          case 'POST':
            response = await http.post(uri, headers: headers, body: body);
            break;
          default:
            throw Exception('Unsupported HTTP method: $method');
        }

        if (response.statusCode < 500) {
          return response;
        }
        throw Exception('HTTP ${response.statusCode}');
      } catch (error) {
        lastError = error is Exception ? error : Exception(error.toString());
        if (i < _config.maxRetries - 1) {
          await Future.delayed(
              Duration(milliseconds: (1000 * pow(2, i)).toInt()));
        }
      }
    }

    throw lastError ?? Exception('Max retries exceeded');
  }

  void _log(String message) {
    if (_config.enableLogging && kDebugMode) {
      debugPrint('[Tessera] $message');
    }
  }

  // Utility methods
  void clearCache() {
    _verificationCache.clear();
    _emit('cache-updated', 0);
  }

  Map<String, dynamic> getStats() {
    final totalVerifications = _verificationCache.length;
    final successfulVerifications =
        _verificationCache.values.where((result) => result.isVerified).length;

    return {
      'totalVerifications': totalVerifications,
      'successfulVerifications': successfulVerifications,
      'successRate': totalVerifications > 0
          ? successfulVerifications / totalVerifications
          : 0,
      'cacheSize': totalVerifications,
    };
  }
}
