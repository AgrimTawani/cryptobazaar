// Data models mirroring the JSON returned by frontend/src/app/api/**.

double _d(Object? v) => v == null ? 0 : double.tryParse(v.toString()) ?? 0;
double? _dn(Object? v) => v == null ? null : double.tryParse(v.toString());
int? _in(Object? v) => v is num ? v.toInt() : (v == null ? null : int.tryParse('$v'));
List<String> _sl(Object? v) => v is List ? v.map((e) => '$e').toList() : const [];

const statusLabels = {
  'LISTED': 'Open',
  'BUYER_MATCHED': 'Payment Pending',
  'BUYER_PAID': 'Awaiting Confirmation',
  'DISPUTED': 'Disputed',
  'COMPLETED': 'Completed',
  'CANCELLED': 'Cancelled',
  'DISPUTE_RESOLVED_BUYER': 'Resolved (Buyer)',
  'DISPUTE_RESOLVED_SELLER': 'Resolved (Seller)',
};

const chainLabels = {
  'POLYGON': 'Polygon',
  'SOLANA': 'Solana',
  'TRON': 'Tron',
  'BSC': 'BNB',
};

/// GET /api/orders and /api/orders?mine=true
class OrderRow {
  OrderRow.fromJson(Map<String, dynamic> j)
      : id = '${j['id']}',
        orderId = '${j['orderId']}',
        sellerName = j['sellerName'] as String? ?? 'Anonymous',
        sellerAvatar = j['sellerAvatar'] as String?,
        sellerAvgRating = _dn(j['sellerAvgRating']),
        sellerRatingCount = _in(j['sellerRatingCount']) ?? 0,
        sellerAvgReleaseSecs = _in(j['sellerAvgReleaseSecs']),
        asset = '${j['asset']}',
        chain = '${j['chain']}',
        amount = _d(j['amount']),
        partialAllowed = j['partialAllowed'] == true,
        minTradeSize = _dn(j['minTradeSize']),
        originalAmount = _d(j['originalAmount']),
        pricePerUnit = _d(j['pricePerUnit']),
        totalValueInr = _d(j['totalValueInr']),
        acceptedPaymentMethods = _sl(j['acceptedPaymentMethods']),
        isF2F = j['isF2F'] == true,
        status = '${j['status']}',
        statusLabel = j['statusLabel'] as String? ?? '${j['status']}',
        isMine = j['isMine'] == true,
        guest = j['guest'] == true;

  final String id, orderId, sellerName, asset, chain, status, statusLabel;
  final String? sellerAvatar;
  final double? sellerAvgRating, minTradeSize;
  final int sellerRatingCount;
  final int? sellerAvgReleaseSecs;
  final double amount, originalAmount, pricePerUnit, totalValueInr;
  final bool partialAllowed, isF2F, isMine, guest;
  final List<String> acceptedPaymentMethods;
}

class SellerReview {
  SellerReview.fromJson(Map<String, dynamic> j)
      : overallRating = _d(j['overallRating']),
        comment = j['comment'] as String?,
        createdAt = DateTime.tryParse('${j['createdAt']}'),
        raterName = j['raterName'] as String? ?? 'Anonymous';

  final double overallRating;
  final String? comment;
  final DateTime? createdAt;
  final String raterName;
}

/// GET /api/orders/[id]
class OrderDetail {
  OrderDetail.fromJson(Map<String, dynamic> j)
      : id = '${j['id']}',
        displayId = j['displayId']?.toString(),
        orderId = '${j['orderId']}',
        sellerName = j['sellerName'] as String? ?? 'Anonymous',
        sellerAvatar = j['sellerAvatar'] as String?,
        sellerRatingCount = _in(j['sellerRatingCount']) ?? 0,
        sellerTotalTrades = _in(j['sellerTotalTrades']) ?? 0,
        sellerAvgRating = _dn(j['sellerAvgRating']),
        sellerAvgConfirmTimeSecs = _in(j['sellerAvgConfirmTimeSecs']),
        sellerReviews = (j['sellerReviews'] as List? ?? const [])
            .map((e) => SellerReview.fromJson(e as Map<String, dynamic>))
            .toList(),
        buyerName = j['buyerName'] as String?,
        asset = '${j['asset']}',
        chain = '${j['chain']}',
        amount = _d(j['amount']),
        partialAllowed = j['partialAllowed'] == true,
        minTradeSize = _dn(j['minTradeSize']),
        originalAmount = _d(j['originalAmount']),
        pricePerUnit = _d(j['pricePerUnit']),
        totalValueInr = _d(j['totalValueInr']),
        acceptedPaymentMethods = _sl(j['acceptedPaymentMethods']),
        isF2F = j['isF2F'] == true,
        paymentMethod = j['paymentMethod'] as String?,
        status = '${j['status']}',
        escrowTxHash = j['escrowTxHash'] as String?,
        utr = j['utr'] as String?,
        paymentWindowExpiresAt = DateTime.tryParse('${j['paymentWindowExpiresAt']}'),
        completedAt = DateTime.tryParse('${j['completedAt']}'),
        viewerRole = j['viewerRole'] as String? ?? 'observer',
        sellerUpiId = j['sellerUpiId'] as String?,
        sellerBankAccount = j['sellerBankAccount'] as String?,
        sellerIfsc = j['sellerIfsc'] as String?,
        hasRated = j['hasRated'] == true;

