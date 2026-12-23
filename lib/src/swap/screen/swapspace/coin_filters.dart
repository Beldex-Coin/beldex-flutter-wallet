import 'package:beldex_wallet/src/swap/exchange/models/coin_info.dart';
import 'package:beldex_wallet/src/swap/util/data_class.dart';

/// SwapSpace has no categories for these two, so they are kept here. Edit the
/// lists to change what the RWA and Private chips show.
const realWorldAssetCodes = {'PAXG', 'XAUT', 'ONDO', 'OUSG', 'USDY', 'BUIDL'};
const privacyCoinCodes = {
  'BDX',
  'XMR',
  'ZEC',
  'DASH',
  'SCRT',
  'ARRR',
  'FIRO',
  'XVG',
  'ZEN',
};

enum CoinCategory { all, rwa, private, hot }

/// Networks offered as chips before "More".
const mainNetworks = ['eth', 'bnb', 'sol', 'trx', 'pol', 'btc', 'xmr'];

/// Filters by network, category and a search on symbol, name or contract
/// address. Popular coins come first.
List<CoinInfo> filterCoins(
  List<CoinInfo> coins, {
  String query = '',
  String? network,
  CoinCategory category = CoinCategory.all,
}) {
  final search = query.trim().toLowerCase();
  final result = coins.where((coin) {
    final code = coin.name.toUpperCase();
    if (network != null && coin.network.toLowerCase() != network) return false;
    final inCategory = switch (category) {
      CoinCategory.all => true,
      CoinCategory.rwa => realWorldAssetCodes.contains(code),
      CoinCategory.private => privacyCoinCodes.contains(code),
      CoinCategory.hot => coin.popular,
    };
    if (!inCategory) return false;
    return search.isEmpty ||
        coin.name.toLowerCase().contains(search) ||
        coin.fullName.toLowerCase().contains(search) ||
        (coin.contractAddress ?? '').toLowerCase() == search;
  }).toList();

  // Exact symbol matches first, then popular coins, then by symbol.
  int rank(CoinInfo coin) => coin.name.toLowerCase() == search
      ? 0
      : coin.popular
      ? 1
      : 2;
  result.sort((a, b) {
    final byRank = rank(a).compareTo(rank(b));
    return byRank != 0 ? byRank : a.name.compareTo(b.name);
  });
  return result;
}

/// The networks present in [coins]: the main ones first, the rest by name.
List<String> networksOf(List<CoinInfo> coins) {
  final all = coins.map((c) => c.network.toLowerCase()).toSet();
  final main = mainNetworks.where(all.contains).toList();
  final rest = all.difference(main.toSet()).toList()..sort();
  return [...main, ...rest];
}

bool isBdx(Coins coin) => (coin.name ?? '').toUpperCase() == 'BDX';

/// The pair after [picked] is chosen for the send or get side, with no coin
/// required. Picking the coin already on the other side swaps the two.
({Coins from, Coins to}) pairAnyCoins({
  required Coins picked,
  required bool send,
  required Coins from,
  required Coins to,
}) {
  final same = send ? from : to;
  var opposite = send ? to : from;
  if (_sameCoin(picked, opposite)) opposite = same;
  return send
      ? (from: picked, to: opposite)
      : (from: opposite, to: picked);
}

bool _sameCoin(Coins a, Coins b) =>
    (a.name ?? '').toUpperCase() == (b.name ?? '').toUpperCase() &&
    (a.protocol ?? '').toLowerCase() == (b.protocol ?? '').toLowerCase();

/// The pair after [picked] is chosen for the send or get side. BDX is always
/// on one side: picking another coin puts [bdx] opposite it, and moving BDX to
/// the other side swaps the two.
({Coins from, Coins to}) pairWithBdx({
  required Coins picked,
  required bool send,
  required Coins from,
  required Coins to,
  required Coins bdx,
}) {
  final same = send ? from : to;
  var opposite = send ? to : from;
  if (!isBdx(picked)) {
    // Keep the BDX network already on the other side, if there is one.
    if (!isBdx(opposite)) opposite = isBdx(same) ? same : bdx;
  } else if (isBdx(opposite)) {
    // BDX came over from the other side, so this side's coin moves there.
    opposite = isBdx(same) ? bdx : same;
  }
  return send
      ? (from: picked, to: opposite)
      : (from: opposite, to: picked);
}
