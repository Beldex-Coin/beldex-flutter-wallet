import 'package:beldex_wallet/l10n.dart';
import 'package:beldex_wallet/src/screens/base_page.dart';
import 'package:beldex_wallet/src/swap/exchange/models/exchange_offer.dart';
import 'package:beldex_wallet/src/swap/exchange/swapspace/swapspace_models.dart';
import 'package:beldex_wallet/src/swap/screen/number_stepper.dart';
import 'package:beldex_wallet/src/swap/screen/swapspace/offers_controller.dart';
import 'package:beldex_wallet/src/swap/screen/swapspace/swapspace_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The arguments of the `Routes.swapOffers` route.
class SwapSpaceOffersArguments {
  const SwapSpaceOffersArguments({
    required this.colors,
    required this.controller,
    this.fromLogo,
    this.toLogo,
  });

  final SwapColors colors;
  final SwapspaceOffersController controller;
  final String? fromLogo;
  final String? toLogo;
}

/// The "Choose an offer" screen (Figma node 864:2286). Pops with the offer the
/// user wants to exchange with, or null when they go back.
class SwapSpaceOffersPage extends BasePage {
  SwapSpaceOffersPage({required this.arguments});

  final SwapSpaceOffersArguments arguments;

  @override
  String getTitle(AppLocalizations t) => t.swap;

  @override
  Color get textColor => Colors.white;

  @override
  Widget trailing(BuildContext context) => Container();

  @override
  Widget? leading(BuildContext context) => leadingIcon(context);

  @override
  Widget body(BuildContext context) => _OffersBody(
    arguments.colors,
    arguments.controller,
    arguments.fromLogo,
    arguments.toLogo,
  );
}

class _OffersBody extends StatefulWidget {
  const _OffersBody(this.colors, this.controller, this.fromLogo, this.toLogo);

  final SwapColors colors;
  final SwapspaceOffersController controller;
  final String? fromLogo;
  final String? toLogo;

  @override
  State<_OffersBody> createState() => _OffersBodyState();
}

class _OffersBodyState extends State<_OffersBody> {
  bool? _filter; // null shows both rate types

  SwapColors get colors => widget.colors;
  SwapspaceOffersController get controller => widget.controller;

  Color get _primary => colors.dark ? Colors.white : const Color(0xff222222);
  Color get _accent => colors.dark ? swapAccentText : const Color(0xff078A0B);
  Color get _card => colors.dark ? colors.card : colors.background;
  Color get _row => colors.dark ? const Color(0xff333343) : Colors.white;
  String get _from => (controller.from.name ?? '').toUpperCase();
  String get _to => (controller.to.name ?? '').toUpperCase();

