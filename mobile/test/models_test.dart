import 'package:cryptobazaar/api/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('OrderRow parses the /api/orders guest payload', () {
    final o = OrderRow.fromJson({
      'id': 'abc',
      'orderId': 'POLYGON_0x1_7',
      'sellerName': '••••••',
      'sellerAvatar': null,
      'sellerAvgRating': 4.5,
      'sellerRatingCount': 3,
      'sellerAvgReleaseSecs': 240,
      'asset': 'USDT',
      'chain': 'POLYGON',
      'amount': '150.5',
      'partialAllowed': true,
      'minTradeSize': '10',
      'originalAmount': '200',
      'pricePerUnit': '92.4',
      'totalValueInr': '13906.2',
      'acceptedPaymentMethods': ['UPI', 'IMPS'],
      'isF2F': false,
      'status': 'LISTED',
      'statusLabel': 'Open',
      'isMine': false,
      'guest': true,
    });
    expect(o.amount, 150.5);
    expect(o.pricePerUnit, 92.4);
    expect(o.minTradeSize, 10);
    expect(o.acceptedPaymentMethods, ['UPI', 'IMPS']);
    expect(o.guest, isTrue);
  });

  test('onboarding steps follow web deriveSteps rules', () {
    OnboardingStatus s(Map<String, dynamic> j) => OnboardingStatus.fromJson(j);

    expect(s({'kyc': 'NOT_STARTED'}).steps, [
      StepState.active,
      StepState.locked,
      StepState.locked,
      StepState.locked,
    ]);
    expect(s({'kyc': 'PASSED', 'edd': 'FAILED'}).steps, [
      StepState.done,
      StepState.done,
      StepState.active,
      StepState.locked,
    ]);
    expect(
      s({
        'kyc': 'PASSED',
        'edd': 'PASSED',
        'interview': 'PASSED',
        'walletAddress': '0xabc',
      }).steps,
      everyElement(StepState.done),
    );
    expect(s({'userStatus': 'VERIFIED'}).isVerified, isTrue);
  });

  test('chat only enabled for parties in chat states', () {
    OrderDetail d(String status, String role) => OrderDetail.fromJson({
      'id': '1',
      'orderId': 'x',
      'asset': 'USDC',
      'chain': 'POLYGON',
      'amount': '1',
      'originalAmount': '1',
      'pricePerUnit': '90',
      'totalValueInr': '90',
      'status': status,
      'viewerRole': role,
    });
    expect(d('BUYER_MATCHED', 'buyer').chatEnabled, isTrue);
    expect(d('LISTED', 'seller').chatEnabled, isFalse);
    expect(d('BUYER_PAID', 'observer').chatEnabled, isFalse);
  });
}
