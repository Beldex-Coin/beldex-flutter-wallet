import 'dart:math';

import 'package:beldex_wallet/l10n.dart';
import 'package:beldex_wallet/src/screens/base_page.dart';
import 'package:beldex_wallet/src/stores/settings/settings_store.dart';
import 'package:beldex_wallet/src/swap/database/swap_txn_history.dart';
import 'package:beldex_wallet/src/swap/exchange/exchange_manager.dart';
import 'package:beldex_wallet/src/swap/exchange/models/coin_info.dart';
import 'package:beldex_wallet/src/swap/exchange/models/exchange_offer.dart';
import 'package:beldex_wallet/src/swap/exchange/swapspace/swapspace_exchange_service.dart';
import 'package:beldex_wallet/src/swap/exchange/swapspace/swapspace_models.dart';
import 'package:beldex_wallet/src/swap/provider/exchange_selection_provider.dart';
import 'package:beldex_wallet/src/swap/provider/get_currencies_full_provider.dart';
import 'package:beldex_wallet/src/swap/screen/number_stepper.dart';
import 'package:beldex_wallet/src/swap/screen/swapspace/coin_filters.dart';
import 'package:beldex_wallet/src/swap/screen/swapspace/coin_picker_sheet.dart';
import 'package:beldex_wallet/src/swap/screen/swapspace/offers_controller.dart';
import 'package:beldex_wallet/src/swap/screen/swapspace/quick_exchange_sheet.dart';
import 'package:beldex_wallet/src/swap/screen/swapspace/swapspace_widgets.dart';
import 'package:beldex_wallet/src/swap/screen/swapspace_offers_page.dart';
import 'package:beldex_wallet/src/swap/util/circular_progress_bar.dart';
import 'package:beldex_wallet/src/swap/util/data_class.dart';
import 'package:beldex_wallet/src/swap/util/utils.dart';
import 'package:beldex_wallet/src/util/network_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/svg.dart';
import 'package:provider/provider.dart';

import '../../../routes.dart';
import '../../widgets/no_internet.dart';

class SwapSpaceExchangePage extends BasePage {
  SwapSpaceExchangePage({required this.walletAddress});

  final String walletAddress;

  @override
  bool get isModalBackButton => false;

  @override
  String getTitle(AppLocalizations t) => t.swap;

  @override
  Color get textColor => Colors.white;

  @override
  Widget trailing(BuildContext context) => Container();

  @override
  Widget? leading(BuildContext context) => leadingIcon(context);

  @override
  Widget body(BuildContext context) =>
      SwapSpaceExchangeHome(walletAddress: walletAddress);
}

class SwapSpaceExchangeHome extends StatefulWidget {
  const SwapSpaceExchangeHome({super.key, required this.walletAddress});

  final String walletAddress;

  @override
  State<SwapSpaceExchangeHome> createState() => _SwapSpaceExchangeHomeState();
}

