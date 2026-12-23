import 'dart:math';

import 'package:beldex_wallet/l10n.dart';
import 'package:beldex_wallet/src/swap/exchange/models/coin_info.dart';
import 'package:beldex_wallet/src/swap/screen/swapspace/coin_filters.dart';
import 'package:beldex_wallet/src/swap/screen/swapspace/swapspace_widgets.dart';
import 'package:beldex_wallet/src/swap/util/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

/// Coin picker with network and category chips. Returns the picked coin.
Future<CoinInfo?> showCoinPickerSheet({
  required BuildContext context,
  required SwapColors colors,
  required List<CoinInfo> coins,
  required bool selectSendCoin,
  required String selectedCode,
  required String selectedNetwork,
}) {
  final palette = _Palette(colors);
  final choosingNetwork = ValueNotifier(false);
  return showModalBottomSheet<CoinInfo>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: palette.sheet,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      // useSafeArea leaves the bottom out, so the navigation bar would cover
      // the last row.
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * .9,
          child: Column(
            children: [
              const SizedBox(height: 8),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: ValueListenableBuilder<bool>(
                        valueListenable: choosingNetwork,
                        builder: (context, networks, _) => Text(
                          networks
                              ? tr(context).swap_select_network
                              : selectSendCoin
                              ? tr(context).swap_select_coin_send
                              : tr(context).swap_select_coin_get,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: palette.text,
                          ),
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => Navigator.of(sheetContext).pop(),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: colors.field,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.close, size: 16, color: palette.text),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _CoinPicker(
                  colors: colors,
                  coins: coins,
                  selectedCode: selectedCode.toUpperCase(),
                  selectedNetwork: selectedNetwork.toLowerCase(),
                  choosingNetwork: choosingNetwork,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Colours from the Figma picker (node 864:1332). The frame is the light
/// theme; the dark values are the matching swap colours.
class _Palette {
  _Palette(this.colors);

  final SwapColors colors;

  Color get sheet => colors.dark ? colors.card : colors.background;
  Color get surface => colors.dark ? colors.card : Colors.white;
  Color get chip => colors.dark ? colors.field : Colors.white;
  Color get selectedRow => colors.dark ? colors.field : Colors.white;
  Color get text => colors.dark ? Colors.white : const Color(0xff222222);
  Color get accentText =>
      colors.dark ? swapAccentText : const Color(0xff078A0B);
}

/// Short chip labels of the main networks.
const _networkLabels = {
  'eth': 'ETH',
  'bsc': 'BNB',
  'sol': 'SOL',
  'trx': 'TRX',
  'matic': 'POL',
  'bnb': 'BNB',
  'pol': 'POL',
  'btc': 'BTC',
  'xmr': 'XMR',
};

/// Network names shown under each coin.
const _networkNames = {
  'eth': 'Ethereum (ERC20)',
  'bsc': 'BNB Smart Chain (BEP20)',
  'bnb': 'BNB Smart Chain (BEP20)',
  'sol': 'Solana (SPL)',
  'pol': 'Polygon',
  'trx': 'Tron (TRC20)',
  'matic': 'Polygon',
  'btc': 'Bitcoin',
  'xmr': 'Monero',
  'bdx': 'Beldex',
  'ltc': 'Litecoin',
  'xrp': 'XRP Ledger',
  'doge': 'Dogecoin',
  'avax': 'Avalanche C-Chain',
  'avaxc': 'Avalanche C-Chain',
  'dot': 'Polkadot',
  'arbitrum': 'Arbitrum',
  'arb': 'Arbitrum',
  'base': 'Base',
  'op': 'Optimism',
  'optimism': 'Optimism',
  'zksync': 'zkSync',
  'linea': 'Linea',
};

/// Networks whose code is not their native coin's code.
const _otherNativeCodes = {
  'arbitrum': ['ETH'],
  'arb': ['ETH'],
  'base': ['ETH'],
  'op': ['ETH'],
  'optimism': ['ETH'],
  'zksync': ['ETH'],
  'linea': ['ETH'],
  'avaxc': ['AVAX'],
  'cchain': ['AVAX'],
  'bep2': ['BNB'],
  'polygon': ['POL', 'MATIC'],
};

/// The coins that are native to a network. Their logo stands for the network,
/// and they get no network badge.
const _nativeCodes = {
  'eth': ['ETH'],
  'bsc': ['BNB'],
  'sol': ['SOL'],
  'trx': ['TRX'],
  'matic': ['POL', 'MATIC'],
  'bnb': ['BNB'],
  'pol': ['POL', 'MATIC'],
  'btc': ['BTC'],
  'xmr': ['XMR'],
  'bdx': ['BDX'],
};

class _CoinPicker extends StatefulWidget {
  const _CoinPicker({
    required this.colors,
    required this.coins,
    required this.selectedCode,
    required this.selectedNetwork,
    required this.choosingNetwork,
  });

  final SwapColors colors;
  final List<CoinInfo> coins;
  final String selectedCode;
  final String selectedNetwork;

  /// True while the network list is showing.
  final ValueNotifier<bool> choosingNetwork;

  @override
  State<_CoinPicker> createState() => _CoinPickerState();
}

class _CoinPickerState extends State<_CoinPicker> {
  final _search = TextEditingController();
  final _networkSearch = TextEditingController();
  late final List<String> _networks = networksOf(widget.coins);
  String? _network;
  CoinCategory _category = CoinCategory.all;
  bool get _choosingNetwork => widget.choosingNetwork.value;
  set _choosingNetwork(bool value) => widget.choosingNetwork.value = value;

  SwapColors get colors => widget.colors;
  late final _Palette palette = _Palette(colors);

  @override
  void dispose() {
    _search.dispose();
    _networkSearch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _choosingNetwork ? _networkList(context) : _coinList(context);

  /// The full name, such as "Litecoin". A network without an entry takes the
  /// name of its own coin.
  String _networkName(String network) {
    final name = _networkNames[network];
    if (name != null) return name;
    for (final coin in widget.coins) {
      if (coin.network.toLowerCase() == network &&
          coin.name.toLowerCase() == network) {
        return coin.fullName;
      }
    }
    return networkWithUppercase(network);
  }

  String? _networkLogo(String network) {
    // Most networks are named after their own coin, such as TON.
    final codes =
        _nativeCodes[network] ??
        _otherNativeCodes[network] ??
        [network.toUpperCase()];
    String? fallback;
    for (final coin in widget.coins) {
      if (!codes.contains(coin.name.toUpperCase())) continue;
      if (coin.network.toLowerCase() == network) return coin.image;
      fallback ??= coin.image;
    }
    return fallback;
  }

  /// The search field from Figma (node 864:1820). The box is drawn here, so
  /// its height and border don't depend on the text field's own padding.
  Widget _searchField(TextEditingController controller, String hint) =>
      Container(
        height: 44,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: swapAccentBorder),
        ),
        child: Row(
          children: [
            Icon(Icons.search, size: 18, color: colors.muted),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: controller,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                cursorColor: swapAccentBorder,
                cursorHeight: 16,
                cursorWidth: 1,
                style: TextStyle(color: palette.text, fontSize: 12),
                decoration: InputDecoration(
                  isCollapsed: true,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  hintText: hint,
                  hintMaxLines: 1,
                  hintStyle: TextStyle(color: colors.muted, fontSize: 12),
                ),
              ),
            ),
            // Shown once something is typed (Figma node 864:1585).
            if (controller.text.isNotEmpty)
              InkWell(
                onTap: () => setState(controller.clear),
                customBorder: const CircleBorder(),
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 8),
                  child: Icon(Icons.close, size: 16, color: colors.muted),
                ),
              ),
          ],
        ),
      );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: colors.muted,
        ),
      ),
    ),
  );

  Widget _chip(
    String label,
    bool selected,
    VoidCallback onTap, {
    Widget? icon,
    Widget? trailing,
    double? width,
  }) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(6),
    child: Container(
      width: width,
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: selected ? swapAccentBorder.withAlpha(0x26) : palette.chip,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: selected ? swapAccentBorder : colors.border,
          width: selected ? 1 : 0.7,
        ),
      ),
      child: Row(
        // Chips without a fixed width are as wide as their content.
        mainAxisSize: width == null ? MainAxisSize.min : MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[icon, const SizedBox(width: 4)],
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: selected ? palette.accentText : palette.text,
                ),
              ),
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 4), trailing],
        ],
      ),
    ),
  );

  /// Five chips to a row; "More" takes the width of two.
  Widget _networkChips(BuildContext context) {
    final t = tr(context);
    final other = _network != null && !mainNetworks.contains(_network);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width =
            ((constraints.maxWidth - 24) / 5 * 10).floorToDouble() / 10;
        return Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _chip(
              t.swap_all,
              _network == null,
              () => setState(() => _network = null),
              width: width,
            ),
            for (final network in mainNetworks.where(_networks.contains))
              _chip(
                _networkLabels[network] ?? networkWithUppercase(network),
                _network == network,
                () => setState(() => _network = network),
                width: width,
                icon: _networkLogo(network) == null
                    ? null
                    : ClipOval(
                        child: swapLogo(_networkLogo(network), size: 18),
                      ),
              ),
            // Shows the network picked from the full list, if it has no chip.
            _chip(
              // The short name, such as "LTC", like the other network chips.
              other ? _network!.toUpperCase() : t.swap_more,
              other,
              () => setState(() => _choosingNetwork = true),
              width: width * 2 + 6,
              // swapLogo draws a general coin icon when there is no logo.
              icon: other
                  ? ClipOval(
                      child: swapLogo(_networkLogo(_network!), size: 18),
                    )
                  : null,
              trailing: Icon(
                Icons.keyboard_arrow_down,
                size: 12,
                color: other ? palette.accentText : palette.text,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _categoryChips(BuildContext context) {
    final t = tr(context);
    Widget icon(String name) => SvgPicture.asset(
      'assets/images/swap/category_$name.svg',
      width: 18,
      height: 18,
      colorFilter: ColorFilter.mode(colors.muted, BlendMode.srcIn),
    );
    Widget chip(CoinCategory category, String label, {String? asset}) => _chip(
      label,
      _category == category,
      () => setState(() => _category = category),
      icon: asset == null ? null : icon(asset),
      width: asset == null ? 44 : null,
    );
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        chip(CoinCategory.all, t.swap_all),
        chip(CoinCategory.rwa, t.swap_rwa, asset: 'rwa'),
        chip(CoinCategory.private, t.swap_private, asset: 'private'),
        chip(CoinCategory.hot, t.swap_hot, asset: 'hot'),
      ],
    );
  }

  Widget _coinList(BuildContext context) {
    final t = tr(context);
    final coins = filterCoins(
      widget.coins,
      query: _search.text,
      network: _network,
      category: _category,
    );
    final searching = _search.text.trim().isNotEmpty;
    final unfiltered =
        !searching &&
        _network == null &&
        _category == CoinCategory.all;
    return Column(
      children: [
        _searchField(_search, t.swap_search_coin),
        const SizedBox(height: 12),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The filters stay in place. They only scroll when there is
                // no room for them, such as on a small phone with the keyboard
                // open.
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: max(
                      0.0,
                      constraints.maxHeight - (coins.isEmpty ? 170 : 110),
                    ),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _label(t.swap_network),
                        _networkChips(context),
                        const SizedBox(height: 12),
                        _label(t.swap_category),
                        _categoryChips(context),
                        if (coins.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Divider(height: 1, thickness: 1, color: colors.border),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  searching
                                      ? t.swap_search_results
                                      : _network != null
                                      ? t.swap_coins_on(_networkName(_network!))
                                      : unfiltered
                                      ? t.swap_most_popular
                                      : t.swap_all_coins,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: palette.text,
                                  ),
                                ),
                              ),
                              if (searching)
                                Text(
                                  t.swap_found_count(coins.length),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: colors.muted,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                      ],
                    ),
                  ),
                ),
                // Only the coins scroll.
                Expanded(
                  child: coins.isEmpty
                      ? _empty(context)
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          itemCount: coins.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 2),
                          itemBuilder: (context, index) =>
                              _coinRow(coins[index]),
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// The coin's logo, with its network's logo in the corner for tokens.
  Widget _coinIcon(CoinInfo coin) {
    final network = coin.network.toLowerCase();
    final natives = _nativeCodes[network] ?? _otherNativeCodes[network];
    // Without a known native coin, no badge is better than a wrong one.
    final native = natives?.contains(coin.name.toUpperCase()) ?? true;
    final badge = native ? null : _networkLogo(network);
    return SizedBox(
      width: 36,
      height: 36,
      child: Stack(
        children: [
          PositionedDirectional(
            start: 0,
            top: 0,
            child: ClipOval(child: swapLogo(coin.image, size: 32)),
          ),
          if (badge != null)
            PositionedDirectional(
              start: 20,
              top: 20,
              child: Container(
                width: 16,
                height: 16,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: palette.sheet,
                  shape: BoxShape.circle,
                ),
                child: ClipOval(child: swapLogo(badge, size: 13)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _coinRow(CoinInfo coin) {
    final selected =
        coin.name.toUpperCase() == widget.selectedCode &&
        coin.network.toLowerCase() == widget.selectedNetwork;
    final contract = coin.contractAddress ?? '';
    final secondary = TextStyle(fontSize: 10, color: colors.muted);
    return Material(
      color: selected ? palette.selectedRow : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => Navigator.of(context).pop(coin),
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsetsDirectional.only(start: 8, end: 10),
          child: Row(
            children: [
              _coinIcon(coin),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: coin.name,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: palette.text,
                        ),
                        children: [
                          const WidgetSpan(child: SizedBox(width: 6)),
                          TextSpan(
                            text: coin.fullName,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              color: colors.muted,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      _networkName(coin.network.toLowerCase()),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: secondary,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (selected)
                const Icon(Icons.check, size: 18, color: swapGreen)
              else if (contract.isNotEmpty)
                Text(
                  truncateMiddle(contract, start: 4, end: 4),
                  style: TextStyle(fontSize: 11, color: colors.muted),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Shown when nothing matches (Figma node 864:1931).
  /// [onClear] is what "Clear search" resets. Without it, the coin search and
  /// filters are reset.
  Widget _empty(
    BuildContext context, {
    String? title,
    String? hint,
    VoidCallback? onClear,
  }) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        // Less space above when the keyboard leaves little room.
        (constraints.maxHeight - 150).clamp(8.0, 60.0),
        24,
        16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.search, size: 36, color: colors.muted),
          const SizedBox(height: 6),
          Text(
            title ?? tr(context).swap_no_coins_found,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: palette.text,
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: SizedBox(
              width: 250,
              child: Text(
                hint ?? tr(context).swap_no_coins_hint,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: colors.muted),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: InkWell(
              onTap: () => setState(
                onClear ??
                    () {
                      _search.clear();
                      _network = null;
                      _category = CoinCategory.all;
                    },
              ),
              child: Text(
                tr(context).swap_clear_search,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: palette.accentText,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  /// The network list from Figma (node 864:1703).
  Widget _networkList(BuildContext context) {
    final search = _networkSearch.text.trim().toLowerCase();
    final networks = _networks
        .where(
          (n) =>
              n.contains(search) ||
              _networkName(n).toLowerCase().contains(search),
        )
        .toList();
    return Column(
      children: [
        _searchField(_networkSearch, tr(context).swap_search_network),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: InkWell(
              onTap: () => setState(() => _choosingNetwork = false),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.chevron_left, size: 16, color: palette.accentText),
                  const SizedBox(width: 4),
                  Text(
                    tr(context).swap_back_to_coins,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: palette.accentText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: networks.isEmpty
              ? _empty(
                  context,
                  title: tr(context).swap_no_networks_found,
                  hint: tr(context).swap_no_networks_hint,
                  onClear: _networkSearch.clear,
                )
              : ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount: networks.length,
            itemBuilder: (context, index) => _networkRow(networks[index]),
          ),
        ),
      ],
    );
  }

  Widget _networkRow(String network) {
    final selected = _network == network;
    return Material(
      color: selected ? palette.selectedRow : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() {
          _network = network;
          _choosingNetwork = false;
        }),
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsetsDirectional.only(start: 8, end: 10),
          child: Row(
            children: [
              ClipOval(child: swapLogo(_networkLogo(network), size: 32)),
              const SizedBox(width: 14),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: _networkLabels[network] ?? network.toUpperCase(),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: palette.text,
                    ),
                    children: [
                      const WidgetSpan(child: SizedBox(width: 6)),
                      TextSpan(
                        // Without the token standard, such as "(TRC20)".
                        text: _networkName(network).split(' (').first,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: colors.muted,
                        ),
                      ),
                    ],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (selected)
                const Icon(Icons.check, size: 18, color: swapGreen),
            ],
          ),
        ),
      ),
    );
  }
}
