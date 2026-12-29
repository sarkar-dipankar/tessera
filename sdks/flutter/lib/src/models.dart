enum CallType {
  voiceCall,
  videoCall,
  voipCall,
  webrtcCall,
  inAppCall,
  conferenceCall,
  emergencyCall,
  screenShare,
  unknown,
}

extension CallTypeExtension on CallType {
  String get displayName {
    switch (this) {
      case CallType.voiceCall:
        return 'Voice Call';
      case CallType.videoCall:
        return 'Video Call';
      case CallType.voipCall:
        return 'VoIP Call';
      case CallType.webrtcCall:
        return 'WebRTC Call';
      case CallType.inAppCall:
        return 'In-App Call';
      case CallType.conferenceCall:
        return 'Conference Call';
      case CallType.emergencyCall:
        return 'Emergency Call';
      case CallType.screenShare:
        return 'Screen Share';
      case CallType.unknown:
        return 'Unknown';
    }
  }
}

enum VerificationConfidence {
  none,
  low,
  medium,
  high,
  absolute,
}

extension VerificationConfidenceExtension on VerificationConfidence {
  String get displayName {
    switch (this) {
      case VerificationConfidence.none:
        return 'None';
      case VerificationConfidence.low:
        return 'Low';
      case VerificationConfidence.medium:
        return 'Medium';
      case VerificationConfidence.high:
        return 'High';
      case VerificationConfidence.absolute:
        return 'Absolute';
    }
  }
}

enum VerificationLevel {
  basic,
  email,
  domain,
  enterprise,
  certificate,
}

extension VerificationLevelExtension on VerificationLevel {
  String get displayName {
    switch (this) {
      case VerificationLevel.basic:
        return 'Basic';
      case VerificationLevel.email:
        return 'Email';
      case VerificationLevel.domain:
        return 'Domain';
      case VerificationLevel.enterprise:
        return 'Enterprise';
      case VerificationLevel.certificate:
        return 'Certificate';
    }
  }
}

class CallContext {
  final String callerId;
  final String? calleeId;
  final CallType callType;
  final String? sessionId;
  final DateTime timestamp;
  final Map<String, dynamic>? metadata;
  final String? appContext;

  CallContext({
    required this.callerId,
    this.calleeId,
    required this.callType,
    this.sessionId,
    DateTime? timestamp,
    this.metadata,
    this.appContext,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'callerId': callerId,
      'calleeId': calleeId,
      'callType': callType.toString().split('.').last,
      'sessionId': sessionId,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'metadata': metadata,
      'appContext': appContext,
    };
  }

  factory CallContext.fromJson(Map<String, dynamic> json) {
    return CallContext(
      callerId: json['callerId'],
      calleeId: json['calleeId'],
      callType: CallType.values.firstWhere(
        (e) => e.toString().split('.').last == json['callType'],
        orElse: () => CallType.unknown,
      ),
      sessionId: json['sessionId'],
      timestamp: DateTime.fromMillisecondsSinceEpoch(json['timestamp']),
      metadata: json['metadata'],
      appContext: json['appContext'],
    );
  }
}

class CallerInfo {
  final String? displayName;
  final String? organization;
  final bool isVerified;
  final double trustScore;
  final VerificationLevel verificationLevel;
  final String? profileImageUrl;
  final String? domain;

  CallerInfo({
    this.displayName,
    this.organization,
    required this.isVerified,
    required this.trustScore,
    this.verificationLevel = VerificationLevel.basic,
    this.profileImageUrl,
    this.domain,
  });

  Map<String, dynamic> toJson() {
    return {
      'displayName': displayName,
      'organization': organization,
      'isVerified': isVerified,
      'trustScore': trustScore,
      'verificationLevel': verificationLevel.toString().split('.').last,
      'profileImageUrl': profileImageUrl,
      'domain': domain,
    };
  }