class _SwapSpaceExchangeHomeState extends State<SwapSpaceExchangeHome>
    with WidgetsBindingObserver {
  final _amount = TextEditingController(text: '0.01');
  final _offers = SwapspaceOffersController(from: btcCoin, to: bdxCoin);
  bool _fixed = false;
  bool _sheetOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Migrates the wallet's legacy JSON swap history into SQLite.
    SwapTxnHistory.instance.migrateSwapHistory(widget.walletAddress);
    _offers.isVisible = () =>
        mounted && (_sheetOpen || (ModalRoute.of(context)?.isCurrent ?? true));
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    final selection = context.read<ExchangeSelectionProvider>();
    final currencies = context.read<GetCurrenciesFullProvider>();
    await selection.autoSelectExchange();
    if (!mounted) return;
    currencies.getCurrenciesFullData(context);
    final service = ExchangeManager.selectedService;
    if (service is SwapspaceExchangeService) {
      _offers.setPair(
        currencies.getSelectedYouSendCoins(),
        currencies.getSelectedYouGetCoins(),
      );
      await _offers.start(service);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _offers.paused = state != AppLifecycleState.resumed;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _offers.dispose();
    _amount.dispose();
    super.dispose();
  }

  CoinInfo? _info(List<CoinInfo> coins, Coins selected) {
    for (final coin in coins) {
      if (coin.name.toUpperCase() == (selected.name ?? '').toUpperCase() &&
          coin.network.toLowerCase() ==
              (selected.protocol ?? '').toLowerCase()) {
        return coin;
      }
    }
    return null;
  }

  void _setPair(Coins from, Coins to) {
    final currencies = context.read<GetCurrenciesFullProvider>();
    currencies.setSelectedYouSendCoins(from);
    currencies.setSelectedYouGetCoins(to);
    _offers.setPair(from, to);
  }

  Future<void> _pickCoin(SwapColors colors, {required bool send}) async {
    FocusScope.of(context).unfocus();
    final currencies = context.read<GetCurrenciesFullProvider>();
    final current = send ? _offers.from : _offers.to;
    final picked = await showCoinPickerSheet(
      context: context,
      colors: colors,
      coins: currencies.data
          .where((c) => send ? c.enabledFrom : c.enabledTo)
          .toList(),
      selectSendCoin: send,
      selectedCode: current.name ?? '',
      selectedNetwork: current.protocol ?? '',
    );
    if (picked == null || !mounted) return;
    final coin = Coins(
      picked.name,
      picked.fullName,
      picked.extraIdName ?? '',
      picked.blockchain,
      picked.protocol,
    );
    final pair = pairWithBdx(
      picked: coin,
      send: send,
      from: _offers.from,
      to: _offers.to,
      bdx: bdxCoin,
    );
    _setPair(pair.from, pair.to);
  }

  void _continue(ExchangeOffer offer, {bool quick = false}) {
    final from = _offers.from;
    final to = _offers.to;
    Navigator.of(context).pushNamedAndRemoveUntil(
      Routes.swapWalletAddress,
      (route) => route.isFirst,
      arguments: ExchangeData(
        (from.name ?? '').toLowerCase(),
        (to.name ?? '').toLowerCase(),
        _offers.amount,
        to.extraIdName ?? '',
        from.blockchain,
        to.blockchain,
        from.protocol,
        to.protocol,
        exchangeName: ExchangeManager.selectedType?.name,
        partner: offer.partner,
        fixed: offer.fixed,
        direction: offer.direction,
        rateId: offer.id,
        quick: quick,
      ),
    );
  }

  Future<void> _viewOffers(SwapColors colors) async {
    FocusScope.of(context).unfocus();
    _sheetOpen = true;
    _offers.openList();
    final coins = context.read<GetCurrenciesFullProvider>().data;
    final offer = await Navigator.of(context).pushNamed<ExchangeOffer>(
      Routes.swapOffers,
      arguments: SwapSpaceOffersArguments(
        colors: colors,
        controller: _offers,
        fromLogo: _info(coins, _offers.from)?.image,
        toLogo: _info(coins, _offers.to)?.image,
      ),
    );
    _offers.closeList();
    _sheetOpen = false;
    if (offer != null && mounted) _continue(offer);
  }

  Future<void> _quickExchange(SwapColors colors) async {
    FocusScope.of(context).unfocus();
    _sheetOpen = true;
    final coins = context.read<GetCurrenciesFullProvider>().data;
    final choice = await showQuickExchangeSheet(
      context: context,
      colors: colors,
      controller: _offers,
      fixed: _fixed,
      fromLogo: _info(coins, _offers.from)?.image,
      toLogo: _info(coins, _offers.to)?.image,
    );
    _sheetOpen = false;
    if (!mounted || choice == null) return;
    if (choice.seeAll) {
      await _viewOffers(colors);
    } else if (choice.offer != null) {
      _continue(choice.offer!, quick: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsStore = Provider.of<SettingsStore>(context);
    final colors = SwapColors(settingsStore.isDarkTheme);
    final width = MediaQuery.sizeOf(context).width;
    final network = context.watch<NetworkProvider>();
    final currencies = context.watch<GetCurrenciesFullProvider>();

    if (!network.isConnected || currencies.error != null) {
      return noInternet(settingsStore, width, tr(context));
    }
    if (currencies.loading) {
      return Center(child: circularProgressBar(swapGreen, 4.0));
    }
    if (currencies.getBdxIsEnabled != true) {
      return _underMaintenance(colors);
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 15),
          child: NumberStepper(
            totalSteps: 4,
            width: width,
            curStep: 1,
            stepCompleteColor: Colors.blue,
            currentStepColor: const Color(0xff20D030),
            inactiveColor: const Color(0xffbababa),
            lineWidth: 2,
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            child: Container(
              margin: const EdgeInsets.all(10),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: colors.dark ? colors.card : colors.background,
                borderRadius: BorderRadius.circular(15),
              ),
              child: ListenableBuilder(
                listenable: _offers,
                builder: (context, _) =>
                    _form(context, colors, currencies.data),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _form(
    BuildContext context,
    SwapColors colors,
    List<CoinInfo> coins,
  ) {
    final t = tr(context);
    final typed = _offers.quotes(fixed: _fixed);
    final all = [..._offers.floatQuotes, ..._offers.fixedQuotes];
    final best = bestOffer(typed);
    final limits = offerLimits(typed);
    final value = _offers.amountValue;
    final belowMin = typed.isNotEmpty && value < limits.min;
    final aboveMax = typed.isNotEmpty && limits.max > 0 && value > limits.max;
    // Both buttons stay off outside the limits or while quotes are loading.
    final canExchange = !_offers.loading && value > 0;

    // Shown beside the swap button, like on the other exchange screen.
    final unsupported =
        _offers.error == null &&
        !_offers.loading &&
        value > 0 &&
        all.isEmpty;
    String? problem = _offers.error;
    if (problem == null && unsupported) {
      problem = t.unsupportedExchangePair;
    } else if (problem == null &&
        !belowMin &&
        !aboveMax &&
        !_offers.loading &&
        value > 0 &&
        best == null) {
      problem = t.swap_no_offers;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                t.exchange,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: colors.text,
                ),
              ),
            ),
            InkWell(
              onTap: () {
                Navigator.of(context).pushNamedAndRemoveUntil(
                    Routes.swapTransactionList, (route) => route.isFirst,
                    arguments: SwapTransactionHistory(widget.walletAddress, exchangeName: ExchangeManager.selectedType?.name));
              },
              child: SvgPicture.asset(
                'assets/images/swap/history.svg',
                colorFilter: ColorFilter.mode(colors.image, BlendMode.srcIn),
                width: 25,
                height: 25,
              ),
            )
          ],
        ),
        const SizedBox(height: 10),
        _coinBox(
          colors,
          label: t.youSend,
          coins: coins,
          selected: _offers.from,
          onPick: () => _pickCoin(colors, send: true),
          child: TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*[.,]?\d{0,8}')),
            ],
            onChanged: (text) => _offers.setAmount(text.replaceAll(',', '.')),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: colors.text,
            ),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: t.enterAmount,
              hintStyle: TextStyle(fontSize: 14, color: colors.muted),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: problem != null
                  //Unsupported exchange pair and other errors
                  ? _errorNotice(colors, problem)
                  : belowMin || aboveMax
                  //Minimum and maximum amount
                  ? _limitNotice(
                      colors,
                      label: belowMin ? t.minimumAmount : t.maximumAmount,
                      limit: belowMin ? limits.min : limits.max,
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(width: 5),
            InkWell(
              onTap: () => _setPair(_offers.to, _offers.from),
              child: Container(
                padding: const EdgeInsetsDirectional.all(10),
                decoration: BoxDecoration(
                  color: colors.dark
                      ? const Color(0xff333343)
                      : const Color(0xffFFFFFF),
                  borderRadius: const BorderRadius.all(Radius.circular(8)),
                ),
                child: Transform.rotate(
                  angle: 90 * pi / 180,
                  child: SvgPicture.asset(
                    'assets/images/swap/swap.svg',
                    colorFilter: ColorFilter.mode(
                      colors.dark
                          ? const Color(0xffA9A9CD)
                          : const Color(0xff222222),
                      BlendMode.srcIn,
                    ),
                    width: 20,
                    height: 20,
                  ),
                ),
              ),
            ),
          ],
        ),
        _coinBox(
          colors,
          label: t.youGet,
          coins: coins,
          selected: _offers.to,
          onPick: () => _pickCoin(colors, send: false),
          child: Text(
            best == null
                ? (_offers.loading ? '...' : '---')
                : offerAmountWithoutCoin(_offers, best),
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: colors.text,
            ),
          ),
        ),
        /*const SizedBox(height: 14),
        _rateCard(colors, fixed: false),
        const SizedBox(height: 8),
        _rateCard(colors, fixed: true),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // As tall as one line of the text, so the icon sits level with it.
              SizedBox(
                height: MediaQuery.textScalerOf(context).scale(12) * 1.35,
                child: Icon(Icons.info_outline, size: 12, color: colors.muted),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _fixed
                      ? t.swap_fixed_rate_description
                      : t.floatingRateDescription,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: colors.muted,
                  ),
                ),
              ),
            ],
          ),
        ),*/
        const SizedBox(height: 25),
        swapButton(
          colors,
          t.swap_view_offers,
          // The list itself explains offers that are outside their limits.
          canExchange && bestOffer(all) != null
              ? () => _viewOffers(colors)
              : null,
        ),
        const SizedBox(height: 10),
        swapButton(
          colors,
          t.swap_quick_exchange,
          canExchange && best != null ? () => _quickExchange(colors) : null,
          outlined: true,
        ),
        const SizedBox(height: 16),
        Text(
          t.swap_view_offers_caption,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: colors.muted),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            t.swap_rates_by,
            style: TextStyle(fontSize: 11, color: colors.muted),
          ),
        ),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _errorNotice(SwapColors colors, String message) => Container(
    width: double.infinity,
    padding: const EdgeInsetsDirectional.all(10),
    decoration: BoxDecoration(
      color: Colors.red.withAlpha(25),
      borderRadius: const BorderRadius.all(Radius.circular(8)),
    ),
    child: Text(
      message,
      textAlign: TextAlign.start,
      style: TextStyle(
        color: colors.dark ? const Color(0xffFFFFFF) : const Color(0xff222222),
        fontSize: 13,
        fontWeight: FontWeight.normal,
      ),
    ),
  );

  /// Tapping it fills in the limit.
  Widget _limitNotice(
    SwapColors colors, {
    required String label,
    required double limit,
  }) {
    final color = colors.dark
        ? const Color(0xffFFFFFF)
        : const Color(0xff222222);
    return Container(
      padding: const EdgeInsetsDirectional.all(10),
      decoration: BoxDecoration(
        color: const Color(0xff00AD07).withAlpha(25),
        borderRadius: const BorderRadius.all(Radius.circular(8)),
      ),
      child: InkWell(
        onTap: () {
          _amount.text = '$limit';
          _offers.setAmount('$limit');
        },
        child: RichText(
          textAlign: TextAlign.start,
          text: TextSpan(
            text: label,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.normal,
            ),
            children: [
              TextSpan(
                text:
                    '${coinAmount(limit)} ${(_offers.from.name ?? '').toUpperCase()}',
                style: TextStyle(
                  color: color,
                  decoration: TextDecoration.underline,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _coinBox(
    SwapColors colors, {
    required String label,
    required List<CoinInfo> coins,
    required Coins selected,
    required VoidCallback onPick,
    required Widget child,
  }) {
    final info = _info(coins, selected);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: EdgeInsetsDirectional.only(top: 10, start: 10, bottom: 10),
          child: Text(
            label,
            textAlign: TextAlign.start,
            style: TextStyle(
                backgroundColor: Colors.transparent,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: colors.text),
          ),
        ),
        Container(
          padding: const EdgeInsets.only(left: 12, right: 6, top: 8, bottom: 8),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Expanded(child: child),
              const SizedBox(width: 8),
              InkWell(
                onTap: onPick,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: colors.field,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      swapLogo(info?.image, size: 18),
                      const SizedBox(width: 6),
                      Text.rich(
                        TextSpan(
                          text: (selected.name ?? '').toUpperCase(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: colors.text,
                          ),
                          children: [
                            TextSpan(
                              text: ' - ${selected.fullName ?? ''}',
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w400,
                                color: Color(0xff77778B),
                              ),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                      Icon(Icons.keyboard_arrow_down, color: colors.text),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _rateCard(SwapColors colors, {required bool fixed}) {
    final offer = bestOffer(_offers.quotes(fixed: fixed));
    final selected = _fixed == fixed;
    return InkWell(
      onTap: () => setState(() => _fixed = fixed),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? swapGreen : colors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              fixed ? Icons.lock : Icons.lock_open,
              size: 16,
              color: selected ? swapGreen : colors.muted,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                fixed
                    ? tr(context).swap_fixed_rate
                    : tr(context).floatingExchangeRate,
                style: TextStyle(fontSize: 12, color: colors.text),
              ),
            ),
            Text(
              offer == null
                  ? '---'
                  : '${fixed ? '' : '~'}${coinAmount(offer.toAmount)}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: colors.text,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _underMaintenance(SwapColors colors) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SvgPicture.asset(
          'assets/images/swap/under_maintenance.svg',
          colorFilter: ColorFilter.mode(colors.border, BlendMode.srcIn),
          width: 130,
          height: 130,
        ),
        Text.rich(
          TextSpan(
            text: 'BDX ',
            style: const TextStyle(
              color: Color(0xff20D030),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
            children: [
              TextSpan(
                text: tr(context).swapNotAvailable,
                style: TextStyle(
                  color: colors.text,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
        Text(
          tr(context).tryAgain,
          style: TextStyle(color: colors.muted, fontSize: 14),
        ),
      ],
    ),
  );
}