  final String id, orderId, sellerName, asset, chain, status, viewerRole;
  final String? displayId, sellerAvatar, buyerName, paymentMethod, escrowTxHash, utr;
  final String? sellerUpiId, sellerBankAccount, sellerIfsc;
  final int sellerRatingCount, sellerTotalTrades;
  final int? sellerAvgConfirmTimeSecs;
  final double? sellerAvgRating, minTradeSize;
  final double amount, originalAmount, pricePerUnit, totalValueInr;
  final bool partialAllowed, isF2F, hasRated;
  final List<String> acceptedPaymentMethods;
  final List<SellerReview> sellerReviews;
  final DateTime? paymentWindowExpiresAt, completedAt;

  String get statusLabel => statusLabels[status] ?? status;
  bool get isParty => viewerRole == 'buyer' || viewerRole == 'seller';
  static const chatStates = ['BUYER_MATCHED', 'BUYER_PAID', 'COMPLETED', 'DISPUTED'];
  bool get chatEnabled => isParty && chatStates.contains(status);
}

/// GET /api/orders/[id]/chat
class ChatMessage {
  ChatMessage.fromJson(Map<String, dynamic> j)
      : id = '${j['id']}',
        type = j['type'] as String? ?? 'TEXT',
        content = j['content'] as String? ?? '',
        mine = j['mine'] == true,
        senderName = j['senderName'] as String?,
        createdAt = DateTime.tryParse('${j['createdAt']}');

  final String id, type, content;
  final bool mine;
  final String? senderName;
  final DateTime? createdAt;
}

/// GET /api/onboarding/status
class OnboardingStatus {
  OnboardingStatus.fromJson(Map<String, dynamic> j)
      : userStatus = j['userStatus'] as String? ?? 'LOGIN_DONE',
        memberNumber = _in(j['memberNumber']),
        walletAddress = j['walletAddress'] as String?,
        walletChain = j['walletChain'] as String?,
        kyc = j['kyc'] as String? ?? 'NOT_STARTED',
        edd = j['edd'] as String? ?? 'NOT_STARTED',
        interview = j['interview'] as String? ?? 'NOT_STARTED',
        upiId = j['upiId'] as String?,
        bankAccount = j['bankAccount'] as String?,
        ifscCode = j['ifscCode'] as String?;

  final String userStatus, kyc, edd, interview;
  final int? memberNumber;
  final String? walletAddress, walletChain, upiId, bankAccount, ifscCode;

  bool get isVerified => userStatus == 'VERIFIED';

  /// Same derivation as frontend/src/app/onboarding/page.tsx `deriveSteps`.
  List<StepState> get steps {
    final k = kyc == 'PASSED' ? StepState.done : StepState.active;
    final e = k == StepState.done
        ? (edd != 'NOT_STARTED' ? StepState.done : StepState.active)
        : StepState.locked;
    final i = e == StepState.done
        ? (interview != 'NOT_STARTED' ? StepState.done : StepState.active)
        : StepState.locked;
    final w = i == StepState.done
        ? (walletAddress != null ? StepState.done : StepState.active)
        : StepState.locked;
    return [k, e, i, w];
  }
}

enum StepState { done, active, locked }

class ActivityItem {
  ActivityItem.fromJson(Map<String, dynamic> j)
      : id = '${j['id']}',
        displayId = j['displayId']?.toString(),
        role = j['role'] as String? ?? '',
        action = j['action'] as String? ?? '',
        amount = _d(j['amount']),
        asset = '${j['asset']}',
        totalValueInr = _d(j['totalValueInr']),
        status = '${j['status']}',
        statusLabel = j['statusLabel'] as String? ?? '${j['status']}',
        counterpartyName = j['counterpartyName'] as String?,
        updatedAt = DateTime.tryParse('${j['updatedAt']}');

  final String id, role, action, asset, status, statusLabel;
  final String? displayId, counterpartyName;
  final double amount, totalValueInr;
  final DateTime? updatedAt;
}

/// GET /api/dashboard/stats
class DashboardStats {
  DashboardStats.fromJson(Map<String, dynamic> j)
      : totalTrades = _in(j['totalTrades']) ?? 0,
        totalVolumeInr = _d(j['totalVolumeInr']),
        avgSellerRating = _dn(j['avgSellerRating']),
        sellerRatingCount = _in(j['sellerRatingCount']) ?? 0,
        activity = (j['activity'] as List? ?? const [])
            .map((e) => ActivityItem.fromJson(e as Map<String, dynamic>))
            .toList();

  final int totalTrades, sellerRatingCount;
  final double totalVolumeInr;
  final double? avgSellerRating;
  final List<ActivityItem> activity;
}

/// GET /api/stats (public)
class PlatformStats {
  PlatformStats.fromJson(Map<String, dynamic> j)
      : verifiedMembers = _in(j['verifiedMembers']) ?? 0,
        totalTrades = _in(j['totalTrades']) ?? 0,
        totalVolumeInr = _d(j['totalVolumeInr']);

  final int verifiedMembers, totalTrades;
  final double totalVolumeInr;
}