  factory CallerInfo.fromJson(Map<String, dynamic> json) {
    return CallerInfo(
      displayName: json['displayName'],
      organization: json['organization'],
      isVerified: json['isVerified'] ?? false,
      trustScore: (json['trustScore'] ?? 0.0).toDouble(),
      verificationLevel: VerificationLevel.values.firstWhere(
        (e) => e.toString().split('.').last == json['verificationLevel'],
        orElse: () => VerificationLevel.basic,
      ),
      profileImageUrl: json['profileImageUrl'],
      domain: json['domain'],
    );
  }
}

class VerificationResult {
  final bool isVerified;
  final CallerInfo? callerInfo;
  final VerificationConfidence confidence;
  final CallType callType;
  final DateTime timestamp;
  final Map<String, dynamic>? metadata;
  final String? error;

  VerificationResult({
    required this.isVerified,
    this.callerInfo,
    required this.confidence,
    required this.callType,
    DateTime? timestamp,
    this.metadata,
    this.error,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'isVerified': isVerified,
      'callerInfo': callerInfo?.toJson(),
      'confidence': confidence.toString().split('.').last,
      'callType': callType.toString().split('.').last,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'metadata': metadata,
      'error': error,
    };
  }

  factory VerificationResult.fromJson(Map<String, dynamic> json) {
    return VerificationResult(
      isVerified: json['isVerified'] ?? false,
      callerInfo: json['callerInfo'] != null
          ? CallerInfo.fromJson(json['callerInfo'])
          : null,
      confidence: VerificationConfidence.values.firstWhere(
        (e) => e.toString().split('.').last == json['confidence'],
        orElse: () => VerificationConfidence.none,
      ),
      callType: CallType.values.firstWhere(
        (e) => e.toString().split('.').last == json['callType'],
        orElse: () => CallType.unknown,
      ),
      timestamp: DateTime.fromMillisecondsSinceEpoch(json['timestamp']),
      metadata: json['metadata'],
      error: json['error'],
    );
  }
}

/// Tessera SDK Configuration
///
/// Authentication model:
/// - Core nodes: Public, no auth required (anonymous for privacy)
/// - Org nodes: Bank-issued JWT tokens
class TesseraConfig {
  final String coreNodeUrl;
  final String? orgNodeUrl;
  final String? orgAuthToken; // JWT token for org node authentication
  final bool enableLogging;
  final Duration cacheTimeout;
  final int maxRetries;

  const TesseraConfig({
    this.coreNodeUrl = 'https://core.tessera.network',
    this.orgNodeUrl,
    this.orgAuthToken,
    this.enableLogging = false,
    this.cacheTimeout = const Duration(minutes: 5),
    this.maxRetries = 3,
  });
}

class OutboundCallResult {
  final String proofId;
  final String broadcastStatus;
  final int notified;
  final String dialIntent;
  final int verificationWindow;
  final DateTime timestamp;

  OutboundCallResult({
    required this.proofId,
    required this.broadcastStatus,
    required this.notified,
    required this.dialIntent,
    this.verificationWindow = 300,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'proofId': proofId,
      'broadcastStatus': broadcastStatus,
      'notified': notified,
      'dialIntent': dialIntent,
      'verificationWindow': verificationWindow,
      'timestamp': timestamp.millisecondsSinceEpoch,
    };
  }
}

class VerifiedCallDestination {
  final String destinationId;
  final String destinationName;
  final String phoneNumber;
  final String? commitment;

  const VerifiedCallDestination({
    required this.destinationId,
    required this.destinationName,
    required this.phoneNumber,
    this.commitment,
  });

  Map<String, dynamic> toJson() {
    return {
      'destinationId': destinationId,
      'destinationName': destinationName,
      'phoneNumber': phoneNumber,
      'commitment': commitment,
    };
  }
}

class TesseraWidgetConfig {
  final bool showTrustScore;
  final bool showOrganization;
  final bool showVerificationBadge;
  final bool autoVerify;
  final String theme;
  final String size;

  const TesseraWidgetConfig({
    this.showTrustScore = true,
    this.showOrganization = true,
    this.showVerificationBadge = true,
    this.autoVerify = true,
    this.theme = 'auto',
    this.size = 'medium',
  });
}