  TextStyle _style(double size, Color color, [FontWeight? weight]) =>
      TextStyle(fontSize: size, color: color, fontWeight: weight);

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsetsDirectional.symmetric(horizontal: 15),
        child: NumberStepper(
          totalSteps: 4,
          width: MediaQuery.sizeOf(context).width,
          curStep: 1,
          stepCompleteColor: Colors.blue,
          currentStepColor: swapAccentText,
          inactiveColor: const Color(0xffbababa),
          lineWidth: 2,
        ),
      ),
      // The card fills the screen. Only the offers inside it scroll.
      Expanded(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 12, 13, 16),
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              padding: const EdgeInsetsDirectional.fromSTEB(18, 18, 15, 0),
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(12),
              ),
              child: _content(context),
            ),
          ),
        ),
      ),
    ],
  );

  Widget _content(BuildContext context) {
    final t = tr(context);
    final offers = offersOfType(controller.offers, _filter);
    final top = bestOffer(offers);
    final fastest = fastestOffer(offers);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                t.swap_choose_offer,
                style: _style(16, _primary, FontWeight.w700),
              ),
            ),
            Icon(Icons.access_time, size: 14, color: colors.muted),
            const SizedBox(width: 4),
            Text(
              t.swap_refresh_in('${controller.secondsLeft}'),
              style: _style(10, colors.muted),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _pairSummary(context, top),
        const SizedBox(height: 12),
        _tabs(context),
        const SizedBox(height: 12),
        // Explains the rate type while only that type is listed.
        if (_filter != null) ...[
          _rateNote(context, fixed: _filter!),
          const SizedBox(height: 12),
        ],
        Row(
          children: [
            Expanded(
              child: Text(switch (_filter) {
                null => t.swap_offer_count(offers.length),
                false => t.swap_float_offer_count(offers.length),
                true => t.swap_fixed_offer_count(offers.length),
              }, style: _style(11, colors.muted, FontWeight.w500)),
            ),
            Text(t.swap_best_rate_first, style: _style(11, colors.muted)),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: controller.loading && offers.isEmpty
              ? const Center(
                  child: CircularProgressIndicator(color: swapGreen),
                )
              : offers.isEmpty
              ? Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      controller.error ?? t.swap_no_offers,
                      textAlign: TextAlign.center,
                      style: _style(12, colors.muted),
                    ),
                  ),
                )
              : ListView.separated(
                  // Starts at the top again when the rate type changes.
                  key: ValueKey(_filter),
                  padding: const EdgeInsets.only(bottom: 20),
                  itemCount: offers.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, i) => _offerRow(
                    context,
                    offers[i],
                    tag: identical(offers[i], top)
                        ? _tag(
                            t.swap_top_rate,
                            swapAccentBorder.withAlpha(0x26),
                            _accent,
                          )
                        : identical(offers[i], fastest)
                        ? _tag(
                            t.swap_fastest,
                            const Color(0xff2979FF).withAlpha(0x1F),
                            colors.dark
                                ? const Color(0xff8AB4FF)
                                : const Color(0xff1F5FD0),
                          )
                        : null,
                    highlighted: identical(offers[i], top),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _rateNote(BuildContext context, {required bool fixed}) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: swapAccentBorder.withAlpha(0x26),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline, size: 14, color: _accent),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            fixed
                ? tr(context).swap_fixed_rate_note
                : tr(context).swap_float_rate_note,
            style: _style(10, _primary),
          ),
        ),
      ],
    ),
  );

  /// [best] is the best offer of the rate type being listed.
  Widget _pairSummary(BuildContext context, ExchangeOffer? best) {
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.border, width: .7),
      ),
      child: Row(
        children: [
          _summary(
            tr(context).youSend,
            widget.fromLogo,
            '${controller.amount} $_from',
            _primary,
          ),
          const SizedBox(width: 12),
          Container(width: 1, height: 30, color: colors.border),
          const SizedBox(width: 12),
          Expanded(
            child: _summary(
              _filter == true
                  ? tr(context).swap_you_get_best_fixed
                  : tr(context).swap_you_get_best,
              widget.toLogo,
              best == null ? '---' : _amount(best),
              _accent,
            ),
          ),
          const SizedBox(width: 12),
          // Back to the home screen to change the amount or pair.
          InkWell(
            onTap: () => Navigator.of(context).pop(),
            borderRadius: BorderRadius.circular(6),
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: colors.field,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(Icons.edit_outlined, size: 16, color: _primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summary(String label, String? logo, String value, Color color) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _style(10, colors.muted)),
          const SizedBox(height: 3),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipOval(child: swapLogo(logo, size: 16)),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _style(12, color, FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      );

  Widget _tabs(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: colors.field,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      children: [
        for (final value in <bool?>[null, false, true]) ...[
          if (value != null) const SizedBox(width: 3),
          Expanded(
            child: InkWell(
              onTap: () => setState(() => _filter = value),
              borderRadius: BorderRadius.circular(6),
              child: Container(
                height: 34,
                decoration: BoxDecoration(
                  color: _filter == value ? swapGreen : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (value != null) ...[
                      _rateIcon(
                        value,
                        _filter == value ? Colors.white : colors.muted,
                      ),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      value == null
                          ? tr(context).swap_all
                          : rateTypeLabel(context, value),
                      style: _style(
                        12,
                        _filter == value ? Colors.white : colors.muted,
                        FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );

  Widget _rateIcon(bool fixed, Color color) => fixed
      ? SvgPicture.asset(
          'assets/images/swap/rate_fixed.svg',
          width: 14,
          height: 14,
          colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        )
      : SvgPicture.asset(
          'assets/images/swap/rate_float.svg',
          width: 14,
          height: 14,
          colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        );

  Widget _tag(String label, Color background, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(label, style: _style(9, color, FontWeight.w600)),
  );

  /// The amount with thousands separators, such as "≈ 787,652.34 BDX".
  String _amount(ExchangeOffer offer) =>
      '${offer.fixed ? '' : '≈ '}${_grouped(coinAmount(offer.toAmount))} $_to';

  String _grouped(String number) {
    final parts = number.split('.');
    parts[0] = parts[0].replaceAll(RegExp(r'\B(?=(\d{3})+$)'), ',');
    return parts.join('.');
  }

  Widget _offerRow(
    BuildContext context,
    ExchangeOffer offer, {
    required Widget? tag,
    required bool highlighted,
  }) {
    final t = tr(context);
    final partner = controller.partnerFor(offer.partner);
    final available = offer.available;
    final belowMin = offer.min > 0 && offer.fromAmount < offer.min;
    final aboveMax = offer.max > 0 && offer.fromAmount > offer.max;
    final details = [
      if (offer.duration.isNotEmpty)
        t.swap_eta(offer.duration.replaceAll('-', '–')),
      if (partner != null && partner.kycLevel.isNotEmpty)
        t.swap_kyc(capitalize(partner.kycLevel)),
    ].join('  ·  ');

    // The first line under the provider: the payout, or the limit in the way.
    final String? headline = available
        ? _amount(offer)
        : belowMin
        ? t.swap_min_amount_offer('${coinAmount(offer.min)} $_from')
        : aboveMax
        ? t.swap_max_amount_offer('${coinAmount(offer.max)} $_from')
        : null;
    final subtitle = available
        ? details
        : belowMin
        ? t.swap_amount_below_limit
        : aboveMax
        ? t.swap_amount_above_limit
        : t.swap_no_offers;

    return SingleChildScrollView(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: highlighted
              ? Color.alphaBlend(swapAccentBorder.withAlpha(0x26), _card)
              : _row,
          borderRadius: BorderRadius.circular(8),
          border: highlighted ? Border.all(color: swapAccentBorder) : null,
        ),
        child: Column(
          children: [
            Row(
              children: [
                Opacity(
                  opacity: available ? 1 : .45,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: swapLogo(partner?.icon, size: 28),
                  ),
                ),
                const SizedBox(width: 8),
                // Takes all the free space, so the rate type sits at the end.
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Opacity(
                          opacity: available ? 1 : .6,
                          child: Text(
                            partner?.name ?? offer.partner,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _style(13, _primary, FontWeight.w600),
                          ),
                        ),
                      ),
                      if (tag != null) ...[const SizedBox(width: 8), tag],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _rateIcon(offer.fixed, colors.muted),
                const SizedBox(width: 3),
                Text(
                  rateTypeLabel(context, offer.fixed),
                  style: _style(11, colors.muted, FontWeight.w500),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (headline != null) ...[
                        Opacity(
                          opacity: available ? 1 : .75,
                          child: Text(
                            headline,
                            style: _style(
                              14,
                              highlighted ? _accent : _primary,
                              FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 1),
                      ],
                      Text(subtitle, style: _style(10, colors.muted)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _exchangeButton(
                  context,
                  filled: highlighted,
                  onTap: available
                      ? () => Navigator.of(context).pop(offer)
                      : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _exchangeButton(
    BuildContext context, {
    required bool filled,
    required VoidCallback? onTap,
  }) => Opacity(
    opacity: onTap == null ? .55 : 1,
    child: Material(
      color: filled ? swapGreen : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: filled
            ? BorderSide.none
            : BorderSide(
                color: onTap == null ? colors.border : swapAccentBorder,
              ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          width: 82,
          height: 34,
          child: Center(
            child: Text(
              tr(context).exchange,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _style(
                11,
                onTap == null
                    ? colors.muted
                    : filled
                    ? Colors.white
                    : _accent,
                FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
