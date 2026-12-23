import 'package:beldex_wallet/src/swap/screen/swapspace/coin_filters.dart';
import 'package:beldex_wallet/src/swap/util/data_class.dart';
import 'package:flutter_test/flutter_test.dart';

Coins coin(String code) => Coins(code, code, '', code, code);

final bdx = coin('BDX');
final btc = coin('BTC');
final eth = coin('ETH');

String pick(Coins picked, bool send, Coins from, Coins to) {
  final pair = pairWithBdx(
    picked: picked,
    send: send,
    from: from,
    to: to,
    bdx: bdx,
  );
  return '${pair.from.name}>${pair.to.name}';
}

void main() {
  test('another coin on one side keeps or puts BDX opposite', () {
    expect(pick(eth, true, btc, bdx), 'ETH>BDX');
    expect(pick(eth, false, bdx, btc), 'BDX>ETH');
    expect(pick(eth, false, btc, bdx), 'BDX>ETH');
    expect(pick(eth, true, bdx, btc), 'ETH>BDX');
  });

  test('moving BDX across swaps the two sides', () {
    expect(pick(bdx, true, btc, bdx), 'BDX>BTC');
    expect(pick(bdx, false, bdx, btc), 'BTC>BDX');
  });

  test('picking BDX where it already is changes nothing', () {
    expect(pick(bdx, true, bdx, btc), 'BDX>BTC');
    expect(pick(bdx, false, btc, bdx), 'BTC>BDX');
  });
}
